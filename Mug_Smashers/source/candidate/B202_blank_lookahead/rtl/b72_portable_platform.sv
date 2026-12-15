// Generic non-release external-clock platform wiring.
// No physical pads, PLL, QSF, FPGA pin clock, or game-specific behavior.
module b72_sdr_profile #(
 parameter integer PROFILE=0,CL=3,MEM_HZ=125760000
)(
 input wire clk,rst,cs_n,cke,
 input wire [2:0] cmd_n,
 input wire [12:0] addr,
 input wire [1:0] dqm,ba,
 input wire dq_oe,
 output wire pin_cs_n,pin_cke,
 output wire [2:0] pin_cmd_n,
 output wire [12:0] pin_addr,
 output wire [1:0] pin_dqm,pin_ba,
 output wire pin_dq_oe,
 output reg profile_fault=0
);
 wire mapped_cs,mapped_cke,valid;
 wire xs_read_window;
 wire [2:0] mapped_cmd;
 wire [12:0] mapped_addr;
 wire [1:0] mapped_dqm;
 generate if(PROFILE==0)begin:separate
   assign mapped_cs=cs_n;
   assign mapped_cke=cke;
   assign mapped_cmd=cmd_n;
   assign mapped_addr=addr;
   assign mapped_dqm=dqm;
   assign valid=1;
   assign xs_read_window=0;
 end else if(PROFILE==1)begin:xs_single_selected_chip
   // Logical XS shared DQM only. Independent mask outputs unused.
   // XS physically ties CKE high; no reset can command CKE-low.
   b46_sdr_xs_window #(.CL(CL),.MEM_HZ(MEM_HZ)) mux(
    .clk,.rst,.cs_n,.cmd_n,.addr,.dq_oe,.dqm,.read_window(xs_read_window),.write_window(),
    .pin_cs_n(mapped_cs),.pin_cmd_n(mapped_cmd),.pin_addr(mapped_addr),.valid);
   assign mapped_cke=1;
   assign mapped_dqm=0;
 end else begin:unsupported
   assign mapped_cs=1;
   assign mapped_cke=0;
   assign mapped_cmd=7;
   assign mapped_addr=0;
   assign mapped_dqm=3;
   assign valid=0;
   assign xs_read_window=0;
 end endgenerate
 always @(posedge clk or posedge rst)
  if(rst)profile_fault<=0;else if(!valid)profile_fault<=1;
 wire hard_inhibit=rst||profile_fault;
 wire inhibit=hard_inhibit||!valid;
 assign pin_cs_n=inhibit?1'b1:mapped_cs;
 assign pin_cke=PROFILE==1?1'b1:(inhibit?1'b0:mapped_cke);
 assign pin_cmd_n=(PROFILE==1?hard_inhibit:inhibit)?3'b111:mapped_cmd;
 assign pin_addr=(PROFILE==1?hard_inhibit:inhibit)?13'd0:mapped_addr;
 assign pin_dqm=inhibit?(PROFILE==1?2'b00:2'b11):mapped_dqm;
 assign pin_ba=inhibit?2'd0:ba;
 // In the output-enable case write_window is already true. Specialize
 // the exact adapter validity predicate for that case, retaining all guards.
 assign pin_dq_oe=PROFILE==1 ?
   (!hard_inhibit && dq_oe && !xs_read_window && !(|addr[12:11]) &&
    ((cmd_n==3'b100&&!cs_n)||cmd_n==3'b111)) : (!inhibit&&dq_oe);
 initial if(PROFILE!=0&&PROFILE!=1)$fatal(1,"unqualified SDR profile");
endmodule

module b72_portable_platform #(
 parameter integer LEN0=524288,LEN2=32768,LEN3=2097152,LEN4=3145728,LEN5=262144,
 parameter integer SYS_HZ=62880000,PIXEL_HZ=6288000,MEM_HZ=125760000,
 parameter integer PROFILE=0,CL=3,
 parameter integer POWERUP=32'((64'(MEM_HZ)*200+999999)/1000000),
 parameter integer T_RCD=3,T_RAS=6,T_RP=3,T_RC=9,
 parameter integer T_WR=3,T_RTP=2,T_RFC=10,T_MRD=2,REFRESH_MAX=900,
 parameter bit SHORT_PRE=1
)(
 input wire clk,mem_clk,reset_async,pll_locked,mute,
 inout wire [45:0] HPS_BUS,
 input wire [7:0] sw1_n,sw2_n,
 output wire CLK_VIDEO,CE_PIXEL,VGA_HS,VGA_VS,VGA_DE,VGA_HB,VGA_VB,VGA_SCALER,
 output wire [7:0] VGA_R,VGA_G,VGA_B,
 output wire signed [15:0] AUDIO_L,AUDIO_R,
 output wire direct_video,forced_scandoubler,
 output wire [1:0] hps_buttons,
 output wire [127:0] status,
 output wire started,boot_fault,backend_fault,profile_fault,
 output wire sd_cke,sd_ncs,sd_nras,sd_ncas,sd_nwe,
 output wire [12:0] sd_a,
 output wire [1:0] sd_ba,sd_dqm,
 output wire [15:0] dq_out,
 output wire dq_oe,
 input wire [15:0] dq_in
);
 wire reset_sys,reset_mem;
 // Async assertion, independently synchronized release. Combine only as
 // an asynchronous reset request, never as a normal cross-domain datum.
 b64_reset_release rs(.clk,.reset_async,.pll_locked,.reset_sync(reset_sys));
 b64_reset_release rm(.clk(mem_clk),.reset_async,.pll_locked,.reset_sync(reset_mem));
 wire reset_common=reset_async||!pll_locked||reset_sys||reset_mem;
 wire ce,h,v,hb,vb,raw_de;
 wire [23:0] raw_rgb, normal_rgb; wire [23:0] menu_rgb; wire menu_hs,menu_vs; wire raw_ce_out,raw_hs_out,raw_vs_out,raw_de_out; 
 wire signed [15:0] raw_l,raw_r;
 wire raw_cke,raw_cs,raw_oe;
 wire [2:0] raw_cmd;
 wire [12:0] raw_a;
 wire [1:0] raw_ba,raw_dqm;
 mug_mister_adapter #(.LEN0(LEN0),.LEN2(LEN2),.LEN3(LEN3),.LEN4(LEN4),.LEN5(LEN5),
  .SYS_HZ(SYS_HZ),.PIXEL_HZ(PIXEL_HZ),.MEM_HZ(MEM_HZ),.CHECK_CLOCK_PLAN(1),
  .POWERUP(POWERUP),.CL(CL),.T_RCD(T_RCD),.T_RAS(T_RAS),.T_RP(T_RP),.T_RC(T_RC),
  .T_WR(T_WR),.T_RTP(T_RTP),.T_RFC(T_RFC),.T_MRD(T_MRD),
  .REFRESH_MAX(REFRESH_MAX),.SHORT_PRE(SHORT_PRE)) existing(
  .clk,.mem_clk,.rst(reset_common),.mute,.HPS_BUS,.sw1_n,.sw2_n,
  .CLK_VIDEO(),.CE_PIXEL(ce),.VGA_R(raw_rgb[23:16]),.VGA_G(raw_rgb[15:8]),
  .VGA_B(raw_rgb[7:0]),.VGA_HS(h),.VGA_VS(v),.VGA_DE(raw_de),.VGA_HB(hb),.VGA_VB(vb),
  .AUDIO_L(raw_l),.AUDIO_R(raw_r),.direct_video,.forced_scandoubler,.buttons(hps_buttons),
  .status,.started,.boot_fault,.backend_fault,.diag_pages(),.sd_cke(raw_cke),.sd_ncs(raw_cs),
  .sd_nras(raw_cmd[2]),.sd_ncas(raw_cmd[1]),.sd_nwe(raw_cmd[0]),
  .sd_a(raw_a),.sd_ba(raw_ba),.sd_dqm(raw_dqm),.dq_out,.dq_oe(raw_oe),.dq_in);
 b72_sdr_profile #(.PROFILE(PROFILE),.CL(CL),.MEM_HZ(MEM_HZ)) profile(
  .clk(mem_clk),.rst(reset_common),.cs_n(raw_cs),.cke(raw_cke),.cmd_n(raw_cmd),
  .addr(raw_a),.dqm(raw_dqm),.ba(raw_ba),.dq_oe(raw_oe),.pin_cs_n(sd_ncs),
  .pin_cke(sd_cke),.pin_cmd_n({sd_nras,sd_ncas,sd_nwe}),.pin_addr(sd_a),
  .pin_dqm(sd_dqm),.pin_ba(sd_ba),.pin_dq_oe(dq_oe),.profile_fault);
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) reg [1:0] fault_sys=0;
 always @(posedge clk or posedge reset_common)
  if(reset_common)fault_sys<=0;else fault_sys<={fault_sys[0],profile_fault};
 wire ready=started&&!boot_fault&&!fault_sys[1];
 reg [4:0] ce_pipe=0,hs_pipe=0,vs_pipe=0,de_pipe=0,hb_pipe=0,vb_pipe=0;
 always @(posedge clk) begin
  if(reset_common)begin ce_pipe<=0;hs_pipe<=0;vs_pipe<=0;de_pipe<=0;hb_pipe<=0;vb_pipe<=0;end
  else begin ce_pipe<={ce_pipe[3:0],raw_ce_out};hs_pipe<={hs_pipe[3:0],menu_hs};vs_pipe<={vs_pipe[3:0],menu_vs};de_pipe<={de_pipe[3:0],raw_de_out};hb_pipe<={hb_pipe[3:0],hb};vb_pipe<={vb_pipe[3:0],vb};end
 end
 assign {CE_PIXEL,VGA_HS,VGA_VS,VGA_DE,VGA_HB,VGA_VB}={ce_pipe[4],hs_pipe[4],vs_pipe[4],de_pipe[4],hb_pipe[4],vb_pipe[4]};
 b64_video_boundary video(.clk,.reset_sync(reset_common),.ready_sync(ready),.ce_native(ce),
  .hs_native(h),.vs_native(v),.hb_native(hb),.vb_native(vb),.rgb_native(raw_rgb),
  .forced_scandoubler,.clk_video(CLK_VIDEO),.ce_pixel(raw_ce_out),.hs(raw_hs_out),.vs(raw_vs_out),
  .de(raw_de_out),.rgb(normal_rgb),.vga_scaler(VGA_SCALER),.underflow(),.overflow());
 // Release presentation: no diagnostic page, snapshot or text renderer.
 // Keep RGB at exactly the same five-clock latency as CE/HS/VS/DE.
 reg [8:0] raster_x=0,raster_y=0;
 always @(posedge clk) begin
  if(reset_common)begin raster_x<=0;raster_y<=0;end
  else if(raw_ce_out)begin
   if(raster_x==399)begin raster_x<=0;raster_y<=raster_y==261?0:raster_y+1'b1;end
   else raster_x<=raster_x+1'b1;
  end
 end
 bazset_crt_menu crt(.clk,.rst(reset_common),.ce(raw_ce_out),.x(raster_x),.y(raster_y),.status,.diagnostic(1'b0),.hs_in(raw_hs_out),.vs_in(raw_vs_out),.rgb_in(normal_rgb),.hs_out(menu_hs),.vs_out(menu_vs),.rgb_out(menu_rgb));
 reg [23:0] rgb_pipe[0:4];
 integer i;
 always @(posedge clk)begin
  if(reset_common)begin for(i=0;i<5;i=i+1)rgb_pipe[i]<=0;end
  else begin rgb_pipe[0]<=menu_rgb;for(i=1;i<5;i=i+1)rgb_pipe[i]<=rgb_pipe[i-1];end
 end
 assign {VGA_R,VGA_G,VGA_B}=rgb_pipe[4];
 assign AUDIO_L=ready&&!reset_common?raw_l:16'sd0;
 assign AUDIO_R=ready&&!reset_common?raw_r:16'sd0;
 // Guard ingress lengths and startup arithmetic. Not a true PLL/SDR rating.
 initial begin
  if(LEN0<=0||LEN2<=0||LEN3<=0||LEN4<=0||LEN5<=0)$fatal(1,"missing verified region lengths");
  if(POWERUP<=0||64'(POWERUP)<(64'(MEM_HZ)*200+999999)/1000000)$fatal(1,"startup below 200us");
 end
 // Legacy DE is audited for every valid token in independent test harness;
 // use only the explicitly aligned sidebands to present DE.
endmodule


// Native raster phase controls: frame-latched; never change frame or line rate.
// Sync stays within blanking. Default passes original signals unmodified.
module bazset_crt_menu(input wire clk,rst,ce,input wire [8:0] x,y,
 input wire [127:0] status,input wire diagnostic,hs_in,vs_in,input wire [23:0] rgb_in,
 output wire hs_out,vs_out,output wire [23:0] rgb_out);
 reg [8:0] hstart=336,hend=368,vstart=250,vend=254;
 reg [3:0] htrim=0;reg [2:0] vtrim=0;
 reg hadj=0,vadj=0;
 always @(posedge clk) begin
  if(rst)begin hstart<=336;hend<=368;vstart<=250;vend<=254;htrim<=0;vtrim<=0;hadj<=0;vadj<=0;end
  else if(ce&&x==0&&y==0)begin
   hadj<=status[6]&&status[9:7]>=1&&status[9:7]<=6;
   vadj<=status[6]&&status[12:10]>=1&&status[12:10]<=5;
   case(status[9:7])
    1:begin hstart<=340;hend<=372;end
    2:begin hstart<=344;hend<=376;end
    3:begin hstart<=352;hend<=384;end
    4:begin hstart<=332;hend<=364;end
    5:begin hstart<=328;hend<=360;end
    6:begin hstart<=320;hend<=352;end
    default:begin hstart<=336;hend<=368;end
   endcase
   case(status[12:10])
    1:begin vstart<=251;vend<=255;end
    2:begin vstart<=254;vend<=258;end
    3:begin vstart<=258;vend<=262;end
    4:begin vstart<=249;vend<=253;end
    5:begin vstart<=248;vend<=252;end
    default:begin vstart<=250;vend<=254;end
   endcase
   htrim<=!status[6]?0:{status[15:13],1'b0};
   vtrim<=!status[6]?0:{status[17:16],1'b0};
  end
 end
 assign hs_out=hadj?!(x>=hstart&&x<hend):hs_in;
 assign vs_out=vadj?!(y>=vstart&&y<vend):vs_in;
 wire border=(x<{5'd0,htrim}||x>=9'd320-{5'd0,htrim}||
              y<9'd8+{6'd0,vtrim}||y>=9'd248-{6'd0,vtrim});
 assign rgb_out=(!diagnostic&&(htrim!=0||vtrim!=0)&&border)?24'd0:rgb_in;
endmodule
