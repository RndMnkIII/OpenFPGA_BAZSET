// Based on MAME segaic16.cpp, resnet.cpp (Aaron Giles, Nicola Salmoria and others, BSD-3-Clause)
module s16a_vid_pal
(
    input  logic [15:0] w,
    input  logic        effect,
    output logic  [7:0] r,
    output logic  [7:0] g,
    output logic  [7:0] b
);

    function automatic logic [7:0] w_normal(input logic [4:0] v);
        case (v)
            5'd0: w_normal = 8'd0;
            5'd1: w_normal = 8'd8;
            5'd2: w_normal = 8'd16;
            5'd3: w_normal = 8'd25;
            5'd4: w_normal = 8'd33;
            5'd5: w_normal = 8'd41;
            5'd6: w_normal = 8'd49;
            5'd7: w_normal = 8'd58;
            5'd8: w_normal = 8'd66;
            5'd9: w_normal = 8'd74;
            5'd10: w_normal = 8'd82;
            5'd11: w_normal = 8'd91;
            5'd12: w_normal = 8'd99;
            5'd13: w_normal = 8'd107;
            5'd14: w_normal = 8'd115;
            5'd15: w_normal = 8'd123;
            5'd16: w_normal = 8'd132;
            5'd17: w_normal = 8'd140;
            5'd18: w_normal = 8'd148;
            5'd19: w_normal = 8'd156;
            5'd20: w_normal = 8'd164;
            5'd21: w_normal = 8'd173;
            5'd22: w_normal = 8'd181;
            5'd23: w_normal = 8'd189;
            5'd24: w_normal = 8'd197;
            5'd25: w_normal = 8'd206;
            5'd26: w_normal = 8'd214;
            5'd27: w_normal = 8'd222;
            5'd28: w_normal = 8'd230;
            5'd29: w_normal = 8'd239;
            5'd30: w_normal = 8'd247;
            5'd31: w_normal = 8'd255;
            default: w_normal = 8'd0;
        endcase
    endfunction

    function automatic logic [7:0] w_shadow(input logic [4:0] v);
        case (v)
            5'd0: w_shadow = 8'd0;
            5'd1: w_shadow = 8'd7;
            5'd2: w_shadow = 8'd13;
            5'd3: w_shadow = 8'd20;
            5'd4: w_shadow = 8'd26;
            5'd5: w_shadow = 8'd32;
            5'd6: w_shadow = 8'd39;
            5'd7: w_shadow = 8'd45;
            5'd8: w_shadow = 8'd52;
            5'd9: w_shadow = 8'd58;
            5'd10: w_shadow = 8'd64;
            5'd11: w_shadow = 8'd71;
            5'd12: w_shadow = 8'd77;
            5'd13: w_shadow = 8'd84;
            5'd14: w_shadow = 8'd90;
            5'd15: w_shadow = 8'd97;
            5'd16: w_shadow = 8'd103;
            5'd17: w_shadow = 8'd110;
            5'd18: w_shadow = 8'd116;
            5'd19: w_shadow = 8'd123;
            5'd20: w_shadow = 8'd129;
            5'd21: w_shadow = 8'd136;
            5'd22: w_shadow = 8'd142;
            5'd23: w_shadow = 8'd149;
            5'd24: w_shadow = 8'd155;
            5'd25: w_shadow = 8'd161;
            5'd26: w_shadow = 8'd168;
            5'd27: w_shadow = 8'd174;
            5'd28: w_shadow = 8'd181;
            5'd29: w_shadow = 8'd187;
            5'd30: w_shadow = 8'd193;
            5'd31: w_shadow = 8'd200;
            default: w_shadow = 8'd0;
        endcase
    endfunction

    function automatic logic [7:0] w_hilight(input logic [4:0] v);
        case (v)
            5'd0: w_hilight = 8'd55;
            5'd1: w_hilight = 8'd62;
            5'd2: w_hilight = 8'd68;
            5'd3: w_hilight = 8'd74;
            5'd4: w_hilight = 8'd81;
            5'd5: w_hilight = 8'd87;
            5'd6: w_hilight = 8'd94;
            5'd7: w_hilight = 8'd100;
            5'd8: w_hilight = 8'd106;
            5'd9: w_hilight = 8'd113;
            5'd10: w_hilight = 8'd119;
            5'd11: w_hilight = 8'd126;
            5'd12: w_hilight = 8'd132;
            5'd13: w_hilight = 8'd139;
            5'd14: w_hilight = 8'd145;
            5'd15: w_hilight = 8'd152;
            5'd16: w_hilight = 8'd158;
            5'd17: w_hilight = 8'd165;
            5'd18: w_hilight = 8'd171;
            5'd19: w_hilight = 8'd178;
            5'd20: w_hilight = 8'd184;
            5'd21: w_hilight = 8'd191;
            5'd22: w_hilight = 8'd197;
            5'd23: w_hilight = 8'd203;
            5'd24: w_hilight = 8'd210;
            5'd25: w_hilight = 8'd216;
            5'd26: w_hilight = 8'd223;
            5'd27: w_hilight = 8'd229;
            5'd28: w_hilight = 8'd235;
            5'd29: w_hilight = 8'd242;
            5'd30: w_hilight = 8'd248;
            5'd31: w_hilight = 8'd255;
            default: w_hilight = 8'd0;
        endcase
    endfunction

    wire [4:0] r5 = {w[3:0], w[12]};
    wire [4:0] g5 = {w[7:4], w[13]};
    wire [4:0] b5 = {w[11:8], w[14]};

    always_comb begin
        if (!effect) begin
            r = w_normal(r5);
            g = w_normal(g5);
            b = w_normal(b5);
        end
        else if (w[15]) begin
            r = w_hilight(r5);
            g = w_hilight(g5);
            b = w_hilight(b5);
        end
        else begin
            r = w_shadow(r5);
            g = w_shadow(g5);
            b = w_shadow(b5);
        end
    end

endmodule
