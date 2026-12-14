
// Development-only CPU + banked raster integration. No Pocket APF path yet.
module bazset_p005_endpoint_runtime #(
 parameter integer PLANE_BYTES=32768, EXTERNAL_MAIN=0, EXTERNAL_AUDIO=0, EXTERNAL_GFX=0
, parameter integer EXTERNAL_BOARD_RAM=0)(
 input wire clk,reset,cpu_ce,pixel_ce,start,abort_load,finish,byte_valid,
 input wire [7:0] byte_data,input wire [3:0] joy1,joy2,input wire [1:0] fire1,fire2,coin,start_game,
 output wire byte_ready,loaded,failed,hold,
 output wire [8:0] hpos,vpos,
 output wire frame_start,pixel_valid,underrun,watchdog_expired,
 output wire [7:0] pixel_x,pixel_y,
 output wire [23:0] rgb,
 output wire [4:0] gfx_bank,
 output wire [3:0] lfo,output wire [7:0] sound,pitch,output wire [11:0] ay_a0,ay_b0,ay_c0,ay_a1,ay_b1,ay_c1,output wire ay_mute,ay_irq,output wire finish_ready,output wire [2:0] board_profile,output wire [7:0] control_profile,output wire [7:0] speech_ctrl,output wire speech_ctrl_we,output wire [7:0] speech_cmd,speech_pins, output wire [11:0] ay_a2,ay_b2,ay_c2,input wire speech_intr,speech_rom_req,input wire [13:0] speech_rom_addr,output wire speech_rom_valid,output wire [7:0] speech_rom_data,input wire [4:0] speech_prom_addr,output wire [7:0] speech_prom_data,input wire pause_active,output wire signed [15:0] konami_pcm,output wire konami_valid,input wire dip_override,input wire [31:0] dip_raw,output wire [16:0] external_main_addr,output wire external_main_ce,input wire [7:0] external_main_data,input wire external_hold,output wire [13:0] external_audio_addr,external_voice_addr,output wire external_voice_ce,input wire [7:0] external_audio_data,external_voice_data,output wire [14:0] external_gfx_addr,output wire [11:0] external_web_addr,input wire [7:0] external_gfx0,external_gfx1,external_gfx2,external_web_data,output wire [9:0] external_prom_addr,input wire [7:0] external_prom_data,input wire [4:0] moon_buttons,input wire moon_buttons_valid,service_credit,service_mode
);
 // Lean Galaxian-family runtime: one native Z80 board with standard discrete
 // sound, scroll stars, eight sprites and small bank/pin differences only.
 // No independent derivative CPU, graphics or sound-board engines exist here.
 wire [2:0] profile,rid;
 wire [7:0] ctl;
 wire [16:0] gfx_bytes;
 wire [10:0] prom_bytes;
 wire [3:0] gfx_mode=(ctl==24||ctl==25||ctl==30)?4'd3:ctl==23?4'd2:(profile==1&&ctl!=18)?4'd1:4'd0;
 assign board_profile=profile;
 assign control_profile=ctl;
 assign {ay_a0,ay_b0,ay_c0,ay_a1,ay_b1,ay_c1,ay_a2,ay_b2,ay_c2}=108'd0;
 assign ay_mute=1'b0;assign ay_irq=1'b0;
 assign {speech_ctrl,speech_cmd,speech_pins}=24'd0;assign speech_ctrl_we=1'b0;
 assign speech_rom_valid=1'b0;assign speech_rom_data=8'hff;assign speech_prom_data=8'hff;
 assign konami_pcm=16'sd0;assign konami_valid=1'b0;
 assign external_audio_addr=14'd0;assign external_voice_addr=14'd0;assign external_voice_ce=1'b0;
 assign external_web_addr=12'd0;
 wire [33:0] work_req;
 wire [39:0] video_req,object_req;
 wire [27:0] attr_req;
 wire [23:0] mem_resp;
 wire [31:0] object_rsp;
 bazset_shared_board_ram mem(clk,hold,work_req,video_req,mem_resp);
 bazset_shared_object_ram objects(clk,hold,object_req,attr_req,object_rsp);
 wire [7:0] in0,in1,in2,in3,prot_result,main_data,tc,od,rd,row_attr,harem_colbank,ppa,ppb;
 wire [23:0] unused_ws; wire [3:0] bg;
 wire [15:0] ra;
 wire rw,irq,stars,fx,fy,wd,nmi,active,treset,vb_start;
 wire [9:0] ta;wire [7:0] oa,soa,boa;wire [4:0] ac;wire [15:0] ad;
 wire [7:0] t0,t1,s0,s1,pb,t2,s2;
 wire [14:0] tg,sg;
 wire [4:0] ti,sp;
 wire tv,ready,sm,bm,bb,shell,missile;
 wire [7:0] tx,ty;
 wire [7:0] mx=fx?~hpos[7:0]:hpos[7:0],my=fy?~vpos[7:0]:vpos[7:0];
 wire first_line=!treset&&pixel_ce&&hpos==0;
 wire last_line=!treset&&pixel_ce&&hpos==383;
 wire [8:0] next_y=vpos==263?9'd0:vpos+1'b1;
 reg bullet_requested;
 reg [7:0] xa,ya,xb,yb,xc,yc,txd,tyd,px,py;
 reg tvd,pv;reg [4:0] tid,idx;
 reg [23:0] star0,star1,star2,star3,star4;
 wire [23:0] sn,pal;
 wire [4:0] selected=sp[1:0]!=0?sp:tid;
 assign oa=bb?boa:soa;
 assign underrun=sm||bm;
 assign pixel_valid=pv;assign pixel_x=px;assign pixel_y=py;
 assign rgb=missile?24'hffff00:shell?(ctl==14?24'hffff00:24'hffffff):idx[1:0]!=0?pal:star4;
 bazset_reset_release r(clk,reset||hold,treset);
 bazset_p005_controls controls(.profile(ctl),.run_allowed(loaded),.dip_override(dip_override===1'b1),.dip0(dip_raw[7:0]),.dip1(dip_raw[15:8]),.dip2(dip_raw[23:16]),.dip3(dip_raw[31:24]),.joy1(joy1),.joy2(joy2),.fire1(fire1),.fire2(fire2),.coin(coin),.start(start_game),.service_credit(service_credit===1'b1),.service_mode(service_mode===1'b1),.bill(1'b0),.protection_asserted({2{prot_result[7]}}),.in0(in0),.in1(in1),.in2(in2),.in3(in3));
 bazset_p005_cpu #(.OPCODE_SEPARATE(0),.EXTERNAL_MAIN(EXTERNAL_MAIN),.EXTERNAL_BOARD_RAM(1),.EXTERNAL_MAIN_Z80(0),.EXTERNAL_OBJECT_RAM(1)) cpu(clk,reset,cpu_ce,start,abort_load,finish,byte_valid,byte_data,byte_ready,loaded,failed,hold,profile,ctl,in0,in1,in2,in3,8'hff,!nmi,ta,oa,ac,tc,od,ad,irq,stars,fx,fy,gfx_bank,lfo,sound,pitch,rw,rid,ra,rd,ppa,ppb,,unused_ws,,watchdog_expired,wd,finish_ready,gfx_bytes,prom_bytes,prot_result,bg,main_data,harem_colbank,row_attr,8'hff,1'b0,,,16'd0,,external_main_addr,external_main_ce,external_main_data,external_hold,work_req,video_req,mem_resp,,244'd0,object_req,attr_req,object_rsp);
 bazset_p035_frame_control frame_ctl(clk,treset,pixel_ce,irq,wd,hpos,vpos,,,active,frame_start,vb_start,nmi,watchdog_expired,pause_active,1'b0);
 wire tile_req,sprite_req,sprite_grant;
 bazset_shared_tile_pipe tile(1'b0,3'd0,1'b0,clk,treset,pixel_ce&&active,mx,my,ac,ad,ta,tc,gfx_mode,gfx_bank,tg,t0,t1,tv,ti,tx,ty,1'b0,8'd0,1'b0,1'b0,1'b0,1'b0,8'd0,1'b0,1'b0,1'b0,1'b0,tile_req);
 bazset_shared_sprite_scanline #(.EXTERNAL_GFX(EXTERNAL_GFX)) sprite(1'b0,1'b0,clk,treset,first_line,next_y[7:0],fx,fy,last_line,next_y[7:0],,ready,sm,,soa,od,gfx_mode,gfx_bank,sg,s0,s1,xc,sp,hpos>=256,1'b0,1'b0,8'd0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,sprite_req,sprite_grant);
 bazset_shared_bullet_scanline bullet(clk,treset,1'b0,ready&&!bullet_requested&&!last_line,next_y[7:0],fy,fx,last_line,next_y[7:0],bb,,bm,boa,od,px,py,shell,missile,1'b0,1'b0,1'b0,1'b0);
 bazset_starfield star(.pause_active(pause_active),.clk(clk),.reset(treset),.pixel_ce(pixel_ce),.enabled(stars),.flip_x(fx),.hpos(hpos),.vpos(vpos),.sample0_valid(),.sample1_valid(),.sample0_color(),.sample1_color(),.native_rgb(sn));
 wire [14:0] mapped_sprite_addr=ctl==32?sg+15'd2048:sg;
 assign sprite_grant=!tile_req&&sprite_req;
 assign external_gfx_addr=tile_req?tg:mapped_sprite_addr;
 assign external_prom_addr={5'd0,selected};
 generate if(EXTERNAL_GFX==0)begin:g_local_gfx
 bazset_p005_assets #(.PLANE_BYTES(PLANE_BYTES)) assets(gfx_bytes,clk,hold,rw,rid,ra,rd,tg,mapped_sprite_addr,t0,t1,s0,s1,{5'd0,selected},pb,1'b0,t2,s2);
 end else begin:g_direct_gfx
 assign t0=external_gfx0;assign t1=external_gfx1;assign s0=external_gfx0;assign s1=external_gfx1;assign pb=external_prom_data;
 end endgenerate
 bazset_prom_rgb palette(pb,pal);
 always @(posedge clk)begin
   if(treset)begin
    bullet_requested<=0;xa<=0;ya<=0;xb<=0;yb<=0;xc<=0;yc<=0;tvd<=0;pv<=0;tid<=0;idx<=0;txd<=0;tyd<=0;px<=0;py<=0;
    star0<=0;star1<=0;star2<=0;star3<=0;star4<=0;
   end else begin
    if(first_line||last_line)bullet_requested<=0;else if(ready&&!bullet_requested)bullet_requested<=1;
    xa<=hpos[7:0];ya<=vpos[7:0];xb<=xa;yb<=ya;xc<=xb;yc<=yb;
    star0<=sn;star1<=star0;star2<=star1;star3<=star2;star4<=star3;
    tvd<=tv;tid<=ti;txd<=xc;tyd<=yc;pv<=tvd;px<=txd;py<=tyd;idx<=selected;
   end
 end
endmodule
