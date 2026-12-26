//  Copyright (C) 2026 Rodimus
//  Based on MAME sega/segas16b.cpp (Aaron Giles, BSD-3-Clause)

module s16b_mcu_sim
(
    input  logic        clk,
    input  logic        rst,
    input  logic  [1:0] mode,
    input  logic        vb_go,
    input  logic  [7:0] in_svc,
    input  logic  [7:0] in_p1,
    input  logic  [7:0] in_p2,

    output logic        ram_req,
    output logic        ram_we,
    output logic [12:0] ram_a,
    output logic [15:0] ram_d,
    input  logic        ram_ack,
    input  logic [15:0] ram_q,

    output logic        map_req,
    output logic  [7:0] map_d,
    input  logic        map_ack
);

localparam [2:0] M_IDLE = 3'd0, M_RD = 3'd1, M_LAT = 3'd2, M_WB = 3'd3, M_IN = 3'd4;
logic  [2:0] st = M_IDLE;
logic [15:0] w = 16'd0;
logic  [1:0] in_n = 2'd0;

wire wb3   = mode == 2'd1;
wire tturf = mode == 2'd2;

always_ff @(posedge clk) begin
    if (rst || mode == 2'd0) begin
        st      <= M_IDLE;
        ram_req <= 1'b0;
        map_req <= 1'b0;
    end
    else case (st)
        M_IDLE:
            if (vb_go) begin
                ram_req <= 1'b1;
                ram_we  <= 1'b0;
                ram_a   <= tturf ? 13'h00E8 : 13'h0004;
                st      <= M_RD;
            end
        M_RD:
            if (ram_ack) begin
                w    <= ram_q;
                in_n <= 2'd0;
                if (wb3 ? ram_q[7:0] != 8'd0 : ram_q[15:8] != 8'd0) begin
                    ram_we <= 1'b1;
                    ram_d  <= wb3 ? {ram_q[15:8], 8'd0} : {8'd0, ram_q[7:0]};
                    st     <= M_WB;
                end
                else begin
                    ram_req <= 1'b0;
                    st      <= tturf ? M_IN : M_IDLE;
                end
            end
        M_WB:
            if (ram_ack) begin
                ram_req <= 1'b0;
                map_req <= 1'b1;
                map_d   <= wb3 ? w[15:8] : w[7:0];
                st      <= M_LAT;
            end
        M_LAT:
            if (map_ack) begin
                map_req <= 1'b0;
                st      <= tturf ? M_IN : M_IDLE;
            end
        M_IN:
            if (!ram_req) begin
                ram_req <= 1'b1;
                ram_we  <= 1'b1;
                ram_a   <= 13'h00F3 + {11'd0, in_n};
                ram_d   <= {in_n == 2'd0 ? in_svc : in_n == 2'd1 ? in_p1 : in_p2, 8'd0};
            end
            else if (ram_ack) begin
                ram_req <= 1'b0;
                in_n    <= in_n + 2'd1;
                if (in_n == 2'd2) st <= M_IDLE;
            end
        default: st <= M_IDLE;
    endcase
end

endmodule
