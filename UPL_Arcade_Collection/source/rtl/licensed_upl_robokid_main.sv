// SPDX-License-Identifier: BSD-3-Clause
// Byte-addressed CPU RAM with independent 16-bit video read port.
// Video word is {odd byte, even byte}; palette consumer must swap byte order.
module licensed_upl_ram16 #(parameter integer AB=11)(
 input wire clk,wr,
 input wire [AB-1:0] cpu_address,
 input wire [7:0] cpu_data,
 output wire [7:0] cpu_q,
 input wire [AB-1:0] video_address,
 output wire [15:0] video_q
);
 (* ramstyle="M10K" *) reg [7:0] even_mem [0:(1<<(AB-1))-1];
 (* ramstyle="M10K" *) reg [7:0] odd_mem [0:(1<<(AB-1))-1];
 reg [7:0] even_cpu_q,odd_cpu_q,even_video_q,odd_video_q;
 reg cpu_lsb_q;
 integer i;
 initial begin
  for(i=0;i<(1<<(AB-1));i=i+1)begin even_mem[i]=0;odd_mem[i]=0;end
 end
 // CPU port A reads and writes the same word. Video port B is read-only.
 // Register each physical bank output before the byte-select mux.
 always @(posedge clk)begin
  if(wr&&!cpu_address[0])even_mem[cpu_address[AB-1:1]]<=cpu_data;
  even_cpu_q<=even_mem[cpu_address[AB-1:1]];
  even_video_q<=even_mem[video_address[AB-1:1]];
 end
 always @(posedge clk)begin
  if(wr&&cpu_address[0])odd_mem[cpu_address[AB-1:1]]<=cpu_data;
  odd_cpu_q<=odd_mem[cpu_address[AB-1:1]];
  odd_video_q<=odd_mem[video_address[AB-1:1]];
 end
 always @(posedge clk)cpu_lsb_q<=cpu_address[0];
 assign cpu_q=cpu_lsb_q?odd_cpu_q:even_cpu_q;
 assign video_q={odd_video_q,even_video_q};
endmodule

