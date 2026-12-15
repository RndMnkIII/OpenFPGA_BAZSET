// SPDX-License-Identifier: GPL-3.0-or-later
// Native board settings and Pocket cabinet controls. Inputs already CDC-safe.
module m77_controls(
 input wire clk,reset,run,in_menu,input wire [15:0] pad1,pad2,
 output wire [5:0] p1_n,p2_n,output wire [3:0] start_n,coin_n,
 output wire service_n,pause_n
);
 reg paused,last_r;
 always @(posedge clk)begin
  if(reset||!run)begin paused<=0;last_r<=0;end
  else begin last_r<=pad1[9];if(!in_menu&&pad1[9]&&!last_r)paused<=~paused;end
 end
 wire active=run&&!in_menu&&!paused;
 assign p1_n=active?~{pad1[5],pad1[4],pad1[0],pad1[1],pad1[2],pad1[3]}:6'h3f;
 assign p2_n=active?~{pad2[5],pad2[4],pad2[0],pad2[1],pad2[2],pad2[3]}:6'h3f;
 assign start_n=active?{2'b11,~(pad2[15]||pad1[6]),~pad1[15]}:4'hf;
 assign coin_n=active?{2'b11,~pad2[14],~pad1[14]}:4'hf;
 assign service_n=!(active&&pad1[8]);
 assign pause_n=run&&!in_menu&&!paused;
endmodule

// APF video adapter: sample each original pixel once, repeat via skip,
// and generate brief positive sync pulses. No synthetic pixels inserted.
module m77_video_out(
 input wire clk,reset,run,pixel_ce,h_active,v_active,hs,vs,
 input wire [4:0] r,g,b,
 output reg [23:0] rgb,output reg de,skip,hs_out,vs_out
);
 reg ce_d,hs_d,vs_d;
 reg [1:0] delay_hs;
 always @(posedge clk)begin
  if(reset||!run)begin rgb<=0;de<=0;skip<=0;hs_out<=0;vs_out<=0;ce_d<=0;hs_d<=0;vs_d<=0;delay_hs<=0;end
  else begin
   ce_d<=pixel_ce;hs_out<=0;vs_out<=0;
   if(delay_hs!=0)begin delay_hs<=delay_hs-1'b1;if(delay_hs==1)hs_out<=1;end
   if(ce_d)begin
    hs_d<=hs;vs_d<=vs;vs_out<=vs&&!vs_d;
    if(hs&&!hs_d)begin
     if(vs&&!vs_d)delay_hs<=3;
     else hs_out<=1;
    end
    skip<=0;
    if(h_active&&v_active)begin de<=1;rgb<={r,r[4:2],g,g[4:2],b,b[4:2]};end
    else begin rgb<=0;de<=0;end // scaler slot 0 selected in blank
   end else begin skip<=de;if(!de)rgb<=0;end
  end
 end
endmodule

// Preserve the existing MiSTer hardware mixer coefficients and mono output.
module m77_audio_mix(input wire clk,reset,run,input wire signed [15:0] fm_l,fm_r,
 input wire signed [7:0] pcm,output wire signed [15:0] mixed);
 jtframe_rcmix #(.W0(8),.W1(16),.STEREO0(0),.STEREO1(1),.STEREO2(0),.STEREO3(0),.STEREO4(0),.STEREO5(0),
  .STEREO(0),.FRACW(9),.FRACN(1),.FRACM(250)) mixer(
  .rst(reset),.clk(clk),.mute(!run),.sample(),.ch_en(6'h3f),
  .gpole(15'h3f66),.ch0(pcm),.ch1({fm_l,fm_r}),.ch2(16'd0),.ch3(16'd0),.ch4(16'd0),.ch5(16'd0),
  .p0({15'h79b5,15'h728b}),.p1({15'h67c4,15'h4b9b}),.p2(30'd0),.p3(30'd0),.p4(30'd0),.p5(30'd0),
  .g0(8'h33),.g1(8'h1c),.g2(8'd0),.g3(8'd0),.g4(8'd0),.g5(8'd0),.gain(8'hff),
  .mixed(mixed),.peak(),.vu());
endmodule

// APF output only: retain native LVBL/IRQ timing, discard visible y=256.
module m77_active_window(input wire native_visible,input wire [8:0] y,output wire visible);
 assign visible=native_visible && y<9'd256;
endmodule

