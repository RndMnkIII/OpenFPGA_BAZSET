//============================================================================
//  toaplan_dsp - TMS320C10 with the Toaplan host interface (bus address port, data port, BIO, host halt)
//  Copyright (C) 2026 Rodimus
//
//  SPDX-License-Identifier: BSD-3-Clause
//  Based on MAME src/mame/toaplan/toaplan_dsp.cpp (Quench, BSD-3-Clause)
//
//  Host: on_we with on = 1 starts the DSP (interrupt) and halts the host CPU (host_halt); on = 0 stops it. The DSP reaches
//  host memory through hb_*: hb_req stays high until hb_ack; hb_seg = the top 3 address bits (the board maps them),
//  hb_a = the word address below. host_halt ends when the DSP has written 0 to word 0 / 1 of segment exec_seg and then
//  0 to its BIO port. Port 2 reads 0, 1, 0, ... (the check the Flying Shark bootleg makes of its extra MCU).
//============================================================================
module toaplan_dsp #(parameter int ROM_WAIT = 7)     // see tms320c10
(
    input  logic        clk,
    input  logic        reset,
    input  logic        ce,                         // machine cycle (CLKIN / 4)

    input  logic        on_we,
    input  logic        on,
    output logic        host_halt,
    input  logic  [2:0] exec_seg,

    output logic        hb_req,
    output logic        hb_we,
    output logic  [2:0] hb_seg,
    output logic [12:0] hb_a,
    output logic [15:0] hb_d,
    input  logic [15:0] hb_q,
    input  logic        hb_ack,

    output logic [11:0] rom_a,
    input  logic [15:0] rom_q,
    output logic  [7:0] ram_a,
    output logic        ram_we,
    output logic [15:0] ram_d,
    input  logic [15:0] ram_q
);

logic        run, act, bio, exec, p2;
logic  [2:0] io_a;
logic        io_rd, io_wr, io_ack;
logic [15:0] io_d, io_q;

tms320c10 #(.ROM_WAIT(ROM_WAIT)) cpu
(
    .clk(clk), .reset(reset), .ce(ce), .halt(!run), .int_n(!act), .bio(bio), .rom_a(rom_a), .rom_q(rom_q),
    .ram_a(ram_a), .ram_we(ram_we), .ram_d(ram_d), .ram_q(ram_q), .io_a(io_a), .io_rd(io_rd), .io_wr(io_wr),
    .io_d(io_d), .io_q(io_q), .io_ack(io_ack)
);

wire host = io_a == 3'd1;
assign hb_req = (io_rd || io_wr) && host && !io_ack;
assign hb_we  = io_wr;
assign hb_d   = io_d;

always_ff @(posedge clk) begin
    io_ack <= 1'b0;
    if ((io_rd || io_wr) && !io_ack) begin
        if (host) begin
            if (hb_ack) begin
                io_ack <= 1'b1;
                io_q   <= hb_q;
                if (io_wr) exec <= hb_seg == exec_seg && hb_a < 13'd2 && io_d == 16'd0;
            end
        end else begin
            io_ack <= 1'b1;
            io_q   <= 16'd0;
            if (io_rd && io_a == 3'd2) begin p2 <= !p2; io_q <= {15'd0, p2}; end
            if (io_wr && io_a == 3'd0) {hb_seg, hb_a} <= io_d;
            if (io_wr && io_a == 3'd3) begin
                if (io_d[15]) bio <= 1'b0;
                if (io_d == 16'd0) begin
                    bio <= 1'b1;
                    if (exec) begin host_halt <= 1'b0; exec <= 1'b0; end
                end
            end
        end
    end
    if (on_we) begin
        run <= on;
        act <= on;
        if (on) host_halt <= 1'b1;
    end
    if (reset) begin
        run <= 1'b1; act <= 1'b0; bio <= 1'b0; exec <= 1'b0; p2 <= 1'b0; host_halt <= 1'b0; io_ack <= 1'b0;
        hb_seg <= 3'd0; hb_a <= 13'd0;
    end
end

endmodule