// First independent board integration: framebuffer hardware profile 2.
// ROM port must return stable data before the next CPU sampling enable.
// CPU clock enable 6 MHz at 24 MHz system clock; external wait is active low.
module licensed_upl_robokid_main #(parameter DEDICATED_VIDEO_PORTS=0, parameter [1:0] BOARD_PROFILE=2, parameter DYNAMIC_PROFILE=0)(
 input wire [1:0] board_profile,
 input wire clk,reset,cpu_ce,rom_wait_n,vblank,
 input wire [7:0] keycoin,pad1,pad2,dip1,dip2,
 output wire rom_request,
 output wire [18:0] rom_address,
 input wire [7:0] rom_data,
 input wire [2:0] video_select,
 input wire [12:0] video_address,
 output reg [15:0] video_data,
 input wire [10:0] sprite_video_address,palette_video_address,
 output wire [15:0] sprite_video_data,palette_video_data,
 output wire [47:0] scroll_x,scroll_y,
 output wire [2:0] layer_enable,
 output wire sound_reset,flip_screen,overdraw,sound_command_valid,
 output wire [7:0] sound_command,
 output wire [15:0] cpu_address,
 output wire [7:0] cpu_data_out,
 output wire cpu_read,cpu_write,cpu_irq_ack,cpu_halt,
 output wire [7:0] cpu_route,rom_bank
);
 wire [1:0] active_profile=DYNAMIC_PROFILE?board_profile:BOARD_PROFILE;
 wire m1_n,mreq_n,iorq_n,rd_n,wr_n,rfsh_n,halt_n,busak_n;
 reg [7:0] cpu_data_in;
 wire irq;
 wire [7:0] vector;
 wire [7:0] unused_latch;
 t80sv_T80se cpu(.RESET_n(!reset),.CLK_n(clk),.CLKEN(cpu_ce),.WAIT_n(rom_wait_n),
 .INT_n(!irq),.NMI_n(1'b1),.BUSRQ_n(1'b1),.M1_n(m1_n),.MREQ_n(mreq_n),
 .IORQ_n(iorq_n),.RD_n(rd_n),.WR_n(wr_n),.RFSH_n(rfsh_n),.HALT_n(halt_n),
 .BUSAK_n(busak_n),.A(cpu_address),.DI(cpu_data_in),.DO(cpu_data_out));
 wire read_level=!mreq_n&&!rd_n&&rfsh_n;
 wire write_level=!mreq_n&&!wr_n&&rfsh_n;
 wire ack_level=!iorq_n&&!m1_n;
 reg old_write,old_read,old_ack;
 always @(posedge clk)begin
  if(reset)begin old_write<=0;old_read<=0;old_ack<=0;end
  else begin old_write<=write_level;old_read<=read_level;old_ack<=ack_level;end
 end
 assign cpu_read=read_level&&!old_read&&!reset;
 assign cpu_write=write_level&&!old_write&&!reset;
 assign cpu_irq_ack=ack_level&&!old_ack&&!reset;
 assign cpu_halt=!halt_n;
 wire [15:0] offset;
 licensed_upl_route map({3'b0,active_profile},cpu_address,write_level,cpu_route,offset);
 wire [22:0] banked_rom;
 wire [8:0] vram_bank;
 wire [12:0] unused_vram_addr;
 licensed_upl_controls ctrl(.clk(clk),.reset(reset),.wr(cpu_write),.profile({3'b0,active_profile}),.address(cpu_address),
 .data(cpu_data_out),.rom_bank_mask(active_profile<2?8'h07:8'h0f),.vram_window_offset(10'b0),.vram_layer(2'b0),.rom_bank(rom_bank),
 .banked_rom_address(banked_rom),.sound_reset(sound_reset),.flip_screen(flip_screen),.overdraw(overdraw),
 .sound_command_valid(sound_command_valid),.sound_command(sound_command),.scroll_x(scroll_x),.scroll_y(scroll_y),
 .layer_enable(layer_enable),.vram_bank(vram_bank),.vram_address(unused_vram_addr));
 licensed_upl_irq_latch interrupt(.clk(clk),.reset(reset),.vblank(vblank),.cpu_irq_ack(cpu_irq_ack),
 .command_write(sound_command_valid),.command_data(sound_command),.main_irq(irq),.irq_vector(vector),.sound_latch(unused_latch));
 wire bank_route=cpu_route==36||cpu_route==19||cpu_route==2||cpu_route==56;
 assign rom_request=read_level&&(cpu_route==35||cpu_route==18||cpu_route==1||cpu_route==55||bank_route);
 assign rom_address=bank_route?banked_rom[18:0]:{3'b0,cpu_address};
 wire [7:0] pal_q,fg_q,bg0_q,bg1_q,bg2_q,work_q,spr_q;
 wire [15:0] pal_v,fg_v,bg0_v,bg1_v,bg2_v,spr_v,work_v;
 licensed_upl_ram16 pal(clk,cpu_write&&(cpu_route==37||cpu_route==24||cpu_route==13||cpu_route==74),offset[10:0],cpu_data_out,pal_q,(DEDICATED_VIDEO_PORTS?palette_video_address:video_address[10:0]),pal_v);
 licensed_upl_ram16 fg(clk,cpu_write&&(cpu_route==38||cpu_route==23||cpu_route==14||cpu_route==73),offset[10:0],cpu_data_out,fg_q,video_address[10:0],fg_v);
 // Profile 3 supports 8 KiB per BG plane; static smaller-board builds retain 2 KiB.
 localparam BG_AB=(DYNAMIC_PROFILE||BOARD_PROFILE==3)?13:11;
 wire [12:0] bg_addr0=active_profile<2?{2'b0,offset[10:0]}:{vram_bank[2:0],offset[9:0]};
 wire [12:0] bg_addr1={vram_bank[5:3],offset[9:0]};
 wire [12:0] bg_addr2={vram_bank[8:6],offset[9:0]};
 licensed_upl_ram16 #(.AB(BG_AB)) bg0(clk,cpu_write&&(cpu_route==41||cpu_route==22||cpu_route==15||cpu_route==70),bg_addr0[BG_AB-1:0],cpu_data_out,bg0_q,video_address[BG_AB-1:0],bg0_v);
 licensed_upl_ram16 #(.AB(BG_AB)) bg1(clk,cpu_write&&(cpu_route==40||cpu_route==71),bg_addr1[BG_AB-1:0],cpu_data_out,bg1_q,video_address[BG_AB-1:0],bg1_v);
 licensed_upl_ram16 #(.AB(BG_AB)) bg2(clk,cpu_write&&(cpu_route==39||cpu_route==72),bg_addr2[BG_AB-1:0],cpu_data_out,bg2_q,video_address[BG_AB-1:0],bg2_v);
 wire [7:0] omega_io;
 licensed_upl_omega_io omega(.clk(clk),.reset(reset),.wr(cpu_write&&cpu_route==62),.rd(cpu_read&&cpu_route==58),
 .offset(offset[1:0]),.data(cpu_data_out),.dip1(dip1),.dip2(dip2),.pad1(pad1),.pad2(pad2),.result(omega_io));
 licensed_upl_ram16 #(.AB(13)) work(clk,cpu_write&&(cpu_route==53||cpu_route==20||cpu_route==16||cpu_route==75),offset[12:0],cpu_data_out,work_q,video_address,work_v);
 assign sprite_video_data=spr_v; assign palette_video_data=pal_v;
 licensed_upl_ram16 sprites(clk,cpu_write&&(cpu_route==54||cpu_route==21||cpu_route==17||cpu_route==76),offset[10:0],cpu_data_out,spr_q,(DEDICATED_VIDEO_PORTS?sprite_video_address:video_address[10:0]),spr_v);
 always @*begin
  case(video_select)
   0:video_data=pal_v;1:video_data=fg_v;2:video_data=bg0_v;
   3:video_data=bg1_v;4:video_data=bg2_v;5:video_data=spr_v;
   default:video_data=work_v;
  endcase
  cpu_data_in=8'hff;
  if(ack_level)cpu_data_in=vector;
  else case(cpu_route)
   1,2,18,19,35,36,55,56:cpu_data_in=rom_data;
   13,24,37,74:cpu_data_in=pal_q;14,23,38,73:cpu_data_in=fg_q;
   39,72:cpu_data_in=bg2_q;40,71:cpu_data_in=bg1_q;15,22,41,70:cpu_data_in=bg0_q;
   3,25,42,57:cpu_data_in=keycoin;4,26,43:cpu_data_in=pad1;5,27,44:cpu_data_in=pad2;
   6,28,45:cpu_data_in=dip1;7,29,46:cpu_data_in=dip2;
   16,20,53,75:cpu_data_in=work_q;17,21,54,76:cpu_data_in=spr_q;
   58:cpu_data_in=omega_io;
   default:begin end
  endcase
 end
endmodule







