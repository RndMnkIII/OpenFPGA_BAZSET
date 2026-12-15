// SPDX-License-Identifier: BSD-3-Clause
// Fail-closed sink for verified CALC3 decrypted byte stream to 64KiB
// shared 68000/MCU RAM (CPU high byte at even address, low byte at odd).
// A separate MCU arbiter grants writes; producer stalls on a denied grant.
// No transfer ready on partial, invalid length/index/last, or stream error.
// Not connected to live CPU or ordinary game DMA until full integration.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_dma_byte_writer(
 input wire clk,input wire reset,input wire start,
 input wire [15:0] dst_base,byte_count,
 input wire stream_valid,input wire [7:0] stream_data,
 input wire [15:0] stream_index,input wire stream_last,
 input wire stream_done,input wire stream_error,
 input wire memory_grant,
 output wire stream_ready,
 output wire mcu_en,output wire mcu_we,
 output wire [15:0] mcu_addr,output wire [7:0] mcu_din,
 output logic busy,output logic done,output logic error
);
 logic [15:0] base_q,len_q,written;
 logic [16:0] last_exclusive;
 logic [16:0] target_addr;
 wire index_ok=(stream_index==written);
 wire last_ok=(stream_last==(written==len_q-16'd1));
 wire in_range=(target_addr<17'h10000);
 wire accept=busy&&stream_valid&&memory_grant&&
              !error&&index_ok&&last_ok&&in_range&&
              written<len_q&&!stream_error;
 assign stream_ready=accept;
 assign mcu_en=accept;
 assign mcu_we=accept;
 assign mcu_addr=target_addr[15:0];
 assign mcu_din=stream_data;
 always_comb target_addr={1'b0,base_q}+{1'b0,written};
 always_ff @(posedge clk)begin
  if(reset)begin
   base_q<=0;len_q<=0;written<=0;last_exclusive<=0;
   busy<=0;done<=0;error<=0;
  end else begin
   done<=0;
   if(start)begin
    if(busy)begin busy<=0;error<=1;end
    else begin
     base_q<=dst_base;len_q<=byte_count;written<=0;
     last_exclusive<={1'b0,dst_base}+{1'b0,byte_count};
     error<=0;
     if(byte_count==0||({1'b0,dst_base}+{1'b0,byte_count})>17'h10000)begin
      busy<=0;error<=1;
     end else busy<=1;
    end
   end else if(busy)begin
    if(stream_error||(stream_valid&&
        (!index_ok||!last_ok||!in_range||written>=len_q)))begin
      error<=1;busy<=0;
    end else if(stream_done)begin
      if(written==len_q)done<=1;
      else error<=1;
      busy<=0;
    end else if(accept)written<=written+16'd1;
   end
  end
 end
endmodule
`default_nettype wire
