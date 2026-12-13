// Derived from MRA default DIP bytes, inverted as upstream wrapper.
function [15:0] default_dips(input [7:0] mode);
begin case(mode)
8'd0: default_dips=16'h0000;
8'd1: default_dips=16'h0000;
8'd2: default_dips=16'h0001;
8'd3: default_dips=16'h0000;
8'd4: default_dips=16'h8001;
8'd5: default_dips=16'h0000;
8'd6: default_dips=16'h8001;
8'd7: default_dips=16'h8000;
8'd8: default_dips=16'h0001;
8'd9: default_dips=16'h0000;
8'd10: default_dips=16'h0000;
8'd12: default_dips=16'h8001;
8'd13: default_dips=16'h8000;
8'd15: default_dips=16'h0000;
8'd16: default_dips=16'h0000;
8'd17: default_dips=16'h0001;
8'd18: default_dips=16'h0000;
8'd19: default_dips=16'h0000;
8'd20: default_dips=16'h0001;
8'd22: default_dips=16'h0000;
8'd23: default_dips=16'h0000;
8'd24: default_dips=16'h0000;
8'd25: default_dips=16'h0000;
8'd26: default_dips=16'h0000;
8'd27: default_dips=16'h0000;
default: default_dips=16'h0000; endcase end endfunction
