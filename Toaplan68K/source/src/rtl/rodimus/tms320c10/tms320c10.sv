//============================================================================
//  tms320c10 - Texas Instruments TMS320C10 digital signal processor
//  Copyright (C) 2026 Rodimus
//
//  SPDX-License-Identifier: BSD-3-Clause
//  Based on MAME src/devices/cpu/tms320c1x/tms320c1x.cpp (Tony La Porta, BSD-3-Clause)
//
//  ce = one clock per machine cycle (CLKIN / 4), at least ROM_WAIT + 8 clocks apart. Program ROM (4K x 16) and data RAM (144 x 16)
//  are outside: rom_q is taken ROM_WAIT clocks after rom_a changes, ram_q one clock after ram_a. halt stops between
//  instructions. int_n: a falling edge is latched. bio = 1: BIOZ branches. Ports: io_rd / io_wr stay high with io_a /
//  io_d until io_ack (io_q taken with it). Every instruction takes its documented number of cycles; a slow io_ack is
//  made up afterwards.
//============================================================================
module tms320c10 #(parameter int ROM_WAIT = 7)       // clocks from rom_a to rom_q, 1-7
(
    input  logic        clk,
    input  logic        reset,
    input  logic        ce,
    input  logic        halt,
    input  logic        int_n,
    input  logic        bio,

    output logic [11:0] rom_a,
    input  logic [15:0] rom_q,
    output logic  [7:0] ram_a,
    output logic        ram_we,
    output logic [15:0] ram_d,
    input  logic [15:0] ram_q,

    output logic  [2:0] io_a,
    output logic        io_rd,
    output logic        io_wr,
    output logic [15:0] io_d,
    input  logic [15:0] io_q,
    input  logic        io_ack
);

localparam logic [3:0] S_IDLE = 4'd0, S_FET = 4'd1, S_DEC = 4'd2, S_RD = 4'd3, S_EX = 4'd4, S_ARG = 4'd5, S_BR = 4'd6,
                       S_IN = 4'd7, S_OUT = 4'd8, S_TBL = 4'd9, S_WR = 4'd10, S_SH = 4'd11, S_DM = 4'd12;
logic  [3:0] st;
logic  [2:0] w;                                     // ROM wait
logic [11:0] pc;
logic [15:0] op;
logic [31:0] acc, p;
logic [15:0] t;
logic [1:0][15:0] ar;
logic [3:0][11:0] stk;                              // [3] = top
logic        ov, ovm, intm, arp, dp;
logic        intf, int_d, noint;
logic signed [5:0] cred;                            // machine cycles available
logic signed [5:0] cost;
logic        done;
logic [15:0] wd;
logic  [7:0] ma;
logic [31:0] opnd;                                  // shifted operand

wire  [7:0] hi  = op[15:8];
wire        ind = op[7];
wire [15:0] st_w = {ov, ovm, intm, 4'hF, arp, 7'h7F, dp};

// indirect addressing: AR and ARP after the instruction
wire  [8:0] ar_n = ar[arp][8:0] + {8'd0, op[5]} - {8'd0, op[4]};
wire        is_sst = hi == 8'h7C;
wire        is_lst = hi == 8'h7B;
wire        upd_arp = ind && !op[3] && !is_sst && !is_lst;

// instruction classes
wire c_sh   = hi[7:4] <= 4'd2;                                  // ADD, SUB, LAC with shift
wire c_sar  = hi == 8'h30 || hi == 8'h31;
wire c_lar  = hi == 8'h38 || hi == 8'h39;
wire c_in   = hi[7:3] == 5'b01000;
wire c_out  = hi[7:3] == 5'b01001;
wire c_sacl = hi == 8'h50;
wire c_sach = hi[7:3] == 5'b01011;
wire c_tblr = hi == 8'h67;
wire c_tblw = hi == 8'h7D;
wire c_rmem = c_sh || c_lar || c_out || (hi[7:3] == 5'b01100 && !c_tblr) || (hi[7:3] == 5'b01101 && hi[2:0] != 3'd0 && hi[2:0] != 3'd6)
            || hi == 8'h78 || hi == 8'h79 || hi == 8'h7A || is_lst || c_tblw;
wire c_mem  = c_rmem || c_sar || c_in || c_sacl || c_sach || c_tblr || is_sst || hi == 8'h68;    // has an address field
wire c_br   = hi[7:4] == 4'hF && (hi[3] || (hi[2] && hi[1:0] != 2'd3));

