/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    Four-bank CPS3 renderbuffer.  Consecutive pixels are distributed by x[1:0]
    so the ordered renderer can accept four adjacent pixels per clock while
    scanout keeps one independent read port.  Total stored bits are identical
    to the former even/odd implementation; only the banking changes.
*/

module jtcps3_rbuf4 #(parameter
    DW        = 17,
    AW        = 10,
    SLOTS     = 16,
    SW        = 4,
    BLANK_DLY = 2
)(
    input                rst,
    input                clk,
    input       [SW-1:0] wr_slot,
    input       [AW-1:0] wr_addr,
    input       [DW-1:0] wr_data,
    input                we,
    input                alpha,
    input       [AW-1:0] wr_addr2,
    input       [DW-1:0] wr_data2,
    input                we2,
    input                alpha2,
    input       [AW-1:0] wr_addr3,
    input       [DW-1:0] wr_data3,
    input                we3,
    input                alpha3,
    input       [AW-1:0] wr_addr4,
    input       [DW-1:0] wr_data4,
    input                we4,
    input                alpha4,
    input                cancel,
    output               ready,
    input       [SW-1:0] clr_slot,
    input       [AW-3:0] clr_quad,
    input                clr,
    input                copy_start,
    input       [SW-1:0] copy_src_slot,
    input       [SW-1:0] copy_dst_slot,
    input       [AW-3:0] copy_last_quad,
    output               copy_busy,
    output reg           copy_done,
    // Speculatively clear the following display slot through port 1 whenever
    // scanout is not issuing a read.  Port 0 remains fully available to the
    // current ordered renderer.
    input                bg_start,
    input                bg_cancel,
    input       [SW-1:0] bg_slot,
    input       [AW-3:0] bg_last_quad,
    output               bg_busy,
    output reg           bg_done,
    input       [SW-1:0] rd_slot,
    input       [AW-1:0] rd_addr,
    input                rd,
    input                rd_valid,
    output reg  [DW-1:0] rd_data,
    input tri0           suppress_tuple // review: mask new producer only, never outstanding commit
);

localparam BAW = AW + SW - 2;

