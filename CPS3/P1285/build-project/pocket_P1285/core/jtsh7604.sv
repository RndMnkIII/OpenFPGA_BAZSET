`ifndef VERILATOR_KEEP_CPU
/* verilator tracing_off */
`endif
/*
 * SH7604 to JTFRAME cache wrapper.
 *
 * SH7604 exposes a native asynchronous bus and BUS_STB, a BSC request marker
 * that rises when a new external bus beat is presented.
 *
 * jtframe_cache_mux expects a latched request/acknowledge interface instead.
 * This wrapper turns each BUS_STB edge into cache_cs plus cache_rd/cache_wr.
 * WAIT_N stays low until after cache_ok has acknowledged the request and the
 * returned data has been captured.  Releasing WAIT_N directly from cache_ok
 * would let the BSC consume cpu_din_l on the same edge that updates it, which
 * observes the previous value because both registers use nonblocking assigns.
 * The one-cycle response stage also keeps the native A, DO and WE_N registers
 * stable until the complete request has been acknowledged.
 *
 * For CPS3, the wrapper can also pass the decryption keys into the SH7604
 * cache path so opcode fetches from SIMM flash are decrypted there while BIOS
 * reads can still be handled externally.
 */
module jtsh7604 #(
    parameter bit UBC_DISABLE = 1'b0,
    parameter bit SCI_DISABLE = 1'b0,
    parameter bit WDT_DISABLE = 1'b0,
    parameter bit [3:0] BUS_AREA_TIMIMG = 4'd0,
    parameter bit BUS_SIZE_BYTE_DISABLE = 1'b0,
    parameter bit BUS_SIZE_WORD_DISABLE = 1'b0,
    parameter bit EXTERNAL_VECTOR = 1'b1,
    parameter bit [5:0] MD_CFG = 6'b010100
)(
    input              rst,
    input              clk,
    input              ce_r,
    input              ce_f,
    input              nmi_n,
    input      [3:0]   irl_n,
    input      [31:0]  cpu_din,
    input      [31:0]  cps3_key1,
    input      [31:0]  cps3_key2,
    input      [ 2:0]  cps3_crypt_mode,

    input              cache_ok,

    output     [26:0]  A,
    output     [31:0]  cpu_dout,
    output             BS_N,
    output             CS0_N,
    output             CS1_N,
    output             CS2_N,
    output             CS3_N,
    output             RD_WR_N,
    output             CE_N,
    output             OE_N,
    output     [3:0]   WE_N,
    output             RD_N,
    output             IVECF_N,
    output             RFS,
    output             BGR_N,
    output             WAIT_N,

    output             cache_cs,
    output             cache_we,
    output             cache_rd,
    output             cache_wr,
    output     [26:1]  cache_addr,
    output     [31:0]  cache_din,
    output     [3:0]   cache_dsn,
    // CPS3: high on data-bus reads (not instruction fetches). The wrapper only
    // decrypts fetches, so the core needs this to decrypt BIOS/SIMM DATA reads
    // externally (see cps3_bios_rd / cps3_simm_rd, gated by !bus_dbus_rd).
    output             cache_dbus_rd,
    // P1057: native request tuple used ONLY to predecode on the same capture edge.
    output     [26:1]  cache_addr_preview,
    output             cache_capture
);

    wire [26:0] cpu_a;
    wire [31:0] cpu_do;
    wire [3:0]  cpu_we;
    wire        cpu_rd_n;
    wire        cpu_bs_n;
    wire        cpu_cs0_n;
    wire        cpu_cs1_n;
    wire        cpu_cs2_n;
    wire        cpu_cs3_n;
    wire        cpu_rd_wr_n;
    wire        cpu_ce_n;
    wire        cpu_oe_n;
    wire        cpu_bus_stb;
    wire        cpu_bus_dbus_rd;
    wire        cpu_wr_req = ~cpu_rd_wr_n;
    wire        bus_stb_rise;
    localparam [2:0] CPS3_CRYPT_ALT    = 3'b001,
                     CPS3_CRYPT_NONE   = 3'b010,
                     CPS3_CRYPT_NORMAL = 3'b100;

    wire        cps3_decrypt_en = cps3_crypt_mode[0] | cps3_crypt_mode[2];
    wire        cps3_alt_decrypt_en = cps3_crypt_mode[0];
    wire        cps3_simm_data_xor_en = cps3_crypt_mode[2];
    // The external transaction only starts after bus_stb_rise has captured
    // this complete request tuple.  Decode and decrypt from that stable tuple
    // throughout the response.  Selecting between the live and held address
    // with req_active put the request flag in front of both 16-bit mask
    // adders and then directly into the BSC response register timing cone.
    // Address, read qualifier and fetch/data qualifier are all held from the
    // same bus_stb_rise edge. Seal their decode at that edge as well; live
    // crypt mode is deliberately unchanged (same dynamic enable as before).
    (* preserve *) reg p1057_bios_fetch, p1057_simm1_fetch, p1057_simm2_fetch;
    wire cps3_bios_rd = cps3_decrypt_en && p1057_bios_fetch;
    wire cps3_simm1_rd = cps3_simm_data_xor_en && p1057_simm1_fetch;
    wire cps3_simm2_rd = cps3_simm_data_xor_en && p1057_simm2_fetch;
    wire cps3_simm_rd = cps3_simm1_rd | cps3_simm2_rd;
    wire [31:0] cpu_din_sh = cps3_bios_rd ?
        (cps3_swap16_dword(cpu_din) ^ cps3_mask_l) :
        cps3_simm_rd ?
        (cpu_din ^ cps3_mask_l) :
        cpu_din;
    wire [31:0] cpu_din_hold = req_rd_l ? cpu_din_l : cpu_din_sh;

    reg         req_active;
    reg         req_done;
    reg         req_rd_l, req_wr_l;
    reg         bus_stb_l;
    reg [26:0]  cpu_a_l;
    reg [31:0]  cpu_do_l;
    reg [ 3:0]  cpu_we_l;
    reg         cpu_bs_n_l, cpu_cs0_n_l, cpu_cs1_n_l, cpu_cs2_n_l;
    reg         cpu_cs3_n_l, cpu_rd_wr_n_l, cpu_ce_n_l, cpu_oe_n_l;
    reg         cpu_rd_n_l, cpu_bus_dbus_rd_l;
    reg [31:0]  cpu_din_l;
    // This is an intentional timing boundary, not an inferred convenience
    // register. Keep every bit visible to post-fit structural signoff.
    (* preserve, altera_attribute = "-name ADV_NETLIST_OPT_ALLOWED NEVER_ALLOW; -name PRESERVE_REGISTER ON" *)
    reg [31:0]  cps3_mask_l;

    function automatic [15:0] cps3_rotate_left16(input [15:0] val, input integer n);
        cps3_rotate_left16 = (val << n) | (val >> (16 - n));
    endfunction

    function automatic [31:0] cps3_swap16_dword(input [31:0] val);
        cps3_swap16_dword = {val[23:16], val[31:24], val[7:0], val[15:8]};
    endfunction

    function automatic [15:0] cps3_rotxor(input [15:0] val, input [15:0] xorval);
        reg [15:0] res;
        begin
            res = val + cps3_rotate_left16(val, 2);
            res = cps3_rotate_left16(res, 4) ^ (res & (val ^ xorval));
            cps3_rotxor = res;
        end
    endfunction

    function automatic [31:0] cps3_mask(input [31:0] address, input [31:0] key1, input [31:0] key2);
        reg [31:0] addr_x;
        reg [15:0] val;
        begin
            addr_x = address ^ key1;
            val = addr_x[15:0] ^ 16'hffff;
            val = cps3_rotxor(val, key2[15:0]);
            val = val ^ addr_x[31:16] ^ 16'hffff;
            val = cps3_rotxor(val, key2[31:16]);
            val = val ^ addr_x[15:0] ^ key2[15:0];
            cps3_mask = {val, val};
        end
    endfunction

    assign bus_stb_rise = cpu_bus_stb & ~bus_stb_l;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            req_active <= 1'b0;
            req_done   <= 1'b0;
            req_rd_l   <= 1'b0;
            req_wr_l   <= 1'b0;
            bus_stb_l  <= 1'b0;
            cpu_a_l    <= 27'd0;
            cpu_do_l   <= 32'd0;
            cpu_we_l   <= 4'hf;
            cpu_bs_n_l <= 1'b1;
            cpu_cs0_n_l <= 1'b1;
            cpu_cs1_n_l <= 1'b1;
            cpu_cs2_n_l <= 1'b1;
            cpu_cs3_n_l <= 1'b1;
            cpu_rd_wr_n_l <= 1'b1;
            cpu_ce_n_l <= 1'b1;
            cpu_oe_n_l <= 1'b1;
            cpu_rd_n_l <= 1'b1;
            cpu_bus_dbus_rd_l <= 1'b0;
            cpu_din_l  <= 32'd0;
            cps3_mask_l <= 32'd0;
            p1057_bios_fetch <= 1'b0;
            p1057_simm1_fetch <= 1'b0;
            p1057_simm2_fetch <= 1'b0;
        end
        else begin
            bus_stb_l <= cpu_bus_stb;

            if (bus_stb_rise) begin
                req_active <= 1'b1;
                req_done   <= 1'b0;
                req_rd_l   <= ~cpu_wr_req;
                req_wr_l   <= cpu_wr_req;
                cpu_a_l    <= cpu_a;
                cpu_do_l   <= cpu_do;
                cpu_we_l   <= cpu_we;
                cpu_bs_n_l <= cpu_bs_n;
                cpu_cs0_n_l <= cpu_cs0_n;
                cpu_cs1_n_l <= cpu_cs1_n;
                cpu_cs2_n_l <= cpu_cs2_n;
                cpu_cs3_n_l <= cpu_cs3_n;
                cpu_rd_wr_n_l <= cpu_rd_wr_n;
                cpu_ce_n_l <= cpu_ce_n;
                cpu_oe_n_l <= cpu_oe_n;
                cpu_rd_n_l <= cpu_rd_n;
                cpu_bus_dbus_rd_l <= cpu_bus_dbus_rd;
                p1057_bios_fetch <= cpu_a[26:19]==8'h00 && !cpu_rd_n && !cpu_bus_dbus_rd;
                p1057_simm1_fetch <= cpu_a[26:25]==2'b11 && !cpu_a[24] && !cpu_a[23] && !cpu_rd_n && !cpu_bus_dbus_rd;
                p1057_simm2_fetch <= cpu_a[26:25]==2'b11 && !cpu_a[24] && cpu_a[23] && !cpu_rd_n && !cpu_bus_dbus_rd;
                // The request cannot become active until after this edge, so
                // even an immediate cache acknowledgement observes the mask
                // sealed from the same address/key tuple.
                cps3_mask_l <= cps3_mask(
                    {5'd0, cpu_a[26:2], 2'b00}, cps3_key1, cps3_key2);
            end
            else if (cache_ok && req_active) begin
                req_active <= 1'b0;
                req_done   <= 1'b1;
            end

            if (cache_ok && req_active && req_rd_l) begin
                cpu_din_l <= cpu_din_sh;
            end

            if (!cpu_bus_stb) begin
                req_done <= 1'b0;
            end
        end
    end

    assign cache_cs   = req_active;
    assign cache_we   = req_active & req_wr_l;
    assign cache_rd   = req_active & ~req_wr_l;
    assign cache_wr   = req_active & req_wr_l;
    assign cache_addr = cpu_a_l[26:1];
    assign cache_addr_preview = cpu_a[26:1];
    assign cache_capture = bus_stb_rise;
