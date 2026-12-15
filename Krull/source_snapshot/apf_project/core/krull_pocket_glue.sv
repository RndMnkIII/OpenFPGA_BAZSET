module krull_pocket_glue(
 input wire host_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,input wire allcomplete,
 input wire [31:0] pad1,pad2,input wire in_menu,
 output wire boot_done,setup_done,error, output wire [31:0] debug_data,dip_read_data,
 output reg [23:0] video_rgb=0,output wire video_rgb_clock,video_rgb_clock_90,
 output reg video_de=0,video_skip=0,video_hs=0,video_vs=0,
 output wire audio_mclk,audio_lrck,audio_dac
);
 wire [3:0] clocks;
 wire [0:0] audio_clocks;
 wire game_locked,audio_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(4),
 .output_clock_frequency0("50 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("40 MHz"),.phase_shift1("0 ps"),.duty_cycle1(50),
 .output_clock_frequency2("80 MHz"),.phase_shift2("0 ps"),.duty_cycle2(50),
 .output_clock_frequency3("40 MHz"),.phase_shift3("6250 ps"),.duty_cycle3(50),
 .pll_type("General"),.pll_subtype("General"))
 game_pll(.refclk(host_clk),.rst(1'b0),.outclk(clocks),.locked(game_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),
 .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .pll_type("General"),.pll_subtype("General"))
 aud_pll(.refclk(host_clk),.rst(1'b0),.outclk(audio_clocks),.locked(audio_locked),.fboutclk(),.fbclk(1'b0));
 wire sysclk=clocks[0], vidclk=clocks[1], cpuclk=clocks[2];
 assign video_rgb_clock=vidclk;assign video_rgb_clock_90=clocks[3];assign audio_mclk=audio_clocks[0];
 wire locked=game_locked&&audio_locked;
 (* async_reg="true" *) reg [1:0] lock_sync=0;
 always @(posedge host_clk or negedge locked)
   if(!locked) lock_sync<=0; else lock_sync<={lock_sync[0],1'b1};
 assign boot_done=lock_sync[1];
 wire rom_wr,loading;
 wire [17:0] rom_addr;
 wire [7:0] rom_data;
 krull_rom_ingress ingress(.host_clk(host_clk),.game_clk(sysclk),.reset_n(boot_done),
 .host_reset_n(host_reset_n),.request(slot_req),.slot_id(slot_id),.slot_size(slot_size),
 .bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),.allcomplete(allcomplete),
 .slot_ack(slot_ack),.slot_ok(slot_ok),.ready(setup_done),.fault(error),
 .rom_wr(rom_wr),.rom_addr(rom_addr),.rom_data(rom_data),.loading(loading));
 wire permit=boot_done && setup_done && host_reset_n && !error;
 (* async_reg="true" *) reg [2:0] run_sync=0;
 always @(posedge sysclk)
   run_sync<={run_sync[1:0],permit};
 wire running=run_sync[2];
  // Authentic DIP bits independently confirmed against MAME XML.
 reg [7:0] dip_host=0;
 reg [31:0] dip_read=0;
 always @(posedge host_clk) if(bridge_wr) case(bridge_addr)
  32'h11000000: dip_host[0]<=bridge_data[0];
  32'h11000004: dip_host[1]<=bridge_data[1];
  32'h11000008: dip_host[3]<=bridge_data[3];
  32'h1100000c: begin dip_host[2]<=bridge_data[2];dip_host[4]<=bridge_data[4];end
  32'h11000010: dip_host[5]<=bridge_data[5];
  32'h11000014: dip_host[7:6]<=bridge_data[7:6];
  default: ;
 endcase
 always @* begin
  dip_read=0;
  case(bridge_addr)
   32'h11000000: dip_read[0]=dip_host[0];
   32'h11000004: dip_read[1]=dip_host[1];
   32'h11000008: dip_read[3]=dip_host[3];
   32'h1100000c: begin dip_read[2]=dip_host[2];dip_read[4]=dip_host[4];end
   32'h11000010: dip_read[5]=dip_host[5];
   32'h11000014: dip_read[7:6]=dip_host[7:6];
   default: ;
  endcase
 end
 wire [25:0] controls;
 krull_pocket_mailbox #(.W(26)) pad_mail(.src_clk(host_clk),.dst_clk(sysclk),.reset(!locked),
 .src_data({dip_host,pad2[15],in_menu,pad1[15:0]}),.dst_data(controls));
 wire [23:0] native_rgb;
 wire pixel_clk,hblank,vblank,hs,vs;
 wire signed [15:0] speech,dac;
 krull_pocket_board board(.clk_sys50(sysclk),.clk_video40(vidclk),.clk_cpu100(cpuclk),
 .reset(!running),.pause(controls[16]),.loading(loading),.rom_wr(rom_wr),
 .rom_addr(rom_addr),.rom_data(rom_data),.dips(controls[25:18]),.start1(controls[15]),
 .start2(controls[17]),.coin(controls[14]),.service(1'b0),.service_select(1'b0),
 .move_up(controls[0]),.move_down(controls[1]),.move_left(controls[2]),.move_right(controls[3]),
 .shoot_up(controls[6]),.shoot_down(controls[5]),.shoot_left(controls[7]),.shoot_right(controls[4]),
 .column_bug(1'b0),.cpu_square(1'b1),.clean_nvram(1'b1),.rgb(native_rgb),.pixel_clk(pixel_clk),.hblank(hblank),.vblank(vblank),
 .hs(hs),.vs(vs),.speech(speech),.dac(dac));
 // Source native pixel clock is derived from vidclk. Sample only after
 // the native pixel edge and output single-cycle positive sync strobes.
 reg px_last=0,hs_last=1,vs_last=1;
 (* async_reg="true" *) reg [1:0] video_run=0;
 always @(posedge vidclk)
   video_run<={video_run[0],permit};
 always @(posedge vidclk) begin
   px_last<=pixel_clk; video_hs<=0; video_vs<=0; video_skip<=video_de;
   if(!video_run[1]) begin video_rgb<=0;video_de<=0;video_skip<=0;hs_last<=1;vs_last<=1;end
   else if(pixel_clk&&!px_last) begin
     video_rgb<=native_rgb;video_de<=!(hblank|vblank);video_skip<=0;
     video_hs<=hs_last&&!hs;video_vs<=vs_last&&!vs;
     hs_last<=hs;vs_last<=vs;
   end
 end
 // MiSTer original AUDIO_MIX=3; retain both original channels at unity
 // total gain by arithmetic averaging. Verify against audio oracle later.
 wire signed [16:0] sum={speech[15],speech}+{dac[15],dac};
 wire [15:0] mono=running ? sum[16:1] : 16'd0;
 wire [15:0] pcm;
 krull_pocket_mailbox #(.W(16)) audio_mail(.src_clk(sysclk),.dst_clk(audio_mclk),.reset(!locked),
 .src_data(mono),.dst_data(pcm));
 krull_pocket_i2s serializer(.mclk(audio_mclk),.reset(!audio_locked),.pcm(pcm),.lrck(audio_lrck),.dac(audio_dac));
 // No debug telemetry in this Pocket candidate.
 assign debug_data=32'd0;
 assign dip_read_data=dip_read;
endmodule



