// SPDX-License-Identifier: GPL-3.0-or-later
// Isolated Pocket candidate: serial reflected CRC32, one input bit per sys edge.
// APF transport guarantees at least 8 system cycles between byte strobes.
// CRC completion is delayed across the final 7 busy edges; no early ROM acceptance.
module chack_rom0_loader #(
  parameter [31:0] EXPECTED_CRC32=32'hf0a3a2db,
  parameter integer TOTAL_BYTES=77824,
  parameter integer STORE_BYTES=TOTAL_BYTES
)(
 input logic clk_sys,reset,ioctl_download,
 input logic [7:0] ioctl_index,
 input logic ioctl_wr,
 input logic [24:0] ioctl_addr,
 input logic [7:0] ioctl_dout,
 output logic rom0_ready,rom0_reject,
 output logic [16:0] loaded_bytes,
 output logic [31:0] finished_crc32,
 input logic rd_req,
 input logic [16:0] rd_addr,
 output logic [7:0] rd_data,
 output logic rd_valid
);
 localparam [16:0] TOTAL_17=17'(TOTAL_BYTES), STORE_17=17'(STORE_BYTES);
 (* ramstyle="M10K" *) logic [7:0] rom[0:STORE_BYTES-1];
 logic [7:0] store_rd_data;
 logic dropped_rd_q;
 assign rd_data=dropped_rd_q?8'hff:store_rd_data;
 logic was_rom0,bad_transfer,final_pending;
 logic [31:0] rolling_crc;
 logic [6:0] bits_q;
 logic [2:0] bits_left;
 wire active=ioctl_download&&ioctl_index==8'd0;
 wire new_transfer=active&&!was_rom0;
 wire busy=(bits_left!=0);
 wire wait_byte=reset||busy||final_pending;
 wire address_ok=(ioctl_addr==(was_rom0?{8'd0,loaded_bytes}:25'd0))
                 &&(!was_rom0||loaded_bytes<TOTAL_17);
 wire accept_byte=active&&ioctl_wr&&!wait_byte&&address_ok;
 wire [31:0] crc_state=new_transfer?32'hffffffff:rolling_crc;
 wire feedback=crc_state[0]^(busy?bits_q[0]:ioctl_dout[0]);
 // One shared polynomial stage: no eight-bit unrolled combinational cone.
 wire [31:0] crc_next={1'b0,crc_state[31:1]}^(feedback?32'hedb88320:32'd0);
 always_ff @(posedge clk_sys) begin
   if(accept_byte&&ioctl_addr<{8'd0,STORE_17})
     rom[ioctl_addr[16:0]]<=ioctl_dout;
 end
 always_ff @(posedge clk_sys) begin
   if(rd_req&&rd_addr<STORE_17)
     store_rd_data<=rom[rd_addr];
   if(rd_req&&rd_addr<TOTAL_17)
     dropped_rd_q<=(rd_addr>=STORE_17);
 end
 always_ff @(posedge clk_sys) begin
   if(reset)begin
     was_rom0<=0;bad_transfer<=0;final_pending<=0;
     rolling_crc<=32'hffffffff;bits_q<=0;bits_left<=0;
     rom0_ready<=0;rom0_reject<=0;loaded_bytes<=0;finished_crc32<=0;rd_valid<=0;
   end else begin
     was_rom0<=active;
     rd_valid<=rd_req&&rom0_ready&&!active&&(rd_addr<TOTAL_17);
     if(new_transfer)begin
       // A second transaction during final busy edges is malformed.
       rom0_ready<=0;rom0_reject<=0;loaded_bytes<=0;rolling_crc<=32'hffffffff;
       bad_transfer<=busy||final_pending;
       if(busy||final_pending)begin
         bits_left<=0;final_pending<=0;
       end
     end
     // A strobe while wait high violates transport contract; fail closed.
     if(active&&ioctl_wr&&!accept_byte)bad_transfer<=1;
     if(accept_byte)begin
       loaded_bytes<=was_rom0?loaded_bytes+17'd1:17'd1;
       rolling_crc<=crc_next;
       bits_q<=ioctl_dout[7:1];
       bits_left<=3'd7;
     end else if(busy&&!new_transfer)begin
       rolling_crc<=crc_next;
       bits_q<={1'b0,bits_q[6:1]};
       bits_left<=bits_left-3'd1;
     end
     // Hold finalization across the last byte's unfinished serial bits.
     // APF 'drained' alone is not proof of game ROM validity.
     if(!active&&(was_rom0||final_pending))begin
       if(busy)final_pending<=1;
       else begin
         final_pending<=0;
         finished_crc32<=~rolling_crc;
         if(!bad_transfer&&loaded_bytes==TOTAL_17&&(~rolling_crc)==EXPECTED_CRC32)
           rom0_ready<=1;
         else rom0_reject<=1;
       end
     end
   end
 end
endmodule
