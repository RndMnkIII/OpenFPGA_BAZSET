// System E Pocket memory/board integration. GPL-3.0-or-later.
// Same SDRAM and CPU timing as SMS_MiSTer. APF clock crossings are upstream of this block.
module systeme_memory_bridge(
 input wire clk,locked,run_enable,begin_image,end_image,byte_valid,
 input wire [7:0] byte_data,output wire byte_ready,
 output wire image_complete,image_error,sink_idle,mem_ready,
 input wire [7:0] p1,p2,paddle1,paddle2,pedal,input wire pause_btn,menu_pause,
 output wire pixel_ce,hsync,vsync,hblank,vblank,vertical_game,
 output wire [11:0] color,output wire [15:0] audio_l,audio_r,
 inout wire [15:0] dram_dq,output wire [12:0] dram_a,
 output wire [1:0] dram_ba,dram_dqm,output wire dram_cke,dram_ras_n,dram_cas_n,dram_we_n
);
 reg [10:0] init_count=0;
 always @(posedge clk or negedge locked)
  if(!locked)init_count<=0;else if(!init_count[10])init_count<=init_count+1'b1;
 assign mem_ready=init_count[10];
 reg [18:0] byte_addr=0;
 always @(posedge clk)begin
  if(!locked||begin_image)byte_addr<=0;
  else if(byte_valid&&byte_ready)byte_addr<=byte_addr+1'b1;
 end
 wire [18:0] waddr,laddr;wire [7:0] wdata,ldata,rom_data;
 wire wreq,wack,lwe,load_active,rom_rd,unused_cs;
 wire [23:0] rom_addr;
 assign sink_idle=wreq==wack;
 systeme_rom_stream loader(.clk(clk),.reset(!locked),.begin_load(begin_image),
  .end_load(end_image),.valid(byte_valid),.addr(byte_addr),.data(byte_data),
  .ready(byte_ready),.error(image_error),.complete(image_complete),
  .write_addr(waddr),.write_data(wdata),.write_req(wreq),.write_ack(wack),
  .local_we(lwe),.local_addr(laddr),.local_data(ldata),.load_active(load_active));
 systeme_board game(.clk_sys(clk),.reset(!run_enable||!image_complete||image_error),
  .load_active(load_active),.load_we(lwe),.load_addr(laddr),.load_data(ldata),
  .rom_rd(rom_rd),.rom_addr(rom_addr),.rom_data(rom_data),
  .p1(p1),.p2(p2),.paddle1(paddle1),.paddle2(paddle2),.pedal(pedal),
  .pause_btn(pause_btn),.menu_pause(menu_pause),.pixel_ce(pixel_ce),
  .hsync(hsync),.vsync(vsync),.hblank(hblank),.vblank(vblank),.vertical_game(vertical_game),
  .color(color),.audio_l(audio_l),.audio_r(audio_r));
 sdram memory(.SDRAM_DQ(dram_dq),.SDRAM_A(dram_a),.SDRAM_BA(dram_ba),
  .SDRAM_DQML(dram_dqm[0]),.SDRAM_DQMH(dram_dqm[1]),.SDRAM_nCS(unused_cs),
  .SDRAM_nRAS(dram_ras_n),.SDRAM_nCAS(dram_cas_n),.SDRAM_nWE(dram_we_n),
  .SDRAM_CKE(dram_cke),.init(!locked),.clk(clk),.clkref(pixel_ce),
  .raddr({1'b0,rom_addr}),.rd(rom_rd&&run_enable&&image_complete&&!image_error),.rd_rdy(),.dout(rom_data),
  .waddr({6'b0,waddr}),.din(wdata),.we(wreq),.we_ack(wack));
endmodule
