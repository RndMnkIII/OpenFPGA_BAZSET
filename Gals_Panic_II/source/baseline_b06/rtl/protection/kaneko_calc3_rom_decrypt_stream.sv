// SPDX-License-Identifier: BSD-3-Clause
// Standalone original-ROM CALC3 stream: authenticated descriptor IN,
// original byte ROM request/ack OUT, key ROM + MAME decryption byte out.
// Not wired to MCU RAM/CPU: caller must handle table header and DMA policy.
// Keeps key ROM lookup 1 clock ahead of output; backpressure holds output.
// NEVER assert CPU/protection-ready from this sequencer alone.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_rom_decrypt_stream(
 input wire clk,input wire reset,input wire start,
 input wire [16:0] payload_base,inline_base,
 input wire [15:0] payload_length,
 input wire [7:0] inline_size,flags,key_id,
 output logic rom_req,output logic [16:0] rom_addr,
 input wire rom_ack,input wire [7:0] rom_data,
 output wire out_valid,output wire [7:0] out_data,
 output wire [15:0] out_index,output wire out_last,
 input wire out_ready,
 output wire busy,output logic done,output logic error
);
 typedef enum logic [2:0] {
   S_IDLE,S_INLINE_REQ,S_INLINE_WAIT,
   S_PAYLOAD_REQ,S_PAYLOAD_WAIT,S_EMIT,S_FAIL,S_DONE
 } state_t;
 state_t st=S_IDLE;
 logic [16:0] base_q,inline_q;
 logic [15:0] length_q,idx;
 logic [7:0] size_q,flags_q,key_q,position;
 logic epoch_odd;
 logic [7:0] inline_byte_q,encrypted_q;
 logic key_valid;
 wire [7:0] key_data;
 wire [7:0] decrypted;
 wire [17:0] total_end={1'b0,payload_base}+{2'b0,payload_length};
 wire [17:0] inline_end={1'b0,inline_base}+{10'd0,inline_size};
 kaneko_calc3_sparse_key_rom k(
  .clk(clk),.key_id(key_q),.position(idx[5:0]),
  .key_valid(key_valid),.key_data(key_data));
 kaneko_calc3_decrypt_alu a(
  .encrypted_byte(encrypted_q),.key_byte(key_data),
  .inline_byte(inline_byte_q),.flags(flags_q),.inline_size(size_q),
  .inline_pos(position),.inline_epoch_odd(epoch_odd),
  .abs_odd(idx[0]),.decrypted_byte(decrypted));
 assign busy=(st!=S_IDLE&&st!=S_DONE&&st!=S_FAIL);
 assign out_valid=(st==S_EMIT)&&(size_q!=0||key_valid);
 assign out_data=decrypted;
 assign out_index=idx;
 assign out_last=(idx==length_q-16'd1);
 always_comb begin
  rom_req=0;rom_addr=0;
  if(st==S_INLINE_REQ)begin
    rom_req=1;
    rom_addr=inline_q+{9'd0,position};
  end else if(st==S_PAYLOAD_REQ)begin
    rom_req=1;
    rom_addr=base_q+{1'b0,idx};
  end
 end
 always_ff @(posedge clk)begin
  if(reset)begin
   st<=S_IDLE;done<=0;error<=0;
   base_q<=0;inline_q<=0;length_q<=0;idx<=0;
   size_q<=0;flags_q<=0;key_q<=0;position<=0;epoch_odd<=0;
   inline_byte_q<=0;encrypted_q<=0;
  end else begin
   done<=0;
   if(start)begin
     if(st!=S_IDLE&&st!=S_DONE&&st!=S_FAIL)begin
       st<=S_FAIL;error<=1;  // don't restart an active transfer
     end else begin
       base_q<=payload_base;inline_q<=inline_base;
       length_q<=payload_length;size_q<=inline_size;
       flags_q<=flags;key_q<=key_id;
       idx<=0;position<=0;epoch_odd<=0;error<=0;
       if(total_end>18'h20000||inline_end>18'h20000)
          begin st<=S_FAIL;error<=1;end
       else if(payload_length==0)st<=S_DONE;
       else if(inline_size!=0)st<=S_INLINE_REQ;
       else st<=S_PAYLOAD_REQ;
     end
   end else case(st)
    S_INLINE_REQ: st<=S_INLINE_WAIT;
    S_INLINE_WAIT:if(rom_ack)begin
       inline_byte_q<=rom_data;st<=S_PAYLOAD_REQ;
    end
    S_PAYLOAD_REQ:st<=S_PAYLOAD_WAIT;
    S_PAYLOAD_WAIT:if(rom_ack)begin
       encrypted_q<=rom_data;st<=S_EMIT;
    end
    S_EMIT:begin
       if(size_q==0&&!key_valid)begin st<=S_FAIL;error<=1;end
       else if(out_ready)begin
        if(out_last)st<=S_DONE;
        else begin
         idx<=idx+16'd1;
         if(size_q!=0)begin
          if(position==size_q-8'd1)begin
           position<=0;epoch_odd<=!epoch_odd;
          end else position<=position+8'd1;
          st<=S_INLINE_REQ;
         end else st<=S_PAYLOAD_REQ;
        end
       end
    end
    S_DONE:begin done<=1;st<=S_IDLE;end
    default:;
   endcase
  end
 end
endmodule
`default_nettype wire