`ifdef SIMULATION
    always @(posedge clk) if(!rst) begin
        if(p1057_bios_fetch !== (cpu_a_l[26:19]==8'h00 && !cpu_rd_n_l && !cpu_bus_dbus_rd_l))
            $fatal(1,"P1057 BIOS request decode not sealed");
        if(p1057_simm1_fetch !== (cpu_a_l[26:25]==2'b11 && !cpu_a_l[24] && !cpu_a_l[23] && !cpu_rd_n_l && !cpu_bus_dbus_rd_l))
            $fatal(1,"P1057 SIMM1 request decode not sealed");
        if(p1057_simm2_fetch !== (cpu_a_l[26:25]==2'b11 && !cpu_a_l[24] && cpu_a_l[23] && !cpu_rd_n_l && !cpu_bus_dbus_rd_l))
            $fatal(1,"P1057 SIMM2 request decode not sealed");
    end
`endif

    assign cache_din  = cpu_do_l;
    assign cache_dsn  = cpu_we_l;
    assign cache_dbus_rd = cpu_bus_dbus_rd_l;

    // A cache acknowledgement and its read data arrive together.  Keep the
    // native bus stalled on that edge; req_done and cpu_din_l become visible
    // after it, and only then may the BSC consume the captured response.  The
    // !cpu_bus_stb term leaves the idle bus released, while !req_active makes
    // the ordering fail-safe even if cache_ok is asserted on a CE_R edge.
    assign WAIT_N = !req_active && (req_done || !cpu_bus_stb);

    SH7604 #(
        .UBC_DISABLE      ( UBC_DISABLE      ),
        .SCI_DISABLE      ( SCI_DISABLE      ),
        .WDT_DISABLE      ( WDT_DISABLE      ),
        .BUS_AREA_TIMIMG  ( BUS_AREA_TIMIMG  ),
        .BUS_SIZE_BYTE_DISABLE( BUS_SIZE_BYTE_DISABLE ),
        .BUS_SIZE_WORD_DISABLE( BUS_SIZE_WORD_DISABLE ),
        // CPS3 clocks the CPU from the 96 MHz fabric with phased enables.
        // Register long R-to-F combinational paths on the CE_F phase.
        .PHASE_LONG_PATHS ( 1'b1             ),
        .EXTERNAL_VECTOR  ( EXTERNAL_VECTOR  )
    ) u_cpu(
        .CLK       ( clk       ),
        .RST_N     ( ~rst      ),
        .CE_R      ( ce_r      ),
        .CE_F      ( ce_f      ),
        .EN        ( 1'b1      ),

        .RES_N     ( ~rst      ),
        .NMI_N     ( nmi_n     ),
        .IRL_N     ( irl_n     ),

        .A         ( cpu_a     ),
        .DI        ( cpu_din_hold ),
        .DO        ( cpu_do    ),
        .BS_N      ( cpu_bs_n   ),
        .CS0_N     ( cpu_cs0_n  ),
        .CS1_N     ( cpu_cs1_n  ),
        .CS2_N     ( cpu_cs2_n  ),
        .CS3_N     ( cpu_cs3_n  ),
        .RD_WR_N   ( cpu_rd_wr_n ),
        .CE_N      ( cpu_ce_n   ),
        .OE_N      ( cpu_oe_n   ),
        .WE_N      ( cpu_we    ),
        .RD_N      ( cpu_rd_n  ),
        .IVECF_N   ( IVECF_N   ),
        .RFS       ( RFS       ),
        .BUS_STB   ( cpu_bus_stb ),
        .BUS_DBUS_RD ( cpu_bus_dbus_rd ),

        .EA        ( 27'd0     ),
        .EDI       (           ),
        .EDO       ( 32'd0     ),
        .EBS_N     ( 1'b1      ),
        .ECS0_N    ( 1'b1      ),
        .ECS1_N    ( 1'b1      ),
        .ECS2_N    ( 1'b1      ),
        .ECS3_N    ( 1'b1      ),
        .ERD_WR_N  ( 1'b1      ),
        .ECE_N     ( 1'b1      ),
        .EOE_N     ( 1'b1      ),
        .EWE_N     ( 4'hf      ),
        .ERD_N     ( 1'b1      ),
        .EIVECF_N  ( 1'b1      ),

        .WAIT_N    ( WAIT_N    ),
        .BRLS_N    ( 1'b1      ),
        .BGR_N     ( BGR_N     ),

        .DREQ0     ( 1'b0      ),
        .DACK0     (           ),
        .DREQ1     ( 1'b0      ),
        .DACK1     (           ),

        .FTOA      (           ),
        .FTOB      (           ),
        .FTCI      ( 1'b0      ),
        .FTI       ( 1'b0      ),

        .RXD       ( 1'b0      ),
        .TXD       (           ),
        .SCKO      (           ),
        .SCKI      ( 1'b0      ),

        .WDTOVF_N  (           ),

        .MD        ( MD_CFG    ),
        .FAST      ( 1'b0      ),

        .CPS3_DECRYPT ( cps3_decrypt_en ),
        .CPS3_ALT_DECRYPT ( cps3_alt_decrypt_en ),
        .CPS3_KEY1    ( cps3_key1 ),
        .CPS3_KEY2    ( cps3_key2 )
    );

    assign A        = req_active ? cpu_a_l       : cpu_a;
    assign cpu_dout = req_active ? cpu_do_l      : cpu_do;
    assign BS_N     = req_active ? cpu_bs_n_l    : cpu_bs_n;
    assign CS0_N    = req_active ? cpu_cs0_n_l   : cpu_cs0_n;
    assign CS1_N    = req_active ? cpu_cs1_n_l   : cpu_cs1_n;
    assign CS2_N    = req_active ? cpu_cs2_n_l   : cpu_cs2_n;
    assign CS3_N    = req_active ? cpu_cs3_n_l   : cpu_cs3_n;
    assign RD_WR_N  = req_active ? cpu_rd_wr_n_l : cpu_rd_wr_n;
    assign CE_N     = req_active ? cpu_ce_n_l    : cpu_ce_n;
    assign OE_N     = req_active ? cpu_oe_n_l    : cpu_oe_n;
    assign WE_N     = req_active ? cpu_we_l      : cpu_we;
    assign RD_N     = req_active ? cpu_rd_n_l    : cpu_rd_n;

endmodule
