// SPDX-License-Identifier: BSD-3-Clause
// CALC3 MAME original run command transfer semantics:
// - First TWO decrypted bytes become transfer header at commandaddr.
// - Bytes 2..length-1 are stored at current RAM write pointer+(index-2).
// - On successful full stream, write back current pointer (big endian) at
//   commandaddr + signed 8-bit commandunk, then bump stack pointer by
//   (length+3)&~1. All MCU writes obey memory_grant and word byte lanes.
// - No fake ready for mode 06/07/08 zero-length commands or invalid key.
// - Live CPU command handshake MUST wait for done; not yet wired to top.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_mame_transfer_writer(
 input wire clk,input wire reset,input wire start,
 input wire [31:0] current_write_address,
 input wire [15:0] command_address,
 input wire [7:0] command_unknown,
 input wire [15:0] payload_length,
 input wire stream_valid,input wire [7:0] stream_data,
 input wire [15:0] stream_index,input wire stream_last,
 input wire stream_done,input wire stream_error,
 input wire memory_grant,
 output wire stream_ready,
 output wire mcu_en,output wire mcu_we,
 output logic [15:0] mcu_addr,output logic [7:0] mcu_data,
 output wire busy,output logic done,output logic error,
 output logic [31:0] next_write_address
);
 typedef enum logic [3:0]{
  S_IDLE,S_DATA,S_H0,S_H1,S_P0,S_P1,S_P2,S_P3,S_DONE,S_ERROR
 } phase_t;
 phase_t st=S_IDLE;
 logic [31:0] ptr_q;
 logic [15:0] cmd_q,length_q,index_q;
 logic [7:0] unk_q,header0,header1;
 logic [16:0] ptr_dst;
 logic [16:0] body_end;
 logic [16:0] command_end;
 logic [17:0] ptr_end;
 wire [16:0] pointer_command_location=
   {1'b0,command_address}+{{9{command_unknown[7]}},command_unknown};
 wire [16:0] body_location={1'b0,ptr_q[15:0]}+{1'b0,index_q}-17'd2;
 wire valid_data_index=(stream_index==index_q)&&
                     (stream_last==(index_q==length_q-16'd1))&&
                     (index_q<length_q);
 wire data_write=(st==S_DATA)&&stream_valid&&
                  index_q>=16'd2&&valid_data_index&&
                  memory_grant&&!stream_error;
 wire data_header=(st==S_DATA)&&stream_valid&&
                   index_q<16'd2&&valid_data_index&&!stream_error;
 wire side_effect=(st==S_H0||st==S_H1||st==S_P0||
                   st==S_P1||st==S_P2||st==S_P3);
 assign busy=(st!=S_IDLE&&st!=S_DONE&&st!=S_ERROR);
 assign stream_ready=data_header||data_write;
 assign mcu_we=data_write||(side_effect&&memory_grant);
 assign mcu_en=mcu_we;
 always_comb begin
  mcu_addr=0;mcu_data=0;
  if(data_write)begin
   mcu_addr=body_location[15:0];mcu_data=stream_data;
  end else if(side_effect)begin
   case(st)
    S_H0:begin mcu_addr=cmd_q;mcu_data=header0;end
    S_H1:begin mcu_addr=cmd_q+16'd1;mcu_data=header1;end
    S_P0:begin mcu_addr=ptr_dst[15:0];mcu_data=ptr_q[31:24];end
    S_P1:begin mcu_addr=ptr_dst[15:0]+16'd1;mcu_data=ptr_q[23:16];end
    S_P2:begin mcu_addr=ptr_dst[15:0]+16'd2;mcu_data=ptr_q[15:8];end
    S_P3:begin mcu_addr=ptr_dst[15:0]+16'd3;mcu_data=ptr_q[7:0];end
    default:;
   endcase
  end
 end
 assign ptr_end={1'b0,command_address}+
       {{10{command_unknown[7]}},command_unknown}+18'd4;
 assign command_end={1'b0,command_address}+17'd2;
 assign body_end={1'b0,current_write_address[15:0]}+
       ({1'b0,payload_length}-17'd2);
 always_ff @(posedge clk)begin
  if(reset)begin
    st<=S_IDLE;done<=0;error<=0;
    ptr_q<=0;cmd_q<=0;length_q<=0;index_q<=0;
    unk_q<=0;header0<=0;header1<=0;ptr_dst<=0;
    next_write_address<=0;
  end else begin
   done<=0;
   if(start)begin
    if(st!=S_IDLE)begin st<=S_ERROR;error<=1;end
    else begin
     ptr_q<=current_write_address;cmd_q<=command_address;
     length_q<=payload_length;index_q<=0;unk_q<=command_unknown;
     ptr_dst<=pointer_command_location;header0<=0;header1<=0;
     next_write_address<=0;error<=0;
     if(payload_length<16'd2||
        current_write_address[31:16]!=16'h0020||
        body_end>17'h10000||
        command_end>17'h10000||
        pointer_command_location[16]||
        ptr_end>18'h10000||
        ({1'b0,current_write_address}+{1'b0,(({16'd0,payload_length}+32'd3)&32'hfffffffe)})>=33'h00210000)begin
       st<=S_ERROR;error<=1;
     end else st<=S_DATA;
    end
   end else case(st)
    S_DATA:begin
     if(stream_error|| (stream_valid&&!valid_data_index))begin
       error<=1;st<=S_ERROR;
     end else if(stream_done)begin
       if(index_q==length_q)st<=S_H0;
       else begin error<=1;st<=S_ERROR;end
     end else if(stream_ready)begin
       if(index_q==0)header0<=stream_data;
       else if(index_q==1)header1<=stream_data;
       index_q<=index_q+16'd1;
     end
    end
    S_H0:if(memory_grant)st<=S_H1;
    S_H1:if(memory_grant)st<=S_P0;
    S_P0:if(memory_grant)st<=S_P1;
    S_P1:if(memory_grant)st<=S_P2;
    S_P2:if(memory_grant)st<=S_P3;
    S_P3:if(memory_grant)begin
      next_write_address<=ptr_q+((({16'd0,length_q}+32'd3)&32'hfffffffe));
      st<=S_DONE;
    end
    S_DONE:begin done<=1;st<=S_IDLE;end
    default:;
   endcase
  end
 end
endmodule
`default_nettype wire
