/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    Renderbuffer de N líneas (anillo) con barrido explícito antes de componer.

    Sustituye al ping-pong de 2 mitades (jtframe_obj_buffer). Motivo medido:
    el walker debe componer una línea completa (~250 accesos a SDRAM) dentro del
    presupuesto de UNA línea (6105 clks a 96 MHz). Con el modelo de memoria de 1
    ciclo del banco de pruebas cuesta ~2100 clks, pero el coste crece ~250 clks
    por cada clk de latencia media de acceso: a partir de ~20 clks/acceso DESBORDA
    y el walk se trunca a media línea (barras negras horizontales, y líneas que
    dibujan solo el fondo porque el corte llegó antes del sprite de encima).
    En placa el lane vdma está COMPARTIDO con las escrituras masivas de char RAM
    del CPU, así que esa latencia media se supera de forma intermitente.

    Con un anillo de SLOTS líneas el walker deja de tener una fecha límite dura por
    línea: puede ir hasta SLOTS-1 líneas por delante, de modo que una línea cara se
    compensa con las baratas vecinas (y puede adelantar trabajo en el vblank).

    Cada destino se barre antes de componerlo. La lectura no necesita borrar:
    slot_valid/slot_line ocultan slots antiguos y C_CLEAR elimina también las
    columnas que el zoom no llegue a leer. La escritura ignora pen 0.

    Alpha CPS3 hace OR sobre los cuatro bits altos [16:13]. Se resuelve con un
    RMW de dos ciclos sobre cada banco par/impar. El productor se detiene durante
    el commit, pero ambos píxeles de una pareja alpha avanzan en paralelo.
*/

module jtcps3_rbuf #(parameter
    DW        = 17,
    AW        = 10,
    SLOTS     = 4,
    SW        = 2,     // ceil(log2(SLOTS))
    BLANK_DLY = 2
)(
    input                rst,
    input                clk,
    // escritura (walker): compone en el slot wr_slot
    input       [SW-1:0] wr_slot,
    input       [AW-1:0] wr_addr,
    input       [DW-1:0] wr_data,
    input                we,
    input                alpha,
    input       [AW-1:0] wr_addr2,
    input       [DW-1:0] wr_data2,
    input                we2,
    input                alpha2,
    // Gate a tuple on an ownership boundary. There is no pending alpha phase.
    input                cancel,
    output               ready,
    // Clear one even/odd pair through the two independent write banks.  The
    // scheduler sweeps the destination slot before each composition.  This is
    // required when fullscreen zoom skips source columns: every published slot
    // must still have a fully defined backdrop outside the written pixels.
    input       [SW-1:0] clr_slot,
    input       [AW-2:0] clr_pair,
    input                clr,
    // Copy a complete even/odd pair stream from one published slot to a new
    // destination.  Port 0 alternates source-read and destination-write phases;
    // both parity banks move together, while port 1 remains dedicated to
    // scanout.  This makes repeated fullscreen-zoom Y lines bounded without a
    // finite replay log of renderer writes.
    input                copy_start,
    input       [SW-1:0] copy_src_slot,
    input       [SW-1:0] copy_dst_slot,
    input       [AW-2:0] copy_last_pair,
    output               copy_busy,
    output reg           copy_done,
    // lectura (scanout): lee del slot rd_slot
    input       [SW-1:0] rd_slot,
    input       [AW-1:0] rd_addr,
    input                rd,
    // False when the selected ring slot does not contain the requested
    // display line. The stale word may be read, but is never shown.
    input                rd_valid,
    output reg  [DW-1:0] rd_data
);

localparam BAW = AW + SW - 1; // each parity bank stores {slot,column[AW-1:1]}

