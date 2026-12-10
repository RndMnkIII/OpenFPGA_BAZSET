// SPDX-License-Identifier: GPL-3.0-only
// CALC3 / B.Rap sprite-RAM frame buffer.
// MAME shogwarr_interrupt renders from spriteram->buffer(), then spriteram->copy().
// At each scanline-224 pulse we expose the snapshot completed during the
// previous frame to the parser while copying live CPU sprite RAM into the
// other snapshot for the following frame.
`timescale 1ns/1ps
`default_nettype none
module brap_pocket_c3_sprbuf_striped_candidate(
    input  wire        clk,
    input  wire        rst,
    input  wire        frame_start,
    output logic [11:0] live_addr,
    input  wire [15:0] live_data,
    input  wire [11:0] parse_addr,
    output logic [15:0] parse_data,
    output logic        copying
);
    logic [15:0] q0, q1;
    logic parse_sel;
    logic [11:0] copy_addr, copy_addr_d;
    logic copy_valid;
    logic [1:0] qbank_hi;
    logic qbank_mid;
    wire [9:0] qhi0 [0:3], qhi1 [0:3];
    wire [4:0] qmid0 [0:1], qmid1 [0:1];
    (* ramstyle="M10K, no_rw_check" *) logic lo0 [0:4095];
    (* ramstyle="M10K, no_rw_check" *) logic lo1 [0:4095];
    logic qlo0, qlo1;
    genvar g;
    generate
    for(g=0;g<4;g=g+1) begin : hib
        brap_c3_snapshot_bank #(.W(10),.A(10)) b0(
            .clk(clk),.we(copy_valid && parse_sel && copy_addr_d[11:10]==g),
            .wa(copy_addr_d[9:0]),.wd(live_data[15:6]),.ra(parse_addr[9:0]),.q(qhi0[g]));
        brap_c3_snapshot_bank #(.W(10),.A(10)) b1(
            .clk(clk),.we(copy_valid && !parse_sel && copy_addr_d[11:10]==g),
            .wa(copy_addr_d[9:0]),.wd(live_data[15:6]),.ra(parse_addr[9:0]),.q(qhi1[g]));
    end
    for(g=0;g<2;g=g+1) begin : midb
        brap_c3_snapshot_bank #(.W(5),.A(11)) b0(
            .clk(clk),.we(copy_valid && parse_sel && copy_addr_d[11]==g),
            .wa(copy_addr_d[10:0]),.wd(live_data[5:1]),.ra(parse_addr[10:0]),.q(qmid0[g]));
        brap_c3_snapshot_bank #(.W(5),.A(11)) b1(
            .clk(clk),.we(copy_valid && !parse_sel && copy_addr_d[11]==g),
            .wa(copy_addr_d[10:0]),.wd(live_data[5:1]),.ra(parse_addr[10:0]),.q(qmid1[g]));
    end
    endgenerate
    always_ff @(posedge clk) begin
        qbank_hi <= parse_addr[11:10];
        qbank_mid <= parse_addr[11];
        qlo0 <= lo0[parse_addr];
        qlo1 <= lo1[parse_addr];
        if(copy_valid) begin
            if(parse_sel) lo0[copy_addr_d]<=live_data[0];
            else lo1[copy_addr_d]<=live_data[0];
        end
    end
    always_comb begin
        q0={qhi0[qbank_hi],qmid0[qbank_mid],qlo0};
        q1={qhi1[qbank_hi],qmid1[qbank_mid],qlo1};
    end
    always_comb parse_data = parse_sel ? q1 : q0;

    always_ff @(posedge clk) begin
        copy_valid <= copying;
        copy_addr_d <= copy_addr;

        if (rst) begin
            parse_sel  <= 1'b1; // first trigger parses zero/undefined old frame
            copying    <= 1'b0;
            copy_addr  <= 12'd0;
            copy_valid <= 1'b0;
            live_addr  <= 12'd0;
        end else begin
            if (frame_start && !copying) begin
                // The buffer filled last frame becomes visible now. The buffer
                // just retired from parsing becomes the destination for current
                // live RAM, exactly MAME's render-then-copy ordering.
                parse_sel <= ~parse_sel;
                copying   <= 1'b1;
                copy_addr <= 12'd0;
                live_addr <= 12'd0;
            end else if (copying) begin
                if (copy_addr == 12'hfff) begin
                    copying <= 1'b0;
                end else begin
                    copy_addr <= copy_addr + 12'd1;
                    live_addr <= copy_addr + 12'd1;
                end
            end
        end
    end
endmodule

// Explicit physical bank; no inference dependence or added clock cycle.
module brap_c3_snapshot_bank #(parameter integer W=10,A=10)(
    input wire clk,we,input wire [A-1:0] wa,ra,
    input wire [W-1:0] wd,output wire [W-1:0] q
);
`ifdef VERILATOR
    logic [W-1:0] mem [0:(1<<A)-1];
    logic [W-1:0] qr;
    always_ff @(posedge clk) begin
        if(we) mem[wa]<=wd;
        qr<=mem[ra];
    end
    assign q=qr;
`else
    altsyncram ram (
      .clock0(clk),.clock1(),.address_a(wa),.data_a(wd),.wren_a(we),
      .address_b(ra),.rden_b(1'b1),.q_b(q),.q_a(),
      .data_b({W{1'b0}}),.wren_b(1'b0),.rden_a(1'b1),
      .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
      .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
      .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
    );
    defparam ram.intended_device_family="Cyclone V",ram.lpm_type="altsyncram",
      ram.operation_mode="DUAL_PORT",ram.ram_block_type="M10K",
      ram.width_a=W,ram.width_b=W,ram.widthad_a=A,ram.widthad_b=A,
      ram.numwords_a=(1<<A),ram.numwords_b=(1<<A),
      ram.address_reg_b="CLOCK0",ram.outdata_reg_b="UNREGISTERED",
      ram.power_up_uninitialized="TRUE",ram.read_during_write_mode_mixed_ports="OLD_DATA",
      ram.width_byteena_a=1,ram.width_byteena_b=1;
`endif
endmodule
`default_nettype wire
