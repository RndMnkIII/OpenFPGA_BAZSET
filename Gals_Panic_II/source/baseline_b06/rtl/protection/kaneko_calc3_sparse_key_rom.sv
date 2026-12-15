// SPDX-License-Identifier: BSD-3-Clause
// Published pinned MAME CALC3 key data (36/256 valid keys; 64 bytes per row).
// This is NOT encrypted nor decrypted game ROM content. Efficient inferred
// 2304-byte Cyclone-V M10K ROM instead of full 256*64 16KiB table.
// One 48MHz cycle response; caller must pair valid/q with requested index.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_sparse_key_rom(
 input wire clk,input wire [7:0] key_id,input wire [5:0] position,
 output logic key_valid,output logic [7:0] key_data
);
 (* ramstyle="M10K" *) logic [7:0] keymem[0:2303];
 initial $readmemh("rtl/protection/calc3_mame_keys_sparse.hex",keymem);
 logic dec_valid; logic [5:0] slot;
 always_comb begin
  dec_valid=0;slot=0;
  case(key_id)
   8'h00:begin dec_valid=1;slot=6'd0;end
   8'h01:begin dec_valid=1;slot=6'd1;end
   8'h04:begin dec_valid=1;slot=6'd2;end
   8'h05:begin dec_valid=1;slot=6'd3;end
   8'h10:begin dec_valid=1;slot=6'd4;end
   8'h11:begin dec_valid=1;slot=6'd5;end
   8'h12:begin dec_valid=1;slot=6'd6;end
   8'h13:begin dec_valid=1;slot=6'd7;end
   8'h14:begin dec_valid=1;slot=6'd8;end
   8'h15:begin dec_valid=1;slot=6'd9;end
   8'h16:begin dec_valid=1;slot=6'd10;end
   8'h17:begin dec_valid=1;slot=6'd11;end
   8'h18:begin dec_valid=1;slot=6'd12;end
   8'h19:begin dec_valid=1;slot=6'd13;end
   8'h1a:begin dec_valid=1;slot=6'd14;end
   8'h1b:begin dec_valid=1;slot=6'd15;end
   8'h22:begin dec_valid=1;slot=6'd16;end
   8'h24:begin dec_valid=1;slot=6'd17;end
   8'h31:begin dec_valid=1;slot=6'd18;end
   8'h32:begin dec_valid=1;slot=6'd19;end
   8'h34:begin dec_valid=1;slot=6'd20;end
   8'h36:begin dec_valid=1;slot=6'd21;end
   8'h38:begin dec_valid=1;slot=6'd22;end
   8'h39:begin dec_valid=1;slot=6'd23;end
   8'h3a:begin dec_valid=1;slot=6'd24;end
   8'h3f:begin dec_valid=1;slot=6'd25;end
   8'h80:begin dec_valid=1;slot=6'd26;end
   8'h89:begin dec_valid=1;slot=6'd27;end
   8'ha1:begin dec_valid=1;slot=6'd28;end
   8'ha7:begin dec_valid=1;slot=6'd29;end
   8'haf:begin dec_valid=1;slot=6'd30;end
   8'hb0:begin dec_valid=1;slot=6'd31;end
   8'hb7:begin dec_valid=1;slot=6'd32;end
   8'hbb:begin dec_valid=1;slot=6'd33;end
   8'hbc:begin dec_valid=1;slot=6'd34;end
   8'hbf:begin dec_valid=1;slot=6'd35;end
   default:begin dec_valid=0;slot=0;end
  endcase
 end
 always_ff @(posedge clk)begin
  key_valid<=dec_valid;
  key_data<=keymem[{slot,position}];
 end
endmodule
`default_nettype wire