wire op1 = we  && wr_data  != {DW{1'b0}};
wire op2 = we2 && wr_data2 != {DW{1'b0}};
wire op3 = we3 && wr_data3 != {DW{1'b0}};
wire op4 = we4 && wr_data4 != {DW{1'b0}};

reg  [3:0] in_we, in_alpha;
reg  [3:0] in_selected;
reg  [BAW-1:0] in_addr [0:3];
reg  [DW-1:0]  in_data [0:3];
integer ci;
always @* begin
    in_we = 0;
    in_alpha = 0;
    in_selected = 0;
    for( ci=0; ci<4; ci=ci+1 ) begin
        in_addr[ci] = 0;
        in_data[ci] = 0;
    end
    // Bank routing depends only on the tuple address/valid bit.  In
    // particular, do not let the wide non-zero pixel comparison feed the RAM
    // address and data muxes: it is only a write-enable qualification.  The
    // ordered walker guarantees that simultaneously valid lanes occupy
    // different modulo-four banks (checked below in simulation).
    if( we ) begin
        in_selected[wr_addr[1:0]] = 1'b1;
        in_we[wr_addr[1:0]] = op1;
        in_alpha[wr_addr[1:0]] = alpha;
        in_addr[wr_addr[1:0]] = {wr_slot,wr_addr[AW-1:2]};
        in_data[wr_addr[1:0]] = wr_data;
    end
    if( we2 ) begin
        in_selected[wr_addr2[1:0]] = 1'b1;
        in_we[wr_addr2[1:0]] = op2;
        in_alpha[wr_addr2[1:0]] = alpha2;
        in_addr[wr_addr2[1:0]] = {wr_slot,wr_addr2[AW-1:2]};
        in_data[wr_addr2[1:0]] = wr_data2;
    end
    if( we3 ) begin
        in_selected[wr_addr3[1:0]] = 1'b1;
        in_we[wr_addr3[1:0]] = op3;
        in_alpha[wr_addr3[1:0]] = alpha3;
        in_addr[wr_addr3[1:0]] = {wr_slot,wr_addr3[AW-1:2]};
        in_data[wr_addr3[1:0]] = wr_data3;
    end
    if( we4 ) begin
        in_selected[wr_addr4[1:0]] = 1'b1;
        in_we[wr_addr4[1:0]] = op4;
        in_alpha[wr_addr4[1:0]] = alpha4;
        in_addr[wr_addr4[1:0]] = {wr_slot,wr_addr4[AW-1:2]};
        in_data[wr_addr4[1:0]] = wr_data4;
    end
end

`ifdef SIMULATION
wire conflict =
    (we  && we2 && wr_addr [1:0]==wr_addr2[1:0]) ||
    (we  && we3 && wr_addr [1:0]==wr_addr3[1:0]) ||
    (we  && we4 && wr_addr [1:0]==wr_addr4[1:0]) ||
    (we2 && we3 && wr_addr2[1:0]==wr_addr3[1:0]) ||
    (we2 && we4 && wr_addr2[1:0]==wr_addr4[1:0]) ||
    (we3 && we4 && wr_addr3[1:0]==wr_addr4[1:0]);
always @(posedge clk) if( conflict && !suppress_tuple ) begin
    $display("[RBUF4] ERROR same-bank writes x=%0d/%0d/%0d/%0d",
             wr_addr,wr_addr2,wr_addr3,wr_addr4);
    $fatal;
end
`endif

reg busy;
reg copy_active, copy_write_phase;
reg [AW-3:0] copy_quad, copy_last_l;
reg [SW-1:0] copy_src_l, copy_dst_l;
reg [3:0] saved_we;
// P1236 isolated saved-slot factoring: preserve original four-lane routing.
reg [SW-1:0] saved_slot;
reg [3:0] saved_selected;
reg [AW-3:0] saved_quad [0:3];
wire [BAW-1:0] saved_addr [0:3];
genvar sa;
generate for( sa=0; sa<4; sa=sa+1 ) begin : g_saved_addr
    assign saved_addr[sa] = {saved_selected[sa] ? saved_slot : {SW{1'b0}},
                             saved_quad[sa]};
end endgenerate
reg [DW-1:0] saved_mask [0:3];
wire [DW-1:0] q0 [0:3];
wire [DW-1:0] q1 [0:3];
reg bg_active;
reg [SW-1:0] bg_slot_l;
reg [AW-3:0] bg_quad, bg_last_l;

assign copy_busy = copy_active;
assign bg_busy = bg_active;
assign ready = !busy && !clr && !copy_active;
// Review: bank address/data may speculate while a killed tuple is hidden.
// Separate a single late ownership bit from payload routing.
wire [3:0] effective_we = suppress_tuple ? 4'b0 : in_we;
wire take = ready && !cancel && |effective_we;
wire copy_write = copy_active && copy_write_phase && !cancel;
wire [3:0] direct_we = {4{take}} & effective_we & ~in_alpha;
wire [3:0] commit_we = {4{busy && !cancel}} & saved_we;
wire [3:0] bank_we = {4{clr || copy_write}} | direct_we | commit_we;

reg [BAW-1:0] bank_addr [0:3];
reg [DW-1:0] bank_data [0:3];
integer bi;
always @* begin
    for( bi=0; bi<4; bi=bi+1 ) begin
        if( busy ) begin
            bank_addr[bi] = saved_addr[bi];
            bank_data[bi] = q0[bi] | saved_mask[bi];
        end else if( clr ) begin
            bank_addr[bi] = {clr_slot,clr_quad};
            bank_data[bi] = 0;
        end else if( copy_active ) begin
            bank_addr[bi] = {copy_write_phase ? copy_dst_l : copy_src_l,
                             copy_quad};
            bank_data[bi] = q0[bi];
        end else begin
            bank_addr[bi] = in_addr[bi];
            bank_data[bi] = in_data[bi];
        end
    end
end

`ifdef SIMULATION
always @(posedge clk) begin
    if( clr && busy ) $fatal(1,"[RBUF4] clear overlaps alpha commit");
    if( clr && !suppress_tuple && (we || we2 || we3 || we4) )
        $fatal(1,"[RBUF4] clear overlaps producer tuple");
    if( copy_active && (clr || busy || (!suppress_tuple && (we || we2 || we3 || we4))) )
        $fatal(1,"[RBUF4] copy overlaps another port-0 owner");
    if( copy_start && copy_src_slot==copy_dst_slot )
        $fatal(1,"[RBUF4] copy source equals destination");
    if( bg_start && bg_slot==wr_slot )
        $fatal(1,"[RBUF4] background clear aliases live producer slot");
end
`endif

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        copy_active <= 0;
        copy_write_phase <= 0;
        copy_quad <= 0;
        copy_last_l <= 0;
        copy_src_l <= 0;
        copy_dst_l <= 0;
        copy_done <= 0;
    end else begin
        copy_done <= 0;
        // P1057: unpublished payload while idle; the acceptance branch alone
        // enables copy_active, and the accepting edge samples the same tuple.
        // Keep the scheduler's deadline/eligibility cone off the address FFs.
        if( !copy_active ) begin
            copy_last_l <= copy_last_quad;
            copy_src_l <= copy_src_slot;
            copy_dst_l <= copy_dst_slot;
        end
        if( copy_active ) begin
            if( cancel ) begin
                copy_active <= 0;
                copy_write_phase <= 0;
            end else if( !copy_write_phase ) begin
                copy_write_phase <= 1;
            end else begin
                copy_write_phase <= 0;
                if( copy_quad==copy_last_l ) begin
                    copy_active <= 0;
                    copy_done <= 1;
                end else copy_quad <= copy_quad + 1'b1;
            end
        end else if( copy_start && !busy && !clr ) begin
            copy_active <= 1;
            copy_write_phase <= 0;
            copy_quad <= 0;

        end
    end
end

// Background clear uses the otherwise idle scanout port.  A scanout request
// always wins, and equality with rd_slot pauses the clear for the whole line;
// this can make the speculative tag late but can never alter a displayed slot.
wire bg_take = bg_active && !bg_cancel && !rd && bg_slot_l!=rd_slot;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        bg_active <= 0;
        bg_slot_l <= 0;
        bg_quad <= 0;
        bg_last_l <= 0;
        bg_done <= 0;
    end else begin
        bg_done <= 0;
        if( bg_active ) begin
            if( bg_cancel ) begin
                bg_active <= 0;
            end else if( bg_take ) begin
                if( bg_quad==bg_last_l ) begin
                    bg_active <= 0;
                    bg_done <= 1;
                end else bg_quad <= bg_quad + 1'b1;
            end
        end else if( bg_start ) begin
            bg_active <= 1;
            bg_slot_l <= bg_slot;
            bg_quad <= 0;
            bg_last_l <= bg_last_quad;
        end
    end
end

integer si;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        busy <= 0;
        saved_we <= 0;
        saved_slot <= 0;
        saved_selected <= 0;
        for( si=0; si<4; si=si+1 ) begin
            saved_quad[si] <= 0;
            saved_mask[si] <= 0;
        end
    end else begin
        // While no alpha read/modify/write is pending these payload registers
        // are don't-care.  Sample the producer tuple independently of
        // ready/cancel so the raster deadline and scheduler state cannot be
        // synthesized into all 116 payload enables.  The accepting edge sees
        // this same tuple; once busy rises the payload is held until commit.
        if( !busy ) begin
            saved_slot <= wr_slot;
            saved_selected <= in_selected;
            for( si=0; si<4; si=si+1 ) begin
                saved_quad[si] <= in_addr[si][AW-3:0];
                saved_mask[si] <= in_data[si];
            end
        end
        if( busy ) begin
            busy <= 0;
            saved_we <= 0;
        end else if( ready && |(effective_we & in_alpha) ) begin
            // A cancelled tuple may enter the hidden payload, but busy and
            // saved_we remain clear so it can never reach the RAM.
            busy <= !cancel;
            saved_we <= cancel ? 4'b0 : effective_we & in_alpha;
        end
    end
end

reg [BLANK_DLY-1:0] rd_dly;
reg [2*BLANK_DLY-1:0] rd_bank_dly;
reg [BLANK_DLY-1:0] rd_valid_dly;
reg [DW-1:0] rd_pick;
wire [BAW-1:0] rd_baddr = {rd_slot,rd_addr[AW-1:2]};
integer dk;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        rd_dly <= 0;
        rd_bank_dly <= 0;
        rd_valid_dly <= 0;
        rd_pick <= 0;
        rd_data <= 0;
    end else begin
        rd_dly[0] <= rd;
        rd_bank_dly[1:0] <= rd_addr[1:0];
        rd_valid_dly[0] <= rd_valid;
        for( dk=1; dk<BLANK_DLY; dk=dk+1 ) begin
            rd_dly[dk] <= rd_dly[dk-1];
            rd_bank_dly[2*dk +: 2] <= rd_bank_dly[2*(dk-1) +: 2];
            rd_valid_dly[dk] <= rd_valid_dly[dk-1];
        end
        // q1 is the synchronous result for the address presented on the
        // preceding edge.  Select it with that request's one-cycle bank tag
        // before the final BLANK_DLY publication stage.  Selecting q1 only at
        // publication would mix the old bank tag with the next quad's q1 when
        // scanout accepts consecutive requests across x[1:0] wrap.
        case( rd_bank_dly[1:0] )
            2'd0: rd_pick <= q1[0];
            2'd1: rd_pick <= q1[1];
            2'd2: rd_pick <= q1[2];
            default: rd_pick <= q1[3];
        endcase
        if( rd_dly[BLANK_DLY-1] ) begin
            if( !rd_valid_dly[BLANK_DLY-1] ) rd_data <= 0;
            else rd_data <= rd_pick;
        end
    end
end

// Isolated P1236 geometry experiment: two halves per 4096-word bank.
// RAM address and page select are sampled on the same original edge.
// This is not a guarantee of physical M10K packing or timing.
wire [BAW-1:0] split_port1_addr = bg_take ? {bg_slot_l,bg_quad} : rd_baddr;
genvar gi, hp;
generate for( gi=0; gi<4; gi=gi+1 ) begin : g_bank
    if( BAW==12 && DW==17 ) begin : g_split
        wire [DW-1:0] page_q0[0:1], page_q1[0:1];
        reg page0, page1;
        reg [DW-1:0] picked0,picked1;
        always @(posedge clk) begin
            page0 <= bank_addr[gi][BAW-1];
            page1 <= split_port1_addr[BAW-1];
        end
        // Match original unknown-address RTL semantics; hardware selects one page.
        always @* begin
            case(page0)
                1'b0: picked0=page_q0[0];
                1'b1: picked0=page_q0[1];
                default: picked0={DW{1'bx}};
            endcase
            case(page1)
                1'b0: picked1=page_q1[0];
                1'b1: picked1=page_q1[1];
                default: picked1={DW{1'bx}};
            endcase
        end
        assign q0[gi]=picked0;
        assign q1[gi]=picked1;
        for(hp=0;hp<2;hp=hp+1) begin : page
            jtframe_dual_ram #(.AW(BAW-1),.DW(DW)) u_ram(
                .clk0(clk), .data0(bank_data[gi]), .addr0(bank_addr[gi][BAW-2:0]),
                .we0(bank_we[gi] && bank_addr[gi][BAW-1]==hp[0]), .q0(page_q0[hp]),
                .clk1(clk), .data1({DW{1'b0}}), .addr1(split_port1_addr[BAW-2:0]),
                .we1(bg_take && split_port1_addr[BAW-1]==hp[0]), .q1(page_q1[hp])
            );
        end
    end else begin : g_original
        jtframe_dual_ram #(.AW(BAW),.DW(DW)) u_ram(
            .clk0(clk), .data0(bank_data[gi]), .addr0(bank_addr[gi]),
            .we0(bank_we[gi]), .q0(q0[gi]),
            .clk1(clk), .data1({DW{1'b0}}), .addr1(split_port1_addr),
            .we1(bg_take), .q1(q1[gi])
        );
    end
end endgenerate

endmodule
