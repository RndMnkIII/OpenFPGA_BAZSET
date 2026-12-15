// SPDX-License-Identifier: GPL-3.0-or-later
// Integrates APF transport and native board without tying to a particular SDRAM pin controller.
// External memory write/read interface uses board_clk and 32-bit aligned words.
module m77_pocket_logic(
 input wire host_clk,board_clk,reset_n,host_run,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_data,input wire allcomplete,
 output wire setup_done,running,load_error,
 input wire [5:0] p1_n,p2_n,input wire [3:0] start_n,coin_n,
 input wire service_n,pause_n,input wire [15:0] dips,
 output wire [4:0] red,green,blue,output wire h_active,v_active,hs,vs,pixel_ce,
 output wire signed [15:0] fm_l,fm_r,output wire signed [7:0] pcm,
 output wire write_valid,output wire [17:0] write_addr,output wire [31:0] write_data,
 input wire write_ready,write_idle,mem_fault,
 output wire read_req,output wire [17:0] read_addr,
 input wire read_accept,read_valid,input wire [31:0] read_data,
 output wire read_idle,range_error
);
 wire [31:0] load_index;
 assign write_addr=load_index[17:0];
 apf_word_loader loader(host_clk,board_clk,reset_n,host_run,slot_req,slot_id,slot_size,
   slot_ack,slot_ok,bridge_wr,bridge_addr,bridge_data,allcomplete,
   write_valid,write_data,load_index,write_ready,write_idle,mem_fault,
   setup_done,running,load_error);
 (* async_reg="true" *) reg [1:0] run_sync,reset_sync;
 always @(posedge board_clk or negedge reset_n)
  if(!reset_n)begin run_sync<=0;reset_sync<=0;end
  else begin run_sync<={run_sync[0],running};reset_sync<={reset_sync[0],1'b1};end
 wire board_reset=!reset_sync[1];
 m77_native_board board(board_clk,board_reset,run_sync[1],p1_n,p2_n,start_n,coin_n,service_n,pause_n,dips,
   red,green,blue,h_active,v_active,hs,vs,pixel_ce,fm_l,fm_r,pcm,
   read_req,read_addr,read_accept,read_valid,read_data,read_idle,range_error,
   board_clk,write_valid&&write_ready,load_index,write_data);
endmodule

