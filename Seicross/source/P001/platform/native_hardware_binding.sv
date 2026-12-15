// Pocket interface only: original Seicross game RTL and vendor cores are unchanged.
module native_hardware_binding (
 input wire clk_20m, config_reset, run_allowed,
 input wire [7:0] board_select,
 input wire [3:0] p1_pressed,p2_pressed,service_pressed,
 input wire [1:0] coin_pressed,start_pressed,p1_actions,p2_actions,
 input wire [7:0] axis_x,axis_y,
 input wire pause,
 input wire [24:0] byte_addr,
 input wire [7:0] byte_data,byte_index,
 input wire byte_write,
 output wire pixel_ce,hs,vs,de,
 output wire [23:0] rgb,
 output wire signed [15:0] audio_l,audio_r
);

wire clk=clk_20m;
wire reset;
arcade_reset_release reset_guard(clk,config_reset,run_allowed,reset);
wire load=byte_write && reset && !config_reset;
reg [4:0] div=0;
always @(posedge clk) if(reset) div<=0; else div<=div+1'b1;
assign pixel_ce = !reset && div[2:0]==0;
wire cpu_cen=!reset && div[3:0]==0;
wire audio_cen=!reset && div==0;
wire [3:0] r,g,b;
wire lhbl,lvbl;
assign de=!reset && lhbl && lvbl;
reg vertical=1'b1;
always @(posedge clk) if(load && byte_addr==0) vertical<=byte_data[2:0]==1;
// APF end-of-line scaler slot: horizontal 0, Seicross CW rotation slot 1
assign rgb=de?{r,r,g,g,b,b}:(vertical?24'h002000:24'h0);
wire [5:0] joy1={p1_actions[1],p1_actions[0],p1_pressed[0],p1_pressed[1],p1_pressed[2],p1_pressed[3]};
wire [5:0] joy2={p2_actions[1],p2_actions[0],p2_pressed[0],p2_pressed[1],p2_pressed[2],p2_pressed[3]};
reg [31:0] dips=32'hfcf0f1f0;
always @(posedge clk) if(load && byte_addr==0)
 case(byte_data[2:0])
  3'd3:dips<=32'h5cffffff;
  3'd5:dips<=32'hfff0f1f3;
  default:dips<=32'hfcf0f1f0;
 endcase
// Audio channels 
wire [15:0] psg_snd;
wire psg_snd_rcen;
wire [15:0] dac_snd;
wire dac_snd_rcen;
wire mute;
// Additional ports
wire [7:0] videoram_dout;
wire [9:0] tile_vram_addr;
wire  spriteram0_we;
wire [4:0] obj_ram1_addr;
wire [7:0] obj_ram1_data;
wire [7:0] nvram_dout;
wire  nvram_we;
wire [7:0] sharedram_din;
wire [7:0] mcu_sharedram_dout;
wire [7:0] videoram_din;
wire  videoram_we;
wire [7:0] obj_ram0_data;
wire  row_scroll_we;
wire [7:0] nvram_din;
wire  sharedram_we;
wire [7:0] mcu_sharedram_din;
wire [7:0] tile_color_data;
wire [6:0] spriteram0_addr;
wire [7:0] spriteram1_din;
wire [7:0] scroll_video_data;
wire [5:0] proms_addr;
wire [10:0] sharedram_addr;
wire [7:0] colorram_dout;
wire [4:0] scroll_video_addr;
wire [7:0] tile_vram_data;
wire [7:0] nvram_addr;
wire [10:0] mcu_sharedram_addr;
wire [7:0] colorram_din;
wire  colorram_we;
wire [8:0] tile_color_addr;
wire [6:0] obj_ram0_addr;
wire [4:0] spriteram1_addr;
wire [4:0] row_scroll_addr;
wire [7:0] sharedram_dout;
wire [8:0] colorram_addr;
wire [7:0] spriteram0_din;
wire [7:0] spriteram0_dout;
wire [7:0] spriteram1_dout;
wire  spriteram1_we;
wire [7:0] row_scroll_din;
wire [7:0] row_scroll_dout;
wire [7:0] proms_data;
wire  mcu_sharedram_we;
wire [9:0] videoram_addr;

