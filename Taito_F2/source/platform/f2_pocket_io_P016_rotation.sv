// P003: physical clock request and board-facing video/audio/pad glue.
// Requested frequencies are not a substitute for fitter clock/timing reports.
module f2_pocket_clocks(
 input wire refclk,
 output wire clk,memclk,vid90,mclk,reset
);
 wire [2:0] c;wire [0:0] a;wire locked,aud_locked;
 reg [3:0] por=0;
 always @(posedge refclk)if(!(&por))por<=por+1'b1;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(3),
 .output_clock_frequency0("53.372 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("106.744 MHz"),.phase_shift1("0 ps"),.duty_cycle1(50),
 .output_clock_frequency2("53.372 MHz"),.phase_shift2("4684 ps"),.duty_cycle2(50),
 .pll_type("General"),.pll_subtype("General"))
 pll(.refclk(refclk),.rst(!(&por)),.outclk(c),.locked(locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),.output_clock_frequency0("12.288 MHz"),
 .phase_shift0("0 ps"),.duty_cycle0(50),.pll_type("General"),.pll_subtype("General"))
 apll(.refclk(refclk),.rst(!(&por)),.outclk(a),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 assign {vid90,memclk,clk}=c;assign mclk=a[0];
 wire locks=locked&&aud_locked;
 (* async_reg="true" *) reg [7:0] stable=0;
 always @(posedge refclk or negedge locks)
  if(!locks)stable<=0;else stable<={stable[6:0],1'b1};
 assign reset=!stable[7];
endmodule

module f2_pocket_video(
 input wire clk,reset,active,
 input wire [1:0] vertical_pad,
 input wire ce,hs,vs,hb,vb,
 input wire [23:0] rgb,
 output reg [23:0] video_rgb,output reg video_de,video_skip,video_hs,video_vs
);
 reg ce_d,hs_d,vs_d;reg [1:0] pad_remaining;
 always @(posedge clk)begin
  if(reset||!active)begin
   ce_d<=0;hs_d<=0;vs_d<=0;pad_remaining<=0;video_rgb<=0;video_de<=0;video_skip<=1;video_hs<=0;video_vs<=0;
  end else begin
   ce_d<=ce;video_hs<=0;video_vs<=0;video_skip<=!ce_d;
   if(ce_d)begin
    hs_d<=hs;vs_d<=vs;video_hs<=hs&&!hs_d;video_vs<=vs&&!vs_d;
    if(!hb&&!vb)begin video_de<=1;video_rgb<=rgb;pad_remaining<=vertical_pad;end
    else if(hb&&!vb&&(|pad_remaining))begin video_de<=1;video_rgb<=0;pad_remaining<=pad_remaining-1'b1;end
    else begin video_de<=0;video_rgb<=0;pad_remaining<=0;end
   end
  end
 end
endmodule

// Press-release coin behavior follows source coin_pulse; deterministic reset.
module f2_pocket_pad(
 input wire clk,reset,vblank,input wire [15:0] keys,
 output wire [9:0] joy,output wire start,coin
);
 assign joy={1'b0,keys[8],keys[7],keys[6],keys[5],keys[4],keys[0],keys[1],keys[2],keys[3]};
 assign start=keys[15];
 reg [3:0] hold_frames;reg prev_vb,prev_coin;
 assign coin=|hold_frames;
 always @(posedge clk)begin
  if(reset)begin hold_frames<=0;prev_vb<=0;prev_coin<=0;end
  else begin
   prev_vb<=vblank;prev_coin<=keys[14];
   if(vblank&&!prev_vb)hold_frames<={hold_frames[2:0],1'b0};
   if(!(|hold_frames)&&prev_coin&&!keys[14])hold_frames<=4'b0001;
  end
 end
endmodule

// P009: asynchronous assertion, synchronous release in the consuming domain.
module f2_local_reset(input wire clk,input wire raw_reset,output wire reset);
 (* async_reg="true", preserve *) reg [2:0] sync_reset=3'b111;
 always @(posedge clk or posedge raw_reset)
  if(raw_reset)sync_reset<=3'b111;else sync_reset<={sync_reset[1:0],1'b0};
 assign reset=sync_reset[2];
endmodule

module f2_pause_control(
 input wire clk,reset,active,menu,pause_key,
 output wire paused
);
 reg prev,manual_pause;
 always @(posedge clk) begin
  if(reset) begin prev<=0;manual_pause<=0;end
  else begin
   prev<=pause_key;
   if(!active) manual_pause<=0;
   else if(!menu && pause_key && !prev) manual_pause<=~manual_pause;
  end
 end
 assign paused=active&&(menu||manual_pause);
endmodule

// Fade only at transition; steady-state output is sample-exact. 1024 clocks/step.
module f2_pocket_audio_gate(
 input wire clk,reset,active,paused,
 input wire signed [15:0] audio,
 output wire [15:0] gated
);
 reg [9:0] tick;
 reg [6:0] gain;
 reg signed [23:0] scaled;
 always @(posedge clk)begin
  if(reset||!active)begin tick<=0;gain<=0;scaled<=0;end
  else begin
   scaled <= $signed(audio)*$signed({1'b0,gain});
   tick<=tick+1'b1;
   if(&tick)begin
    if(paused && gain!=0)gain<=gain-1'b1;
    else if(!paused && gain!=64)gain<=gain+1'b1;
   end
  end
 end
 assign gated=active&&!reset?scaled[21:6]:16'd0;
endmodule


module f2_rotary_input(
 input wire [9:0] joy,input wire [7:0] stick,input wire has_analog,
 output wire [7:0] rotary
);
 assign rotary=joy[0]&&!joy[1]?8'h40:joy[1]&&!joy[0]?8'hc0:has_analog?(stick^8'h80):8'h00;
endmodule
