// Pocket-only transport/controls; Meathax n8080_board and CPU/audio unchanged.
module n8080_adapter(
 input wire clk,reset,run_enable,begin_load,finish_load,byte_valid,input wire [7:0] byte_data,
 input wire pause,input wire [15:0] p1,p2,output reg ready=0,output wire fault,
 output wire [23:0] video_rgb,output wire video_de,video_skip,video_hs,video_vs,
 output wire signed [15:0] audio);
 wire ingress_ready,loading,dl,dl_wr;
 wire [7:0] profile,dsw1,dsw2,dl_data,dl_index;
 wire [24:0] dl_addr;
 n8080_ingress ingress(.clk(clk),.reset(reset),.begin_load(begin_load),.finish_load(finish_load),
 .byte_valid(byte_valid),.byte_data(byte_data),.ready(ingress_ready),.fault(fault),.loading(loading),
 .game_id(profile),.dsw1(dsw1),.dsw2(dsw2),.ioctl_download(dl),.ioctl_wr(dl_wr),
 .ioctl_index(dl_index),.ioctl_dout(dl_data),.ioctl_addr(dl_addr));
 // Preserve the donor's warm-reset behavior, but a fresh slot load must
 // clear the whole writable RAM via its existing paused service port.
 localparam WAIT=2'd0,SCRUB=2'd1,HOLD=2'd2,DONE=2'd3;
 reg [1:0] state=WAIT;
 reg [13:0] scrub_addr=0;
 reg [7:0] hold_count=0;
 wire scrubbing=state==SCRUB&&!begin_load&&!fault;
 always @(posedge clk) begin
  if(reset||begin_load||fault)begin state<=WAIT;ready<=0;scrub_addr<=0;hold_count<=0;end
  else case(state)
   WAIT:if(ingress_ready&&!loading)begin state<=SCRUB;scrub_addr<=0;end
   SCRUB:if(scrub_addr==14'h3fff)begin state<=HOLD;hold_count<=0;end else scrub_addr<=scrub_addr+1'b1;
   HOLD:if(hold_count==8'hff)begin state<=DONE;ready<=1;end else hold_count<=hold_count+1'b1;
   DONE:ready<=1;
  endcase
 end
 wire enabled=run_enable&&ready&&!fault&&!begin_load&&!loading;
 wire board_reset=reset||(!enabled&&!scrubbing);
 wire control_paused;
 wire native_pause=scrubbing||(enabled&&(pause||control_paused));
 // APF keys [0:3]=up/down/left/right; stock Nintendo control engine
 // accepts MiSTer R/L/D/U plus fire, start1/2, coin, aim CW/CCW.
 // APF [14]=Select/credit and [15]=Start (verified on Pocket P007).
 wire [31:0] joy0={19'd0,1'b0,2'd0,p1[6],p1[5],p1[14],p1[8],p1[15],p1[4],p1[0],p1[1],p1[2],p1[3]};
 wire [31:0] joy1={19'd0,1'b0,2'd0,p2[6],p2[5],p2[14],p2[15],1'b0,p2[4],p2[0],p2[1],p2[2],p2[3]};
 wire [7:0] in0,in1,in2;
 n8080_controls controls(.clk(clk),.reset(board_reset),.joy0(joy0),.joy1(joy1),
 .analog_l0(16'd0),.analog_l1(16'd0),.analog_r0(16'd0),.analog_r1(16'd0),.ps2_key(11'd0),
 .rotate_aim(1'b1),.input0(in0),.input1(in1),.input2(in2),.paused(control_paused));
 wire ce,hb,vb,hs,vs;
 wire [2:0] rgb;
 wire [23:0] rgb24;
 wire sheriff=profile==0,heli=profile==10,launcher=profile==7;
 wire launch1=p1[4]||(launcher&&p1[0]);
 wire launch2=p2[4]||(launcher&&p2[0]);
 wire [7:0] family_in0=heli?{3'd0,p1[4],p1[1],p1[0],p1[2],p1[3]}:{(p1[14]||p2[14]),2'd0,(p1[8]||p2[15]),p1[15],(p1[3]&&!p1[2]),(p1[2]&&!p1[3]),launch1};
 wire [7:0] family_in1=heli?{3'd0,p2[4],p2[1],p2[0],p2[2],p2[3]}:{2'd0,p1[7],p1[6],p1[5],(p2[3]&&!p2[2]),(p2[2]&&!p2[3]),launch2};
 wire [7:0] family_in2=heli?{(p1[14]||p2[14]),3'd0,(p1[8]||p2[15]),p1[15],2'd0}:dsw1;
 wire signed [15:0] pcm;
 n8080_board game(.clk(clk),.reset(board_reset),.pause(native_pause),.flip_screen(1'b0),
 .profile(profile),.rgb24(rgb24),.input0(sheriff?in0:family_in0),.input1(sheriff?in1:family_in1),.input2(sheriff?in2:family_in2),.input3(sheriff?dsw1:(heli?dsw2:8'd0)),
 .load_wr(dl_wr&&dl_index==0),.load_addr(dl_addr[15:0]),.load_data(dl_data),
 .debug_req(scrubbing),.debug_freeze(scrubbing),.debug_wr(scrubbing),
 .debug_addr(scrub_addr),.debug_dout(8'd0),.debug_data(),
 .ce_pixel(ce),.pixel_x(),.pixel_y(),.rgb(rgb),.hblank(hb),.vblank(vb),.hsync(hs),.vsync(vs),
 .cpu_address(),.cpu_dout(),.cpu_din(),.cpu_status(),.cpu_sync(),.cpu_dbin(),.cpu_wr_n(),
 .cpu_inte(),.cpu_read(),.cpu_write(),.cpu_ack(),.irq(),.irq_vector(),
 .sound1(),.sound2(),.color_mode(),.color_data(),.flip(),.shift_data(),.shift_count(),
 .audio(pcm),.audio_ce(),.sound_dac(),.sound_pc(),.sound_p1(),.sound_p2());
 family_video raster(.clk(clk),.enable(enabled),.ce_pix(ce),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb),
 .scaler_slot(3'd0),.rgb(rgb24),
 .video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs));
 assign audio=enabled&&!native_pause?pcm:16'd0;
endmodule