wire [14:0] maincpu_addr;
wire [ 7:0] maincpu_data;
wire        maincpu_cs, maincpu_ok;
wire [14:0] mcu_addr;
wire [ 7:0] mcu_data;
wire        mcu_cs, mcu_ok;
wire [13:1] scr_addr;
wire [15:0] scr_data;
wire        scr_cs, scr_ok;
wire [13:1] obj_addr;
wire [15:0] obj_data;
wire        obj_cs, obj_ok;
jtseicro_game u_game(
 .psg_snd(psg_snd),
 .psg_snd_rcen(psg_snd_rcen),
 .dac_snd(dac_snd),
 .dac_snd_rcen(dac_snd_rcen),
 .videoram_dout(videoram_dout),
 .tile_vram_addr(tile_vram_addr),
 .spriteram0_we(spriteram0_we),
 .obj_ram1_addr(obj_ram1_addr),
 .obj_ram1_data(obj_ram1_data),
 .nvram_dout(nvram_dout),
 .nvram_we(nvram_we),
 .sharedram_din(sharedram_din),
 .mcu_sharedram_dout(mcu_sharedram_dout),
 .videoram_din(videoram_din),
 .videoram_we(videoram_we),
 .obj_ram0_data(obj_ram0_data),
 .row_scroll_we(row_scroll_we),
 .nvram_din(nvram_din),
 .sharedram_we(sharedram_we),
 .mcu_sharedram_din(mcu_sharedram_din),
 .tile_color_data(tile_color_data),
 .spriteram0_addr(spriteram0_addr),
 .spriteram1_din(spriteram1_din),
 .scroll_video_data(scroll_video_data),
 .proms_addr(proms_addr),
 .sharedram_addr(sharedram_addr),
 .colorram_dout(colorram_dout),
 .scroll_video_addr(scroll_video_addr),
 .tile_vram_data(tile_vram_data),
 .nvram_addr(nvram_addr),
 .mcu_sharedram_addr(mcu_sharedram_addr),
 .colorram_din(colorram_din),
 .colorram_we(colorram_we),
 .tile_color_addr(tile_color_addr),
 .obj_ram0_addr(obj_ram0_addr),
 .spriteram1_addr(spriteram1_addr),
 .row_scroll_addr(row_scroll_addr),
 .sharedram_dout(sharedram_dout),
 .colorram_addr(colorram_addr),
 .spriteram0_din(spriteram0_din),
 .spriteram0_dout(spriteram0_dout),
 .spriteram1_dout(spriteram1_dout),
 .spriteram1_we(spriteram1_we),
 .row_scroll_din(row_scroll_din),
 .row_scroll_dout(row_scroll_dout),
 .proms_data(proms_data),
 .mcu_sharedram_we(mcu_sharedram_we),
 .videoram_addr(videoram_addr),
 .maincpu_addr(maincpu_addr),
 .maincpu_data(maincpu_data),
 .maincpu_cs(maincpu_cs),
 .maincpu_ok(maincpu_ok),
 .mcu_addr(mcu_addr),
 .mcu_data(mcu_data),
 .mcu_cs(mcu_cs),
 .mcu_ok(mcu_ok),
 .scr_addr(scr_addr),
 .scr_data(scr_data),
 .scr_cs(scr_cs),
 .scr_ok(scr_ok),
 .obj_addr(obj_addr),
 .obj_data(obj_data),
 .obj_cs(obj_cs),
 .obj_ok(obj_ok),
 .rst(reset),
 .clk(clk),
 .rst24(reset),
 .clk24(clk),
 .rst96(reset),
 .clk96(clk),
 .pxl_cen(pixel_ce),
 .pxl2_cen((!reset && div[1:0]==0)),
 .cpu_cen(cpu_cen),
 .audio_cen(audio_cen),
 .red(r),
 .green(g),
 .blue(b),
 .LHBL(lhbl),
 .LVBL(lvbl),
 .HS(hs),
 .VS(vs),
 .joystick1(~joy1),
 .joystick2(~joy2),
 .joystick3(6'd0),
 .joystick4(6'd0),
 .cab_1p({2'b11,~start_pressed}),
 .coin({2'b11,~coin_pressed}),
 .service(~service_pressed[0]),
 .dipsw(dips),
 .status(32'd0),
 .dip_pause(!pause),
 .dip_test(1'b1),
 .dip_flip(1'b0),
 .tilt(1'b0),
 .dip_fxlevel(2'd0),
 .gfx_en(4'hf),
 .debug_bus(8'd0),
 .debug_view(),
 .snd_en(6'b000011),
 .snd_vol(8'h80),
 .dial_x(2'd0),
 .dial_y(2'd0),
 .prog_addr(byte_addr[21:0]),
 .prog_data(byte_data),
 .prog_we(load),
 .prog_ba(2'd0),
 .ioctl_addr({1'b0,byte_addr}),
 .prom_we(1'b0),
 .header((byte_addr<4)),
 .ioctl_ram(1'b0),
 .ioctl_cart(1'b0),
 .joyana_l1(16'd0),
 .joyana_l2(16'd0),
 .joyana_l3(16'd0),
 .joyana_l4(16'd0),
 .joyana_r1(16'd0),
 .joyana_r2(16'd0),
 .joyana_r3(16'd0),
 .joyana_r4(16'd0)
);

// MRA byte order: header 4, CPU 0x7800, graphics 0x4000, PROM 0x40.
localparam CPU_START=25'h4,GFX_START=25'h7804,PROM_START=25'hb804,ROM_END=25'hb844;
wire [24:0] cpu_off=byte_addr-CPU_START,gfx_off=byte_addr-GFX_START;
wire pc_we=load && byte_addr>=CPU_START && byte_addr<GFX_START;
wire gfx_we=load && byte_addr>=GFX_START && byte_addr<PROM_START;
wire prom_wr=load && byte_addr>=PROM_START && byte_addr<ROM_END;
seicross_rom_pair #(.AW(15)) cpu_rom(clk,pc_we,cpu_off[14:0],byte_data,maincpu_addr,maincpu_cs,maincpu_data,maincpu_ok,mcu_addr,mcu_cs,mcu_data,mcu_ok);
wire [7:0] scr_hi,scr_lo,obj_hi,obj_lo;
wire sh_ok,sl_ok,oh_ok,ol_ok;
seicross_rom_pair #(.AW(13)) gfx_hi(clk,gfx_we&&!gfx_off[0],gfx_off[13:1],byte_data,scr_addr,scr_cs,scr_hi,sh_ok,obj_addr,obj_cs,obj_hi,oh_ok);
seicross_rom_pair #(.AW(13)) gfx_lo(clk,gfx_we&&gfx_off[0],gfx_off[13:1],byte_data,scr_addr,scr_cs,scr_lo,sl_ok,obj_addr,obj_cs,obj_lo,ol_ok);
assign scr_data={scr_lo,scr_hi}; assign obj_data={obj_lo,obj_hi};
assign scr_ok=sh_ok&&sl_ok; assign obj_ok=oh_ok&&ol_ok;
wire [24:0] prom_off=byte_addr-PROM_START;
jtframe_prom #(.DW(8),.AW(6)) palette_rom(.clk(clk),.cen(1'b1),.data(byte_data),.rd_addr(proms_addr),.wr_addr(prom_off[5:0]),.we(prom_wr),.q(proms_data));
wire nvram_load=load && byte_addr>=ROM_END && byte_addr<ROM_END+25'd256;
jtframe_ram #(.AW(8),.DW(8)) nvram(.clk(clk),.cen(1'b1),.addr(nvram_load?byte_addr[7:0]-8'h44:nvram_addr),.data(nvram_load?byte_data:nvram_din),.we(nvram_load||(nvram_we&&!reset)),.q(nvram_dout));
// Dual port BRAM for sharedram and mcu_sharedram
jtframe_dual_ram #(
    .AW(11),
    .LATCH0_IN(0),
    .LATCH0_OUT(0),
    .LATCH1_IN(0),
    .LATCH1_OUT(0)
) u_bram_sharedram(
    // Port 0 - sharedram
    .clk0   ( clk ),
    .addr0  ( sharedram_addr ),
    .data0  ( sharedram_din  ),
    .we0    (  sharedram_we ), 
    .q0     ( sharedram_dout ),
    // Port 1 - mcu_sharedram
    .clk1   ( clk ),
    .data1  ( mcu_sharedram_din ),
    .addr1  ( mcu_sharedram_addr[10:0] ),
    .we1    ( mcu_sharedram_we  ),
    .q1     ( mcu_sharedram_dout )
);
// Dual port BRAM for videoram and tile_vram
jtframe_dual_ram #(
    .AW(10),
    .LATCH0_IN(0),
    .LATCH0_OUT(0),
    .LATCH1_IN(0),
    .LATCH1_OUT(0),
    .SIMFILE("videoram.bin")
) u_bram_videoram(
    // Port 0 - videoram
    .clk0   ( clk ),
    .addr0  ( videoram_addr ),
    .data0  ( videoram_din  ),
    .we0    (  videoram_we ), 
    .q0     ( videoram_dout ),
    // Port 1 - tile_vram
    .clk1   ( clk ),
    .data1  ( 8'd0 ),
    .addr1  ( tile_vram_addr[9:0] ),
    .we1    ( 1'd0  ),
    .q1     ( tile_vram_data )
);
// Dual port BRAM for colorram and tile_color
jtframe_dual_ram #(
    .AW(9),
    .LATCH0_IN(0),
    .LATCH0_OUT(0),
    .LATCH1_IN(0),
    .LATCH1_OUT(0),
    .SIMFILE("colorram.bin")
) u_bram_colorram(
    // Port 0 - colorram
    .clk0   ( clk ),
    .addr0  ( colorram_addr ),
    .data0  ( colorram_din  ),
    .we0    (  colorram_we ), 
    .q0     ( colorram_dout ),
    // Port 1 - tile_color
    .clk1   ( clk ),
    .data1  ( 8'd0 ),
    .addr1  ( tile_color_addr[8:0] ),
    .we1    ( 1'd0  ),
    .q1     ( tile_color_data )
);
// Dual port BRAM for spriteram0 and obj_ram0
jtframe_dual_ram #(
    .AW(7),
    .LATCH0_IN(0),
    .LATCH0_OUT(0),
    .LATCH1_IN(0),
    .LATCH1_OUT(0),
    .SIMFILE("spriteram0.bin")
) u_bram_spriteram0(
    // Port 0 - spriteram0
    .clk0   ( clk ),
    .addr0  ( spriteram0_addr ),
    .data0  ( spriteram0_din  ),
    .we0    (  spriteram0_we ), 
    .q0     ( spriteram0_dout ),
    // Port 1 - obj_ram0
    .clk1   ( clk ),
    .data1  ( 8'd0 ),
    .addr1  ( obj_ram0_addr[6:0] ),
    .we1    ( 1'd0  ),
    .q1     ( obj_ram0_data )
);
// Dual port BRAM for spriteram1 and obj_ram1
jtframe_dual_ram #(
    .AW(5),
    .LATCH0_IN(0),
    .LATCH0_OUT(0),
    .LATCH1_IN(0),
    .LATCH1_OUT(0),
    .SIMFILE("spriteram1.bin")
) u_bram_spriteram1(
    // Port 0 - spriteram1
    .clk0   ( clk ),
    .addr0  ( spriteram1_addr ),
    .data0  ( spriteram1_din  ),
    .we0    (  spriteram1_we ), 
    .q0     ( spriteram1_dout ),
    // Port 1 - obj_ram1
    .clk1   ( clk ),
    .data1  ( 8'd0 ),
    .addr1  ( obj_ram1_addr[4:0] ),
    .we1    ( 1'd0  ),
    .q1     ( obj_ram1_data )
);
// Dual port BRAM for row_scroll and scroll_video
jtframe_dual_ram #(
    .AW(5),
    .LATCH0_IN(0),
    .LATCH0_OUT(0),
    .LATCH1_IN(0),
    .LATCH1_OUT(0),
    .SIMFILE("row_scroll.bin")
) u_bram_row_scroll(
    // Port 0 - row_scroll
    .clk0   ( clk ),
    .addr0  ( row_scroll_addr ),
    .data0  ( row_scroll_din  ),
    .we0    (  row_scroll_we ), 
    .q0     ( row_scroll_dout ),
    // Port 1 - scroll_video
    .clk1   ( clk ),
    .data1  ( 8'd0 ),
    .addr1  ( scroll_video_addr[4:0] ),
    .we1    ( 1'd0  ),
    .q1     ( scroll_video_data )
);
wire signed [15:0] snd;
wire sample;
jtframe_rcmix #(
    .W0(16),
    .W1(16),
    .STEREO0( 0),
    .STEREO1( 0),
    .STEREO2( 0),
    .STEREO3( 0),
    .STEREO4( 0),
    .STEREO5( 0),
    .DCRM0  ( 1),
    .DCRM1  ( 1),
    .DCRM2  ( 0),
    .DCRM3  ( 0),
    .DCRM4  ( 0),
    .DCRM5  ( 0),
    .STEREO ( 0),
    // Fractional cen for 192kHz
    .FRACW( 17), .FRACN(224), .FRACM(57339)
) u_rcmix(
.rst    ( reset     ),
    .clk    ( clk       ),

    .mute   ( 1'b0      ),
    .sample ( sample    ),
    .ch_en  ( 6'b000011 ),
    .gpole  ( 15'h00 ), 
    .ch0    ( psg_snd ),
    .ch1    ( dac_snd ),
    .ch2    ( 16'd0 ),
    .ch3    ( 16'd0 ),
    .ch4    ( 16'd0 ),
    .ch5    ( 16'd0 ),
    .p0     ( psg_snd_rcen?{15'h728B,15'h728B} : 30'h0), // 3386 Hz, 3386 Hz 
    .p1     ( dac_snd_rcen?{15'h00,15'h728B} : 30'h0), // 3386 Hz, 0 Hz 
    .p2     ( 30'h0), 
    .p3     ( 30'h0), 
    .p4     ( 30'h0), 
    .p5     ( 30'h0), 
    // Active summing network. Opamp feedback resistor 47k 
    .g0     ( 8'h40 ), // 0.50  psg_snd
    .g1     ( 8'h40 ), // 0.50  dac_snd
    .g2     ( 8'h00 ), // 0.00 
    .g3     ( 8'h00 ), // 0.00 
    .g4     ( 8'h00 ), // 0.00 
    .g5     ( 8'h00 ), // 0.00 
    .gain   ( 8'h80     ),
    .mixed  ( snd       ),
    .peak   (),
    .vu     ()
);
assign audio_l=(!reset&&!pause)?snd:16'sd0;
assign audio_r=audio_l;
endmodule

module seicross_rom_pair #(parameter AW=15)(
input wire clk,we,input wire [AW-1:0] wa,input wire [7:0] wd,
input wire [AW-1:0] a,input wire cs_a, output reg [7:0] qa,output wire ok_a,
input wire [AW-1:0] b,input wire cs_b, output reg [7:0] qb,output wire ok_b);
reg [7:0] mem [0:(1<<AW)-1];
reg [AW-1:0] last_a,last_b;
reg valid_a=0,valid_b=0;
always @(posedge clk) begin
 if(we) mem[wa]<=wd;
 else qa<=mem[a];
 qb<=mem[b]; last_a<=a; last_b<=b;
 valid_a<=cs_a&&!we; valid_b<=cs_b&&!we;
end
assign ok_a=valid_a && cs_a && last_a==a;
assign ok_b=valid_b && cs_b && last_b==b;
endmodule

