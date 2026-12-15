// SPDX-License-Identifier: GPL-3.0-only
// B.Rap Boys CALC hit calculator, MAME type 2 oracle behavior.
`timescale 1ns/1ps
`default_nettype none

module kaneko_hit_type2 (
    input  wire        clk,
    input  wire        rst,
    input  wire [5:0]  addr,   // 68000 word offset A[6:1] in A00000-A0007f
    input  wire [15:0] din,
    input  wire        we,
    input  wire        uds,
    input  wire        lds,
    output logic [15:0] dout,
    input  wire [15:0] rnd
);
    logic [15:0] x1po, x1so, y1po, y1so, z1po, z1so;
    logic [15:0] x2po, x2so, y2po, y2so, z2po, z2so;
    logic [15:0] mode;
    wire [15:0] wdata = {uds ? din[15:8] : 8'h00,
                         lds ? din[7:0]  : 8'h00};

    // MAME stores the original values in C int fields. Origin mode can make
    // positions negative and mode 3 doubles a size, so keep generous signed width.
    function automatic signed [19:0] org_pos(
        input [1:0] m, input [15:0] p, input [15:0] s);
        logic signed [19:0] pp, ss;
        begin
            pp = $signed({1'b0,p});
            ss = $signed({1'b0,s});
            case (m)
                2'd0: org_pos = pp;
                2'd1: org_pos = pp - (ss >>> 1);
                default: org_pos = pp - ss; // modes 2 and 3
            endcase
        end
    endfunction

    function automatic signed [19:0] org_size(
        input [1:0] m, input [15:0] s);
        logic signed [19:0] ss;
        begin
            ss = $signed({1'b0,s});
            org_size = (m == 2'd3) ? (ss <<< 1) : ss;
        end
    endfunction

    function automatic signed [20:0] collision(
        input signed [19:0] p1, input signed [19:0] s1,
        input signed [19:0] p2, input signed [19:0] s2);
        logic signed [20:0] a1, a2, b1, b2;
        begin
            a1=p1; a2=p2; b1=s1; b2=s2;
            if ((a2 >= a1) && ((a2+b2) <= (a1+b1)))
                collision = b2;
            else if ((a1 >= a2) && ((a1+b1) <= (a2+b2)))
                collision = b1;
            else begin
                if (a2 < a1) begin
                    a1=p2; a2=p1; b1=s2; b2=s1;
                end
                collision = a1 + b1 - a2;
            end
        end
    endfunction
    wire signed [19:0] x1p = org_pos(mode[1:0],   x1po, x1so);
    wire signed [19:0] y1p = org_pos(mode[3:2],   y1po, y1so);
    wire signed [19:0] z1p = org_pos(mode[5:4],   z1po, z1so);
    wire signed [19:0] x2p = org_pos(mode[9:8],   x2po, x2so);
    wire signed [19:0] y2p = org_pos(mode[11:10], y2po, y2so);
    wire signed [19:0] z2p = org_pos(mode[13:12], z2po, z2so);

    wire signed [19:0] x1s = org_size(mode[1:0],   x1so);
    wire signed [19:0] y1s = org_size(mode[3:2],   y1so);
    wire signed [19:0] z1s = org_size(mode[5:4],   z1so);
    wire signed [19:0] x2s = org_size(mode[9:8],   x2so);
    wire signed [19:0] y2s = org_size(mode[11:10], y2so);
    wire signed [19:0] z2s = org_size(mode[13:12], z2so);

    wire signed [20:0] x_coll = collision(x1p,x1s,x2p,x2s);
    wire signed [20:0] y_coll = collision(y1p,y1s,y2p,y2s);
    wire signed [20:0] z_coll = collision(z1p,z1s,z2p,z2s);

    function automatic [15:0] absdiff16(input [15:0] a, input [15:0] b);
        begin absdiff16 = (a >= b) ? (a-b) : (b-a); end
    endfunction

    logic [15:0] flags;
    always_comb begin
        flags = 16'h0000;
        if      (y1p >  y2p) flags |= 16'h2000;
        else if (y1p == y2p) flags |= 16'h4000;
        else                  flags |= 16'h8000;
        if (y_coll < 0)       flags |= 16'h1000;
        if      (x1p >  x2p) flags |= 16'h0200;
        else if (x1p == x2p) flags |= 16'h0400;
        else                  flags |= 16'h0800;
        if (x_coll < 0)       flags |= 16'h0100;

        if      (z1p >  z2p) flags |= 16'h0020;
        else if (z1p == z2p) flags |= 16'h0040;
        else                  flags |= 16'h0080;
        if (z_coll < 0)       flags |= 16'h0010;

        if ((x_coll>=0)&&(y_coll>=0)&&(z_coll>=0)) flags |= 16'h0008;
        if ((x_coll>=0)&&(z_coll>=0))              flags |= 16'h0004;
        if ((y_coll>=0)&&(z_coll>=0))              flags |= 16'h0002;
        if ((x_coll>=0)&&(y_coll>=0))              flags |= 16'h0001;
    end

    // MAME type 2 uses idx=offset*4, so these are WORD offsets, not byte offsets.
    always_comb begin
        case (addr)
            6'h00,6'h04: dout = x_coll[15:0];
            6'h01,6'h05: dout = y_coll[15:0];
            6'h06:       dout = z_coll[15:0];
            6'h02,6'h07: dout = flags;
            6'h0a:       dout = rnd;
            6'h10: dout=x1po; 6'h11: dout=x1so;
            6'h12: dout=y1po; 6'h13: dout=y1so;
            6'h14: dout=z1po; 6'h15: dout=z1so;
            6'h16: dout=x2po; 6'h17: dout=x2so;
            6'h18: dout=y2po; 6'h19: dout=y2so;
            6'h1a: dout=z2po; 6'h1b: dout=z2so;
            6'h20: dout=absdiff16(x2po,x1po);
            6'h21: dout=absdiff16(y2po,y1po);
            6'h22: dout=absdiff16(z2po,z1po);
            default: dout=16'h0000;
        endcase
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            x1po<=0; x1so<=0; y1po<=0; y1so<=0; z1po<=0; z1so<=0;
            x2po<=0; x2so<=0; y2po<=0; y2so<=0; z2po<=0; z2so<=0;
            mode<=0;
        end else if (we) begin
            case (addr)
                6'h00,6'h0a: x1po<=wdata;
                6'h01,6'h0b: x1so<=wdata;
                6'h02,6'h0c: y1po<=wdata;
                6'h03,6'h0d: y1so<=wdata;
                6'h04,6'h16: x2po<=wdata;
                6'h05,6'h17: x2so<=wdata;
                6'h06,6'h18: y2po<=wdata;
                6'h07,6'h19: y2so<=wdata;
                6'h0e,6'h14: z1po<=wdata;
                6'h0f,6'h15: z1so<=wdata;
                6'h08,6'h1a: z2po<=wdata;
                6'h09,6'h1b: z2so<=wdata;
                6'h1c: mode<=wdata;
                default: ;
            endcase
        end
    end
endmodule

`default_nettype wire
