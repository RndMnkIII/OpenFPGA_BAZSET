// GPL-3.0. Seta board + native APF ingress. Source-only qualification candidate.
module seta_pocket_game(
 input wire host_clk,clk,sdreadclk,reset,input wire host_run,menu,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 input wire word_valid,input wire [31:0] word_addr,word_data,input wire allcomplete,
 output wire slot_ack,slot_ok,host_fault,setup_done,boot_done,active,
 input wire [15:0] k1,k2,k3,k4,input wire [15:0] j1,j2,
 input wire [80:0] gun_snapshot,
 output wire [7:0] red,green,blue,output wire ce,hs,vs,de,
 output wire signed [15:0] left_audio,right_audio,
 output wire [1:0] game_rot,output wire [4:0] game,
 output wire [12:0] SDRAM_A,inout wire [15:0] SDRAM_DQ,
 output wire SDRAM_DQML,SDRAM_DQMH,output wire [1:0] SDRAM_BA,
 output wire SDRAM_nCS,SDRAM_nWE,SDRAM_nRAS,SDRAM_nCAS,SDRAM_CKE,SDRAM_CLK,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] local_reset_pipe=2'b11;
 always @(posedge clk or posedge reset) if(reset) local_reset_pipe<=2'b11; else local_reset_pipe<={local_reset_pipe[0],1'b0};
 wire local_reset=local_reset_pipe[1];
 wire [7:0] dip0,dip1,dip2,dout;
 wire loaded,flip,download,wr,wait_io,sram_ready,sdram_ready;
 wire [26:0] addr;
 seta_apf_ingress ingress(.host_clk(host_clk),.clk(clk),.reset(reset),
 // Slot 1 includes ROM, not SRAM/NV. Its accepting SDRAM path must
 // be truly initialized before admission. Gameplay waits for BOTH memories.
 .begin_ready(!local_reset&&sdram_ready),.finish_ready(!local_reset&&sram_ready&&sdram_ready),
 .slot_req(slot_req),.slot_id(slot_id),.slot_size(slot_size),
 .word_valid(word_valid),.word_addr(word_addr),.word_data(word_data),.allcomplete(allcomplete),
 .slot_ack(slot_ack),.slot_ok(slot_ok),.host_fault(host_fault),.setup_done(setup_done),.boot_done(boot_done),
 .loaded(loaded),.game(game),.dip0(dip0),.dip1(dip1),.dip2(dip2),.flip_sw(flip),
 .ioctl_download(download),.ioctl_wr(wr),.ioctl_addr(addr),.ioctl_dout(dout),.ioctl_wait(wait_io));
 // host_run and menu arrive coherently through the core_top mailbox.
 assign active=loaded&&host_run&&!local_reset&&sram_ready&&sdram_ready;
 wire game_reset=!active;
 wire [2:0] layout;
 wire gun_game;
 function automatic [7:0] port_bits(input [15:0] k,input [2:0] l);
  case(l)
   1:port_bits={k[15],2'b0,k[4],k[1],k[0],k[3],k[2]};
   2:port_bits={k[15],k[6],k[5],k[4],k[1],k[0],k[3],k[2]};
   3:port_bits={k[15],3'b0,k[5],k[4],k[7],k[6]};
   4:port_bits={k[15],2'b0,k[8],k[5],k[4],k[7],k[6]};
   5:port_bits={k[15],1'b0,k[5],k[4],k[9],k[8],k[7],k[6]};
   default:port_bits={k[15],1'b0,k[5],k[4],k[1],k[0],k[3],k[2]};
  endcase
 endfunction
 reg pause=0,prev_pause=0;
 wire pause_key=(game==12||layout==5)?k1[10]:k1[9];
 always @(posedge clk)begin
  if(game_reset)begin pause<=0;prev_pause<=0;end
  else begin prev_pause<=pause_key;if(pause_key&&!prev_pause&&!menu)pause<=~pause;end
 end
 // Isolate mailbox menu bit from the CPU phase-enable fanout. CPU pause
 // request is delayed one SYS clock; CPU phase cadence is otherwise unchanged.
 (* preserve *) reg cpu_pause_q=0;
 always @(posedge clk) cpu_pause_q <= pause||menu;
 wire hb,vb;
 wire gun_present1,gun_present2;
 wire [15:0] gun_k1,gun_k2;
 wire [31:0] gun_ch;
 wire [35:0] gun_aim;
 wire [7:0] raw_red,raw_green,raw_blue;
 seta_zombie_controls gun_controls(.clk(clk),.reset(game_reset),.enable(gun_game),.hold(menu||pause),
  .type1(gun_snapshot[67:64]),.type2(gun_snapshot[71:68]),
  .speed1(gun_snapshot[75:72]),.speed2(gun_snapshot[79:76]),
  .k1(gun_snapshot[15:0]),.k2(gun_snapshot[31:16]),
  .j1(gun_snapshot[47:32]),.j2(gun_snapshot[63:48]),
  .gun_ch(gun_ch),.gun_k1(gun_k1),.gun_k2(gun_k2),.present1(gun_present1),.present2(gun_present2));
 seta_zombie_reticle gun_reticle(.clk(clk),.reset(game_reset),.ce(ce),.hb(hb),.vb(vb),.de(de),
  .enable(gun_game),.show(gun_snapshot[80]),.present1(gun_present1),.present2(gun_present2),
  .gun_aim(gun_aim),.rgb_in({raw_red,raw_green,raw_blue}),.rgb_out({red,green,blue}));
 wire [15:0] coins={8'hff,dip2[7:4],1'b1,~k1[11],~k2[14],~k1[14]};
 seta_core board(.clk(clk),.sdreadclk(sdreadclk),.reset(game_reset),.mem_reset(game_reset&&!download),.init(local_reset),.game(game),
 .SDRAM_A(SDRAM_A),.SDRAM_DQ(SDRAM_DQ),.SDRAM_DQML(SDRAM_DQML),.SDRAM_DQMH(SDRAM_DQMH),
 .SDRAM_BA(SDRAM_BA),.SDRAM_nCS(SDRAM_nCS),.SDRAM_nWE(SDRAM_nWE),.SDRAM_nRAS(SDRAM_nRAS),
 .SDRAM_nCAS(SDRAM_nCAS),.SDRAM_CKE(SDRAM_CKE),.SDRAM_CLK(SDRAM_CLK),
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
 .sram_initialized(sram_ready),.sdram_initialized(sdram_ready),
 .ioctl_download(download),.ioctl_index(16'd0),.ioctl_wr(wr),.ioctl_addr(addr),.ioctl_dout(dout),.ioctl_wait(wait_io),
 .ldr_start(1'b0),.ldr_ddr_busy(1'b0),.ldr_ddr_valid(1'b0),.ldr_ddr_rdata(64'd0),
 .p1_in(~{8'd0,port_bits(gun_game?gun_k1:k1,layout)}),.p2_in(~{8'd0,port_bits(gun_game?gun_k2:k2,layout)}),
 .p3_in(~{8'd0,port_bits(k3,layout)}),.p4_in(~{8'd0,port_bits(k4,layout)}),
 .coins_in(coins),.extra_in(~{10'd0,k2[9:7],k1[9:7]}),.dsw_in({dip0,dip1}),.flip_sw(flip),
 .gun_ch(gun_game?gun_ch:{j2[15:8],j2[7:0],j1[15:8],j1[7:0]}),.gun_aim(gun_aim),.pause_cpu(cpu_pause_q),
 .dbg_rd_en(1'b0),.dbg_rd_idx(13'd0),.en_spr(1'b1),.en_pcm(1'b1),.en_l0(1'b1),.en_l1(1'b1),.tile_cache_en(1'b1),
 .video_r(raw_red),.video_g(raw_green),.video_b(raw_blue),.video_ce(ce),.video_hs(hs),.video_vs(vs),.video_hb(hb),.video_vb(vb),.video_de(de),
 .audio_l(left_audio),.audio_r(right_audio),.game_rot(game_rot),.input_layout(layout),.gun_game(gun_game));
endmodule

// GPL-3.0. P059 Zombie Raid source-only Pocket controller candidate.
// Exact APF host address/readback contract; does not participate in boot/slot state.
module seta_zombie_menu(
 input wire clk, reset, bridge_wr,
 input wire [31:0] bridge_addr,bridge_wr_data,
 output wire selected, output reg [31:0] rd_data,
 output reg show, output reg [3:0] speed1,speed2
);
 initial begin show=1;speed1=5;speed2=5;end
 localparam [31:0] CROSSHAIR=32'h20000000,SPEED1=32'h20000004,SPEED2=32'h20000008;
 assign selected=(bridge_addr==CROSSHAIR||bridge_addr==SPEED1||bridge_addr==SPEED2);
 function automatic [3:0] legal_speed(input [3:0] s);
  legal_speed=(s>=1&&s<=10)?s:4'd5;
 endfunction
 always @(posedge clk) begin
  if(reset)begin show<=1;speed1<=5;speed2<=5;end
  else if(bridge_wr)case(bridge_addr)
   CROSSHAIR: show<=bridge_wr_data[0];
   SPEED1: speed1<=legal_speed(bridge_wr_data[3:0]);
   SPEED2: speed2<=legal_speed(bridge_wr_data[3:0]);
   default: ;
  endcase
 end
 always @* case(bridge_addr)
  CROSSHAIR: rd_data={31'd0,show};
  SPEED1: rd_data={28'd0,speed1};
  SPEED2: rd_data={28'd0,speed2};
  default: rd_data=0;
 endcase
endmodule

module seta_zombie_controls #(parameter integer TICK_CYCLES=1600000)(
 input wire clk,reset,enable,hold,
 input wire [3:0] type1,type2,speed1,speed2,
 input wire [15:0] k1,k2,j1,j2,
 output wire [31:0] gun_ch,
 output wire [15:0] gun_k1,gun_k2,
 output wire present1,present2
);
 // APF controller types: handheld=1, digital pad=2, analog pad=3.
 // Unsupported and absent controllers never inject directions or analog drift.
 assign present1=(type1==1||type1==2||type1==3);
 assign present2=(type2==2||type2==3);
 localparam integer CW=(TICK_CYCLES>1)?$clog2(TICK_CYCLES):1;
 reg [CW-1:0] tick_count=0;
 localparam [CW-1:0] TICK_LAST=CW'(TICK_CYCLES-1);
 wire tick=tick_count==TICK_LAST;
 // Dragon Gun's ten user-facing rates; Q4 coordinate remainder and 60Hz fixed
 // real-time tick. Not tied to game rendering or frame cadence.
 function automatic [5:0] rate(input [3:0] speed);
  case(speed)
   1:rate=3;2:rate=5;3:rate=7;4:rate=10;5:rate=14;
   6:rate=18;7:rate=23;8:rate=29;9:rate=36;10:rate=44;
   default:rate=14;
  endcase
 endfunction
 function automatic signed [8:0] analog_offset(input [7:0] a);
  reg signed [8:0] off;
  begin
   off=$signed({1'b0,a})-9'sd128;
   analog_offset=(off>=-9'sd16&&off<=9'sd16)?9'sd0:off;
  end
 endfunction
 // The original controller-to-position combinational chain violated 96MHz setup.
 // Sample inputs on exactly the old tick; pipeline velocity/rate, delta, sum.
 // Commit three clocks later. TICK_CYCLES >=4 ensures no overlapping updates.
 function automatic signed [8:0] select_velocity(input signed [8:0] analog,
                                                 input neg_dir,pos_dir);
  select_velocity=neg_dir&&pos_dir?9'sd0:neg_dir?-9'sd128:pos_dir?9'sd128:analog;
 endfunction
 function automatic signed [15:0] movement(input signed [8:0] velocity,input [5:0] r);
  movement=($signed(velocity)*$signed({1'b0,r}))>>>3;
 endfunction
 function automatic [11:0] saturate(input signed [15:0] total);
  saturate=(total<0)?12'd0:(total>16'sd4095)?12'd4095:total[11:0];
 endfunction
 reg [1:0] valid_v=0,valid_d=0,valid_s=0;
 (* preserve *) reg signed [8:0] vx1,vy1,vx2,vy2;
 (* preserve *) reg [5:0] rate1_q,rate2_q;
 (* preserve *) reg signed [15:0] dx1,dy1,dx2,dy2;
 (* preserve *) reg signed [15:0] sx1,sy1,sx2,sy2;
 reg [11:0] x1=12'd2048,y1=12'd2048,x2=12'd2048,y2=12'd2048;
 reg [3:0] prev_type1=0,prev_type2=0;
 reg [1:0] armed1=0,armed2=0;
 wire good1=present1&&(type1==prev_type1);
 wire good2=present2&&(type2==prev_type2);
 wire run1=enable&&!reset&&!hold&&good1;
 wire run2=enable&&!reset&&!hold&&good2;
 wire signed [8:0] ax1=(type1==3)?-analog_offset(j1[7:0]):9'sd0;
 wire signed [8:0] ay1=(type1==3)? analog_offset(j1[15:8]):9'sd0;
 wire signed [8:0] ax2=(type2==3)?-analog_offset(j2[7:0]):9'sd0;
 wire signed [8:0] ay2=(type2==3)? analog_offset(j2[15:8]):9'sd0;
 // Upstream Zombie Raid board uses reversed raw gun X, normal raw Y.
 // For screen-right decrease ADC X; for screen-down increase ADC Y.
 assign gun_ch={present2?y2[11:4]:8'h80,present2?x2[11:4]:8'h80,
                present1?y1[11:4]:8'h80,present1?x1[11:4]:8'h80};
 // Gun titles use two digital buttons and Start. Directions drive ADC only.
 // Hold/release-to-rearm prevents phantom fire after menu/pause or source change.
 assign gun_k1=run1?{k1[15],9'd0,(k1[5:4]&armed1),4'd0}:16'd0;
 assign gun_k2=run2?{k2[15],9'd0,(k2[5:4]&armed2),4'd0}:16'd0;
 always @(posedge clk) begin
  if(reset||!enable)begin
   tick_count<=0;x1<=2048;y1<=2048;x2<=2048;y2<=2048;
   armed1<=0;armed2<=0;prev_type1<=0;prev_type2<=0;
   valid_v<=0;valid_d<=0;valid_s<=0;
  end else begin
   // Pending movement was accepted before a later hold/type change. Do not
   // cancel it: prior RTL already committed it on the accepted tick.
   valid_v<=0;
   valid_d<=valid_v;
   valid_s<=valid_d;
   if(valid_s[0])begin x1<=saturate(sx1);y1<=saturate(sy1);end
   if(valid_s[1])begin x2<=saturate(sx2);y2<=saturate(sy2);end
   prev_type1<=type1;prev_type2<=type2;
   if(!run1)armed1<=0;else armed1<=armed1|~k1[5:4];
   if(!run2)armed2<=0;else armed2<=armed2|~k2[5:4];
   if(hold)tick_count<=0;
   else if(tick)begin
    tick_count<=0;
    valid_v<={run2,run1};
   end else tick_count<=tick_count+1'b1;
  end
 end
 // Arithmetic updates on their stage enable; data is irrelevant without
 // valid tokens. No speculative move, false path or multicycle exception.
 always @(posedge clk) begin
  if(tick&&!hold&&run1)begin
   vx1<=select_velocity(ax1,k1[3],k1[2]);
   vy1<=select_velocity(ay1,k1[0],k1[1]);
   rate1_q<=rate(speed1);
  end
  if(tick&&!hold&&run2)begin
   vx2<=select_velocity(ax2,k2[3],k2[2]);
   vy2<=select_velocity(ay2,k2[0],k2[1]);
   rate2_q<=rate(speed2);
  end
  if(valid_v[0])begin dx1<=movement(vx1,rate1_q);dy1<=movement(vy1,rate1_q);end
  if(valid_v[1])begin dx2<=movement(vx2,rate2_q);dy2<=movement(vy2,rate2_q);end
  if(valid_d[0])begin sx1<=$signed({4'b0,x1})+dx1;sy1<=$signed({4'b0,y1})+dy1;end
  if(valid_d[1])begin sx2<=$signed({4'b0,x2})+dx2;sy2<=$signed({4'b0,y2})+dy2;end
 end
endmodule

module seta_zombie_reticle(
 input wire clk,reset,ce,hb,vb,de,enable,show,present1,present2,
 input wire [35:0] gun_aim,
 input wire [23:0] rgb_in,output wire [23:0] rgb_out
);
 // These coordinates count the registered native video pixel/flags together:
 // exactly the upstream Seta.sv visible-pixel convention, no frame buffer.
 reg [8:0] x=0,y=0;
 reg hb_d=1;
 always @(posedge clk)begin
  if(reset)begin x<=0;y<=0;hb_d<=1;end
  else if(ce)begin
   hb_d<=hb;
   if(hb)x<=0;else x<=x+1'b1;
   if(vb)y<=0;else if(hb&&!hb_d)y<=y+1'b1;
  end
 end
 wire [8:0] cx1=gun_aim[8:0],cy1=9'd255-gun_aim[17:9];
 wire [8:0] cx2=gun_aim[26:18],cy2=9'd255-gun_aim[35:27];
 function automatic hit(input [8:0] px,py,cx,cy);
  reg [8:0] dx,dy;
  begin
   dx=px>cx?px-cx:cx-px;dy=py>cy?py-cy:cy-py;
   hit=(cx<384&&cy<240)&&((dx==0&&dy<=6&&dy!=0)||(dy==0&&dx<=6&&dx!=0));
  end
 endfunction
 wire draw1=enable&&show&&!reset&&de&&present1&&hit(x,y,cx1,cy1);
 wire draw2=enable&&show&&!reset&&de&&present2&&hit(x,y,cx2,cy2);
 assign rgb_out=draw1?24'hff2020:draw2?24'h2060ff:rgb_in;
endmodule
