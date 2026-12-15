// SPDX-License-Identifier: BSD-3-Clause
// CALC3 byte arithmetic based on MAME kaneko_calc3.cpp, held under BSD-3.
// This unit reads NO ROM itself. Inputs are *original* encrypted ROM byte,
// current decoded key/inline byte and scanline-independent DMA index state.
// No game ROM bytes/predecrypted arrays/clock changes; no fake DMA ack.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_decrypt_alu(
 input wire [7:0] encrypted_byte,key_byte,inline_byte,
 input wire [7:0] flags,inline_size,inline_pos,
 input wire inline_epoch_odd,abs_odd,
 output logic [7:0] decrypted_byte
);
 wire [3:0] shift=flags[7:4];
 wire [1:0] subt=flags[1:0],alt=flags[3:2];
 function automatic [7:0] rot(input logic [7:0] v,input logic [3:0] b);
  integer n;
  begin
   n=b&7;
   if(n==0)rot=v;
   else rot=(v<<n)|(v>>(8-n));
  end
 endfunction
function automatic [7:0] extra_lut(input logic [6:0] i);
begin
 case(i)
   7'd0: extra_lut=8'h14;
   7'd1: extra_lut=8'hf0;
   7'd2: extra_lut=8'hf8;
   7'd3: extra_lut=8'hd2;
   7'd4: extra_lut=8'hbe;
   7'd5: extra_lut=8'hfc;
   7'd6: extra_lut=8'hac;
   7'd7: extra_lut=8'h86;
   7'd8: extra_lut=8'h64;
   7'd9: extra_lut=8'h08;
   7'd10: extra_lut=8'h0c;
   7'd11: extra_lut=8'h74;
   7'd12: extra_lut=8'hd6;
   7'd13: extra_lut=8'h6a;
   7'd14: extra_lut=8'h24;
   7'd15: extra_lut=8'h12;
   7'd16: extra_lut=8'h1a;
   7'd17: extra_lut=8'h72;
   7'd18: extra_lut=8'hba;
   7'd19: extra_lut=8'h48;
   7'd20: extra_lut=8'h76;
   7'd21: extra_lut=8'h66;
   7'd22: extra_lut=8'h4a;
   7'd23: extra_lut=8'h7c;
   7'd24: extra_lut=8'h5c;
   7'd25: extra_lut=8'h82;
   7'd26: extra_lut=8'h0a;
   7'd27: extra_lut=8'h86;
   7'd28: extra_lut=8'h82;
   7'd29: extra_lut=8'h02;
   7'd30: extra_lut=8'he6;
   default: extra_lut=8'h00;
 endcase
end
endfunction

function automatic [7:0] extra2_lut(input logic [6:0] i);
begin
 case(i)
   7'd0: extra2_lut=8'h2f;
   7'd1: extra2_lut=8'h04;
   7'd2: extra2_lut=8'hd1;
   7'd3: extra2_lut=8'h69;
   7'd4: extra2_lut=8'had;
   7'd5: extra2_lut=8'heb;
   7'd6: extra2_lut=8'h10;
   7'd7: extra2_lut=8'h95;
   7'd8: extra2_lut=8'hb0;
   7'd9: extra2_lut=8'h2f;
   7'd10: extra2_lut=8'h0a;
   7'd11: extra2_lut=8'h83;
   7'd12: extra2_lut=8'h7d;
   7'd13: extra2_lut=8'h4e;
   7'd14: extra2_lut=8'h2a;
   7'd15: extra2_lut=8'h07;
   7'd16: extra2_lut=8'h89;
   7'd17: extra2_lut=8'h52;
   7'd18: extra2_lut=8'hca;
   7'd19: extra2_lut=8'h41;
   7'd20: extra2_lut=8'hf1;
   7'd21: extra2_lut=8'h4f;
   7'd22: extra2_lut=8'haf;
   7'd23: extra2_lut=8'h1c;
   7'd24: extra2_lut=8'h01;
   7'd25: extra2_lut=8'he9;
   7'd26: extra2_lut=8'h89;
   7'd27: extra2_lut=8'hd2;
   7'd28: extra2_lut=8'haf;
   7'd29: extra2_lut=8'hcd;
   default: extra2_lut=8'h00;
 endcase
end
endfunction

 logic [7:0] v;
 always_comb begin
  v=encrypted_byte;
  if(inline_size!=0)begin
   if(subt==2'd3&&alt==2'd0)begin
    v=encrypted_byte-inline_byte;
    if(!inline_pos[0])v=v-extra_lut(inline_pos[7:1]);
   end else if(!inline_epoch_odd)begin
    if(inline_pos[0])begin
     v=encrypted_byte-inline_byte;
     v=rot(v,shift);
    end else begin
     if(subt!=2'd2)
       v=encrypted_byte-inline_byte-extra_lut(inline_pos[7:1]);
     else
       v=encrypted_byte+inline_byte+extra_lut(inline_pos[7:1]);
     v=rot(v,4'd8-shift);
    end
   end else if(!inline_pos[0])begin
    v=encrypted_byte-inline_byte;
    v=rot(v,shift);
   end else begin
    if(subt!=2'd2)v=encrypted_byte-extra2_lut(inline_pos[7:1]);
    else v=encrypted_byte+extra2_lut(inline_pos[7:1]);
    v=rot(v,4'd8-shift);
   end
  end else begin
   if(subt==2'd1)begin
    if(abs_odd)v=encrypted_byte+key_byte;
    else v=encrypted_byte-key_byte;
   end else if(subt==2'd2)begin
    if(abs_odd)v=encrypted_byte-key_byte;
    else v=encrypted_byte+key_byte;
   end else if(subt==2'd3)v=encrypted_byte-key_byte;
   if(alt==2'd1)v=rot(v,4'd8-shift);
   else if(alt==2'd2)v=rot(v,shift);
   else if(abs_odd)v=rot(v,shift);
   else v=rot(v,4'd8-shift);
  end
  decrypted_byte=v;
 end
endmodule
`default_nettype wire
