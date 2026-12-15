// SPDX-License-Identifier: BSD-3-Clause
// P002 APF-facing logic, excluding the physical SDRAM/PLL and I2S shell.
// Read and write memory ports must share the same byte-addressed storage.
// ROM writes only happen during load; read transport is released after commit.
module licensed_upl_robokid_pocket_frontend(
 input wire host_clk,board_clk,load_clk,reset_n,host_reset_n,
 input wire slot_req,
 input wire [15:0] slot_id,
 input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,
 input wire allcomplete,bridge_wr,
 input wire [31:0] bridge_addr,bridge_data,
 input wire [15:0] pad1,pad2,
 input wire [7:0] dip1,dip2,
 output wire setup_done,load_error,game_reset,vertical_mode,
 output wire write_req,
 input wire write_ready,
 output wire [21:0] write_addr,
 output wire [31:0] write_data,
 output wire mem_req,
 input wire mem_ready,
 output wire [21:0] mem_addr,
 input wire mem_valid,
 input wire [31:0] mem_data,
 output wire pixel_ce,hblank,vblank,hsync,vsync,visible,
 output wire [7:0] red,green,blue,
 output wire signed [15:0] audio,
 output wire audio_ce,
 output wire [15:0] late_lines,late_frames
);
 wire ingress_reset;
 (* async_reg="true" *) reg [1:0] board_reset_sync=0;
 always @(posedge board_clk or negedge reset_n)
  if(!reset_n)board_reset_sync<=0;else board_reset_sync<={board_reset_sync[0],1'b1};
 wire board_reset_n=board_reset_sync[1];
 wire [2:0] game_mode;
 (* async_reg="true" *) reg [2:0] mode1=2,mode2=2;
 always @(posedge board_clk or negedge board_reset_n)if(!board_reset_n)begin mode1<=2;mode2<=2;end else begin mode1<=game_mode;mode2<=mode1;end
 licensed_upl_pocket_rom_ingress ingress(.board_clk(load_clk),.game_reset(ingress_reset),.*);
 (* async_reg="true" *) reg [1:0] reset_sync;
 always @(posedge board_clk or negedge board_reset_n)
  if(!board_reset_n)reset_sync<=2'b11;else reset_sync<={reset_sync[0],ingress_reset};
 assign game_reset=reset_sync[1];
 assign vertical_mode=mode2==3;
 (* async_reg="true" *) reg [47:0] controls1,controls2;
 always @(posedge board_clk or negedge board_reset_n)begin
  if(!board_reset_n)begin controls1<=48'hcfff00000000;controls2<=48'hcfff00000000;end
  else begin controls1<={dip1,dip2,pad2,pad1};controls2<=controls1;end
 end
 wire [15:0] p1=controls2[15:0],p2=controls2[31:16];
 // APF D-pad U,D,L,R -> PCB R,L,D,U; A/B = two game buttons.
 // Select is coin, Start starts the selected player.
 wire [7:0] keycoin={~p2[14],~p1[14],1'b1,1'b1,2'b11,~(p2[15]||p1[9]),~p1[15]};
 wire [7:0] gamepad1={2'b11,~p1[5],~p1[4],~p1[0],~p1[1],~p1[2],~p1[3]};
 wire [7:0] gamepad2={2'b11,~p2[5],~p2[4],~p2[0],~p2[1],~p2[2],~p2[3]};
 wire board_mem_req;
 assign mem_req=board_mem_req&&!game_reset;
 licensed_upl_robokid_transport_top board(.board_profile(mode2[1:0]),.clk(board_clk),.reset(game_reset),.keycoin(keycoin),.pad1(gamepad1),.pad2(gamepad2),
 .dip1(mode2==0?8'h6f:mode2==3?8'hff:mode2==5?8'hef:controls2[47:40]),.dip2(mode2==0?8'hfd:controls2[39:32]),.mem_req(board_mem_req),.mem_ready(mem_ready&&!game_reset),
 .mem_addr(mem_addr),.mem_valid(mem_valid&&!game_reset),.mem_data(mem_data),
 .pixel_ce(pixel_ce),.hblank(hblank),.vblank(vblank),.hsync(hsync),.vsync(vsync),.visible(visible),.red(red),.green(green),.blue(blue),
 .audio(audio),.audio_ce(audio_ce),.late_lines(late_lines),.late_frames(late_frames));
endmodule






