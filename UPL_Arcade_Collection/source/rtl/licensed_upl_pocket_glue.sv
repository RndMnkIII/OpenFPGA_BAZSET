// SPDX-License-Identifier: BSD-3-Clause
// APF physical integration of the independent P002 board. PLL phase values
// are provisional until hardware timing closure/SDRAM verification.
module licensed_upl_pocket_glue(
 input wire host_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,input wire allcomplete,
 input wire [31:0] pad1,pad2,input wire in_menu,
 output wire boot_done,setup_done,error,
 output wire [23:0] video_rgb,output wire video_rgb_clock,video_rgb_clock_90,
 output wire video_de,video_skip,video_hs,video_vs,
 output wire audio_mclk,audio_lrck,audio_dac,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,inout wire [15:0] dram_dq,
 output wire [1:0] dram_dqm,output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n
);
 wire [3:0] clocks;
 wire locked,aud_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(4),
 .output_clock_frequency0("24.0 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("24.0 MHz"),.phase_shift1("10417 ps"),.duty_cycle1(50),
 .output_clock_frequency2("96.0 MHz"),.phase_shift2("0 ps"),.duty_cycle2(50),
 .output_clock_frequency3("96.0 MHz"),.phase_shift3("5208 ps"),.duty_cycle3(50),
 .pll_type("General"),.pll_subtype("General"))
 game_pll(.refclk(host_clk),.rst(1'b0),.outclk(clocks),.locked(locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),.output_clock_frequency0("12.288 MHz"),
 .phase_shift0("0 ps"),.duty_cycle0(50),.pll_type("General"),.pll_subtype("General"))
 audio_pll(.refclk(host_clk),.rst(1'b0),.outclk(audio_mclk),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 wire board_clk=clocks[0],load_clk=clocks[2];
 assign video_rgb_clock=board_clk;assign video_rgb_clock_90=clocks[1];assign dram_clk=clocks[3];
 (* async_reg="true" *) reg [1:0] mem_reset=0,board_reset=0,host_reset=0;
 always @(posedge load_clk or negedge locked)if(!locked)mem_reset<=0;else mem_reset<={mem_reset[0],1'b1};
 always @(posedge board_clk or negedge locked)if(!locked)board_reset<=0;else board_reset<={board_reset[0],1'b1};
 always @(posedge host_clk or negedge locked)if(!locked)host_reset<=0;else host_reset<={host_reset[0],1'b1};
 wire initialized;
 (* async_reg="true" *) reg [1:0] ready_h=0,audio_h=0;
 always @(posedge host_clk or negedge locked)if(!locked)begin ready_h<=0;audio_h<=0;end
 else begin ready_h<={ready_h[0],initialized};audio_h<={audio_h[0],aud_locked};end
 assign boot_done=host_reset[1]&&ready_h[1]&&audio_h[1];
 wire mem_req,mem_ready,mem_valid,write_req,write_ready,game_reset,vertical_mode;
 wire [21:0] mem_addr,write_addr;
 wire [31:0] mem_data,write_data;
 wire pixel_ce,hblank,vblank,hsync,vsync,visible,audio_ce;
 wire [7:0] red,green,blue;
 wire signed [15:0] audio;
 wire [15:0] late_lines,late_frames;
 licensed_upl_robokid_pocket_frontend frontend(.host_clk(host_clk),.board_clk(board_clk),.load_clk(load_clk),
 .reset_n(boot_done),.host_reset_n(host_reset_n),.slot_req(slot_req),.slot_id(slot_id),.slot_size(slot_size),
 .slot_ack(slot_ack),.slot_ok(slot_ok),.allcomplete(allcomplete),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
 .pad1(pad1[15:0]),.pad2(pad2[15:0]),.dip1(8'hcf),.dip2(8'hff),.setup_done(setup_done),.load_error(error),.game_reset(game_reset),.vertical_mode(vertical_mode),
 .write_req(write_req),.write_ready(write_ready),.write_addr(write_addr),.write_data(write_data),
 .mem_req(mem_req),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_valid(mem_valid),.mem_data(mem_data),
 .pixel_ce(pixel_ce),.hblank(hblank),.vblank(vblank),.hsync(hsync),.vsync(vsync),.visible(visible),
 .red(red),.green(green),.blue(blue),.audio(audio),.audio_ce(audio_ce),.late_lines(late_lines),.late_frames(late_frames));
 licensed_upl_pocket_memory_fabric fabric(.board_clk(board_clk),.load_clk(load_clk),.reset_n(mem_reset[1]),
 .read_req(mem_req),.read_ready(mem_ready),.read_addr(mem_addr),.read_valid(mem_valid),.read_data(mem_data),
 .write_req(write_req),.write_ready(write_ready),.write_addr(write_addr),.write_data(write_data),.initialized(initialized),
 .dram_a(dram_a),.dram_ba(dram_ba),.dram_dq(dram_dq),.dram_dqm(dram_dqm),.dram_cke(dram_cke),
 .dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n));
 licensed_upl_apf_video output_video(.board_clk(board_clk),.reset(game_reset||!board_reset[1]),
 .pixel_ce(pixel_ce),.visible(visible),.hsync(hsync),.vsync(vsync),.vertical_mode(vertical_mode),.red(red),.green(green),.blue(blue),
 .video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs));
 wire [15:0] pcm;
 m62_pocket_mailbox #(.W(16)) audio_mail(.src_clk(board_clk),.dst_clk(audio_mclk),.reset(!boot_done),
 .src_data(game_reset?16'b0:audio),.dst_data(pcm));
 m62_pocket_i2s serializer(.mclk(audio_mclk),.reset(!aud_locked),.pcm(pcm),.lrck(audio_lrck),.dac(audio_dac));
endmodule


 // APF video transport: end-of-line parameter 1 selects the 270-degree scaler slot.
 // Source: Analogue openFPGA Bus Communication, VIDEO/end-of-line feature bits.
 module licensed_upl_apf_video(
 input wire board_clk,reset,pixel_ce,visible,hsync,vsync,vertical_mode,
 input wire [7:0] red,green,blue,
 output reg [23:0] video_rgb,
 output reg video_de,video_skip,video_hs,video_vs
 );
 reg hs_d=0,vs_d=0;
 reg [1:0] hs_after_vs=0;
 always @(posedge board_clk)begin
  video_hs<=0;video_vs<=0;
  if(reset)begin video_rgb<=0;video_de<=0;video_skip<=0;hs_d<=0;vs_d<=0;hs_after_vs<=0;end
  else begin
   if(hs_after_vs!=0)begin hs_after_vs<=hs_after_vs-1'b1;if(hs_after_vs==1)video_hs<=1;end
   if(pixel_ce)begin
    hs_d<=hsync;vs_d<=vsync;video_vs<=vsync&&!vs_d;
    if(hsync&&!hs_d)begin if(vsync&&!vs_d)hs_after_vs<=3;else video_hs<=1;end
    video_de<=visible;video_skip<=0;video_rgb<=visible?{red,green,blue}:((video_de&&vertical_mode)?24'h002000:24'b0);
   end else begin video_skip<=video_de;if(!video_de)video_rgb<=0;end
  end
 end

endmodule