// For opaque writes wr_data is the complete palette index.  For alpha writes
// it is MAME's OR mask.  A zero mask is a true no-op.
wire op1 = we  && wr_data  != {DW{1'b0}};
wire op2 = we2 && wr_data2 != {DW{1'b0}};
wire conflict = op1 && op2 && wr_addr[0]==wr_addr2[0];

// Sprite and tilemap lane 2 are always x+1, hence opposite parity. Keep the
// assertion so later producers cannot silently lose priority.
`ifdef SIMULATION
always @(posedge clk) if( conflict ) begin
    $display("[RBUF2] ERROR same-bank dual write x0=%0d x1=%0d",wr_addr,wr_addr2);
    $fatal;
end
`endif

wire in_even_we = (op1 && !wr_addr[0]) || (op2 && !wr_addr2[0]);
wire in_odd_we  = (op1 &&  wr_addr[0]) || (op2 &&  wr_addr2[0]);
wire [BAW-1:0] in_even_addr =
    op2 && !wr_addr2[0] ? {wr_slot,wr_addr2[AW-1:1]} :
                          {wr_slot,wr_addr [AW-1:1]};
wire [BAW-1:0] in_odd_addr =
    op2 &&  wr_addr2[0] ? {wr_slot,wr_addr2[AW-1:1]} :
                          {wr_slot,wr_addr [AW-1:1]};
wire [DW-1:0] in_even_data =
    op2 && !wr_addr2[0] ? wr_data2 : wr_data;
wire [DW-1:0] in_odd_data =
    op2 &&  wr_addr2[0] ? wr_data2 : wr_data;
wire in_even_alpha =
    op2 && !wr_addr2[0] ? alpha2 : alpha;
wire in_odd_alpha =
    op2 &&  wr_addr2[0] ? alpha2 : alpha;

reg busy;
reg copy_active, copy_write_phase;
reg [AW-2:0] copy_pair;
reg [AW-2:0] copy_last_l;
reg [SW-1:0] copy_src_l, copy_dst_l;
reg saved_even_we, saved_odd_we;
reg [BAW-1:0] saved_even_addr, saved_odd_addr;
reg [DW-1:0] saved_even_mask, saved_odd_mask;
wire [DW-1:0] even_q0, odd_q0;

// C_CLEAR owns both write banks. Alpha captures the old word through q0 and
// commits old|mask on the following cycle. cancel closes both acceptance and
// commit at an ownership boundary.
assign copy_busy = copy_active;
assign ready = !busy && !clr && !copy_active;
wire take = ready && !cancel && (in_even_we || in_odd_we);
wire even_direct = take && in_even_we && !in_even_alpha;
wire odd_direct  = take && in_odd_we  && !in_odd_alpha;
wire even_commit = busy && saved_even_we && !cancel;
wire odd_commit  = busy && saved_odd_we  && !cancel;
wire copy_write = copy_active && copy_write_phase && !cancel;
wire even_we = clr || copy_write || even_direct || even_commit;
wire odd_we  = clr || copy_write || odd_direct  || odd_commit;
wire [BAW-1:0] even_wa =
    busy ? saved_even_addr :
    clr  ? {clr_slot,clr_pair} :
    copy_active ? {copy_write_phase ? copy_dst_l : copy_src_l,
                   copy_pair} : in_even_addr;
wire [BAW-1:0] odd_wa =
    busy ? saved_odd_addr :
    clr  ? {clr_slot,clr_pair} :
    copy_active ? {copy_write_phase ? copy_dst_l : copy_src_l,
                   copy_pair} : in_odd_addr;
wire [DW-1:0] even_wd =
    busy ? even_q0 | saved_even_mask :
    clr  ? {DW{1'b0}} :
    copy_active ? even_q0 : in_even_data;
wire [DW-1:0] odd_wd =
    busy ? odd_q0 | saved_odd_mask :
    clr  ? {DW{1'b0}} :
    copy_active ? odd_q0 : in_odd_data;

`ifdef SIMULATION
always @(posedge clk) begin
    if( clr && busy )
        $fatal(1,"[RBUF] clear overlaps alpha commit");
    if( clr && (we || we2) )
        $fatal(1,"[RBUF] clear overlaps a held producer tuple");
    if( copy_active && (clr || busy || we || we2) )
        $fatal(1,"[RBUF] slot copy overlaps another port-0 owner");
    if( copy_start && copy_src_slot==copy_dst_slot )
        $fatal(1,"[RBUF] slot copy source equals destination");
    if( cancel && (even_commit || odd_commit) )
        $fatal(1,"[RBUF] cancelled alpha tuple reached commit");
end
`endif

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        copy_active <= 0;
        copy_write_phase <= 0;
        copy_pair <= 0;
        copy_last_l <= 0;
        copy_src_l <= 0;
        copy_dst_l <= 0;
        copy_done <= 0;
    end else begin
        copy_done <= 0;
        if( copy_active ) begin
            if( cancel ) begin
                copy_active <= 0;
                copy_write_phase <= 0;
            end else if( !copy_write_phase ) begin
                // q0 receives this source pair on the current edge.  Hold the
                // pair number and present q0 to the destination next cycle.
                copy_write_phase <= 1;
            end else begin
                copy_write_phase <= 0;
                if( copy_pair==copy_last_l ) begin
                    copy_active <= 0;
                    copy_done <= 1;
                end else begin
                    copy_pair <= copy_pair + 1'b1;
                end
            end
        end else if( copy_start && !busy && !clr ) begin
            copy_active <= 1;
            copy_write_phase <= 0;
            copy_pair <= 0;
            copy_last_l <= copy_last_pair;
            copy_src_l <= copy_src_slot;
            copy_dst_l <= copy_dst_slot;
        end
    end
end

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        busy <= 0;
        saved_even_we <= 0;
        saved_odd_we <= 0;
    end else if( busy ) begin
        busy <= 0;
        saved_even_we <= 0;
        saved_odd_we <= 0;
    end else if( take &&
                ((in_even_we && in_even_alpha) ||
                 (in_odd_we  && in_odd_alpha))) begin
        busy <= 1;
        saved_even_we <= in_even_we && in_even_alpha;
        saved_odd_we  <= in_odd_we  && in_odd_alpha;
        saved_even_addr <= in_even_addr;
        saved_odd_addr  <= in_odd_addr;
        saved_even_mask <= in_even_data;
        saved_odd_mask  <= in_odd_data;
    end
end

reg [BLANK_DLY-1:0] dly;
reg [BLANK_DLY-1:0] rd_par_dly;
reg [BLANK_DLY-1:0] rd_valid_dly;
wire data_ready = dly[BLANK_DLY-1];
wire data_odd = rd_par_dly[BLANK_DLY-1];
wire [BAW-1:0] rd_baddr = {rd_slot,rd_addr[AW-1:1]};
wire [DW-1:0] even_q, odd_q;
integer dk;

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        dly <= 0;
        rd_par_dly <= 0;
        rd_valid_dly <= 0;
        rd_data <= 0;
    end else begin
        dly[0] <= rd;
        rd_par_dly[0] <= rd_addr[0];
        rd_valid_dly[0] <= rd_valid;
        for( dk=1; dk<BLANK_DLY; dk=dk+1 ) begin
            dly[dk] <= dly[dk-1];
            rd_par_dly[dk] <= rd_par_dly[dk-1];
            rd_valid_dly[dk] <= rd_valid_dly[dk-1];
        end
        if( data_ready )
            rd_data <= rd_valid_dly[BLANK_DLY-1]
                     ? (data_odd ? odd_q : even_q) : {DW{1'b0}};
    end
end

jtframe_dual_ram #(.AW(BAW),.DW(DW)) u_even(
    .clk0   ( clk                     ),
    .clk1   ( clk                     ),
    .data0  ( even_wd                 ),
    .addr0  ( even_wa                 ),
    .we0    ( even_we                 ),
    .q0     ( even_q0                 ),
    .data1  ( {DW{1'b0}}              ),
    .addr1  ( rd_baddr                ),
    .we1    ( 1'b0                    ),
    .q1     ( even_q                  )
);

jtframe_dual_ram #(.AW(BAW),.DW(DW)) u_odd(
    .clk0   ( clk                     ),
    .clk1   ( clk                     ),
    .data0  ( odd_wd                  ),
    .addr0  ( odd_wa                  ),
    .we0    ( odd_we                  ),
    .q0     ( odd_q0                  ),
    .data1  ( {DW{1'b0}}              ),
    .addr1  ( rd_baddr                ),
    .we1    ( 1'b0                    ),
    .q1     ( odd_q                   )
);

endmodule
