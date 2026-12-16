// SPDX-License-Identifier: GPL-3.0-or-later
// APF one-dword staging serializer. Bridge writes have NO ready/backpressure.
// A second raw dword before staging space is available is fatal; never overwrite.
// File wire byte order b0,b1,b2,b3. Pinned io_bridge_peripheral.v presents
// big-endian {b0,b1,b2,b3} if bridge_endian_little=0, else {b3,b2,b1,b0}.
// Native loader needs little-endian word {b1,b0}, followed by {b3,b2}.
// User-tested UPL P010 uses bridge_endian_little=0 and the same byte swap.
// 128MiB non-wrapping aperture window, exact configured image size (4B aligned).
// No image contract by default, no byte enables, no writes to APF F8xxxxxx.
module zt_pocket_apf_dword_ingress_p005 #(
 parameter integer IMAGE_WORDS=0,
 parameter [31:0] APERTURE_BASE=32'h10000000,
 parameter BRIDGE_LITTLE=1'b0
)(
 input wire clk_host,cold_reset,stream_permit,apf_allcomplete,
 input wire bridge_wr,
 input wire [31:0] bridge_addr,bridge_wr_data,
 output wire out_valid,
 input wire out_ready,
 output wire [26:0] out_addr,
 output wire [15:0] out_data,
 output reg source_pending=0,
 output reg stream_fault=0,
 output wire aperture_selected,config_valid
);
 localparam integer DWORDS=IMAGE_WORDS/2;
 localparam [25:0] DWORD_LIMIT=DWORDS;
 assign config_valid=(IMAGE_WORDS>=2)&&(IMAGE_WORDS<=67108864)&&
      ((IMAGE_WORDS%2)==0)&&(APERTURE_BASE[26:0]==0)&&
      (APERTURE_BASE[31:24]!=8'hf8);
 // Exact high bits and reserved framework range, no partial-address aliasing.
 assign aperture_selected=(bridge_addr[31:27]==APERTURE_BASE[31:27])&&
                          (bridge_addr[31:24]!=8'hf8);
 wire raw_write=bridge_wr&&aperture_selected;
 reg [25:0] next_dword=0;
 reg [26:0] saved_offset=0;
 reg [31:0] saved_data=0;
 reg second=0;
 assign out_valid=!cold_reset&&!stream_fault&&stream_permit&&source_pending;
 assign out_addr=saved_offset+{25'b0,second,1'b0};
 assign out_data=second?saved_data[31:16]:saved_data[15:0];
 wire fire=out_valid&&out_ready;
 wire space=!source_pending||(second&&fire);
 wire exact_addr=(bridge_addr[26:0]=={next_dword[24:0],2'b00});
 wire valid_new=config_valid&&stream_permit&&!apf_allcomplete&&space&&
                (next_dword<DWORD_LIMIT)&&exact_addr;
 always @(posedge clk_host) begin
   if(cold_reset) begin
     source_pending<=0;stream_fault<=0;next_dword<=0;
     saved_offset<=0;saved_data<=0;second<=0;
   end else if(!stream_fault) begin
     if(fire) begin
       if(second) source_pending<=0;
       else second<=1;
     end
     if(source_pending&&!stream_permit) stream_fault<=1;
     if(raw_write) begin
       if(!valid_new) stream_fault<=1;
       else begin
         source_pending<=1;
         second<=0;
         saved_offset<=bridge_addr[26:0];
         saved_data<=BRIDGE_LITTLE?bridge_wr_data:
            {bridge_wr_data[7:0],bridge_wr_data[15:8],
             bridge_wr_data[23:16],bridge_wr_data[31:24]};
         next_dword<=next_dword+1'b1;
       end
     end
   end
 end
endmodule