// ALU
wire signed [31:0] alu_a = acc;
wire         is_apac = hi == 8'h6C || hi == 8'h6B || op == 16'h7F8F;
wire         is_spac = op == 16'h7F90;
wire         a_sub   = hi[7:4] == 4'd1 || hi == 8'h62 || hi == 8'h63 || is_spac;
wire  [31:0] alu_b   = (is_apac || is_spac) ? p : opnd;
wire  [31:0] sum     = a_sub ? alu_a - alu_b : alu_a + alu_b;
wire         sov     = a_sub ? ((acc[31] ^ alu_b[31]) & (acc[31] ^ sum[31])) : (~(acc[31] ^ alu_b[31]) & (acc[31] ^ sum[31]));
wire  [31:0] sat     = acc[31] ? 32'h80000000 : 32'h7FFFFFFF;
wire  [31:0] res     = (sov && ovm) ? sat : sum;
wire  [31:0] dif     = acc - opnd;                   // SUBC
wire signed [31:0] prod = $signed(t) * $signed(hi == 8'h6D ? ram_q : {{3{op[12]}}, op[12:0]});
wire         neg = acc[31], zer = acc == 32'd0;

wire  [15:0] sach = 16'((acc << hi[2:0]) >> 16);

logic taken;
always_comb begin
    case (hi[3:0])
        4'h4:    taken = ar[arp][8:0] != 9'd0;       // BANZ
        4'h5:    taken = ov;
        4'h6:    taken = bio;
        4'hA:    taken = neg;
        4'hB:    taken = neg || zer;
        4'hC:    taken = !neg && !zer;
        4'hD:    taken = !neg;
        4'hE:    taken = !zer;
        4'hF:    taken = zer;
        default: taken = 1'b1;                       // CALL, B
    endcase
end

always_comb begin
    ram_a  = ma;
    ram_we = 1'b0;
    ram_d  = wd;
    if (st == S_WR) ram_we = ma < 8'h90;
    if (st == S_DM) begin ram_a = ma + 8'd1; ram_we = ma < 8'h8F; end
end
assign rom_a = (st == S_TBL) ? acc[11:0] : pc;
assign io_a  = hi[2:0];
assign io_rd = st == S_IN;
assign io_wr = st == S_OUT;
assign io_d  = wd;

always_ff @(posedge clk) begin
    int_d <= int_n;
    done  <= 1'b0;
    cred  <= cred + ((ce && !halt && cred < 6'sd8) ? 6'sd1 : 6'sd0) - (done ? cost : 6'sd0);
    case (st)
        S_IDLE: if (!halt && !done && cred > 6'sd0) begin
            cost <= 6'sd1;
            if (intf && !intm && !noint) begin
                intf <= 1'b0; intm <= 1'b1;
                stk  <= {pc, stk[3:1]};
                pc   <= 12'd2;
                cost <= 6'sd4;                       // the interrupt's 3, plus 1 of the instruction that follows
            end
            w  <= 3'd0;
            st <= S_FET;
        end
        S_FET: begin
            w <= w + 3'd1;
            if (w == 3'(ROM_WAIT)) begin op <= rom_q; pc <= pc + 12'd1; st <= S_DEC; end
        end
        S_DEC: begin
            noint <= hi == 8'h6D || hi[7:5] == 3'b100 || op == 16'h7F82;
            ma    <= ind ? ar[arp][7:0] : {dp | is_sst, op[6:0]};
            w     <= 3'd0;
            if (c_br)        st <= S_ARG;
            else if (c_rmem) st <= S_RD;
            else if (c_in)   st <= S_IN;
            else if (c_tblr) st <= S_TBL;
            else             st <= S_EX;
            if (c_mem && ind) begin
                if (op[5] || op[4]) ar[arp][8:0] <= ar_n;
                if (upd_arp) arp <= op[0];
            end
        end
        S_RD: st <= S_SH;                            // ram_q is the operand from here on
        S_SH: begin
            wd <= ram_q;
            if (c_sh)              opnd <= {{16{ram_q[15]}}, ram_q} << hi[3:0];
            else if (hi == 8'h64)  opnd <= {1'b0, ram_q, 15'd0};
            else if (hi == 8'h60 || hi == 8'h62) opnd <= {ram_q, 16'd0};
            else                   opnd <= {16'd0, ram_q};
            st <= c_out ? S_OUT : S_EX;
        end
        S_IN:  if (io_ack) begin wd <= io_q; cost <= cost + 6'sd1; st <= S_WR; end
        S_OUT: if (io_ack) begin cost <= cost + 6'sd1; done <= 1'b1; st <= S_IDLE; end
        S_TBL: begin
            w <= w + 3'd1;
            if (w == 3'(ROM_WAIT)) begin wd <= rom_q; stk[0] <= stk[1]; cost <= cost + 6'sd2; st <= S_WR; end
        end
        S_WR:  begin done <= 1'b1; st <= S_IDLE; end
        S_DM:  begin done <= 1'b1; st <= S_IDLE; end
        S_ARG: begin
            w <= w + 3'd1;
            if (w == 3'(ROM_WAIT)) st <= S_BR;
        end
        S_BR: begin
            if (hi == 8'hF8) stk <= {pc + 12'd1, stk[3:1]};
            if (hi == 8'hF4) ar[arp][8:0] <= ar[arp][8:0] - 9'd1;
            if (hi == 8'hF5 && taken) ov <= 1'b0;
            pc   <= taken ? rom_q[11:0] : pc + 12'd1;
            cost <= cost + (taken ? 6'sd1 : 6'sd0);
            done <= 1'b1;
            st   <= S_IDLE;
        end
        S_EX: begin
            done <= 1'b1;
            st   <= S_IDLE;
            if (hi[7:4] == 4'd0 || hi[7:4] == 4'd1 || (hi[7:2] == 6'b011000) || is_apac || is_spac) begin
                acc <= res;
                if (sov) ov <= 1'b1;
            end
            if (hi[7:4] == 4'd2) acc <= opnd;
            if (hi[7:5] == 3'b100) p <= prod;        // MPYK
            case (hi)
                8'h30, 8'h31: begin wd <= ar[hi[0]]; done <= 1'b0; st <= S_WR; end
                8'h38, 8'h39: ar[hi[0]] <= opnd[15:0];
                8'h50: begin wd <= acc[15:0]; done <= 1'b0; st <= S_WR; end
                8'h64: begin                         // SUBC
                    if ((acc[31] ^ opnd[31]) & (acc[31] ^ dif[31])) ov <= 1'b1;
                    acc <= dif[31] ? {acc[30:0], 1'b0} : {dif[30:0], 1'b1};
                end
                8'h65: acc <= {opnd[15:0], 16'd0};
                8'h66: acc <= opnd;
                8'h69: begin done <= 1'b0; st <= S_DM; end
                8'h6A: t <= opnd[15:0];
                8'h6B: begin t <= opnd[15:0]; done <= 1'b0; st <= S_DM; end
                8'h6C: t <= opnd[15:0];
                8'h6D: p <= prod == 32'h40000000 ? 32'hC0000000 : prod;
                8'h6E: dp <= op[0];
                8'h6F: dp <= opnd[0];
                8'h70, 8'h71: ar[hi[0]] <= {8'd0, op[7:0]};
                8'h78: acc[15:0] <= acc[15:0] ^ opnd[15:0];
                8'h79: acc <= acc & opnd;
                8'h7A: acc[15:0] <= acc[15:0] | opnd[15:0];
                8'h7B: begin ov <= opnd[15]; ovm <= opnd[14]; arp <= opnd[8]; dp <= opnd[0]; end
                8'h7C: begin wd <= st_w; done <= 1'b0; st <= S_WR; end
                8'h7D: begin stk[0] <= stk[1]; cost <= cost + 6'sd2; end      // TBLW: the program is ROM
                8'h7E: acc <= {24'd0, op[7:0]};
                8'h7F: case (op[4:0])
                    5'h01: intm <= 1'b1;
                    5'h02: intm <= 1'b0;
                    5'h08: if (acc[31]) acc <= (ovm && acc == 32'h80000000) ? 32'h7FFFFFFF : 32'd0 - acc;
                    5'h09: acc <= 32'd0;
                    5'h0A: ovm <= 1'b0;
                    5'h0B: ovm <= 1'b1;
                    5'h0C: begin stk <= {pc, stk[3:1]}; pc <= acc[11:0]; cost <= cost + 6'sd1; end
                    5'h0D: begin pc <= stk[3]; stk <= {stk[2:0], stk[0]}; cost <= cost + 6'sd1; end
                    5'h0E: acc <= p;
                    5'h1C: begin stk <= {acc[11:0], stk[3:1]}; cost <= cost + 6'sd1; end
                    5'h1D: begin acc <= {20'd0, stk[3]}; stk <= {stk[2:0], stk[0]}; cost <= cost + 6'sd1; end
                    default: ;
                endcase
                default: ;
            endcase
            if (c_sach) begin wd <= sach; done <= 1'b0; st <= S_WR; end
        end
        default: st <= S_IDLE;
    endcase
    if (int_d && !int_n) intf <= 1'b1;
    if (reset) begin
        st <= S_IDLE; pc <= 12'd0; acc <= 32'd0; p <= 32'd0; t <= 16'd0; ar <= '0; stk <= '0; op <= 16'h7F80;
        ov <= 1'b0; ovm <= 1'b1; intm <= 1'b1; arp <= 1'b0; dp <= 1'b0; intf <= 1'b0; int_d <= 1'b1; noint <= 1'b0;
        cred <= 6'sd0; done <= 1'b0; w <= 3'd0;
    end
end

endmodule
