// SPDX-License-Identifier: BSD-3-Clause
// Independent UPL framebuffer-family sound bus. Yamaha cores are separate GPL
// vendor dependencies with notices in vendor/README.md.
module licensed_upl_robokid_sound(
 input wire clk,reset,sound_reset,rom_wait_n,
 input wire [1:0] profile,
 input wire [7:0] sound_latch,
 output wire rom_request,
 output wire [17:0] rom_address,
 input wire [7:0] rom_data,
 output wire signed [15:0] audio,
 output wire audio_ce,
 output wire [15:0] cpu_address,
 output wire [7:0] cpu_data_out,
 output wire cpu_rom_read,cpu_ram_write,ym0_write,ym1_write,latch_read
);
 wire cpu_ce,ym_ce;
 licensed_upl_clock_ce #(.TARGET_HZ(5000000)) cpu_clock(clk,reset,cpu_ce);
 licensed_upl_clock_ce #(.TARGET_HZ(1500000)) ym_clock(clk,reset,ym_ce);
 reg [11:0] reset_count;
 always @(posedge clk)begin
  if(reset)reset_count<=0;
  else if(reset_count!=12'hfff)reset_count<=reset_count+1;
 end
 wire chip_reset=reset || reset_count!=12'hfff;
 wire cpu_reset=chip_reset||sound_reset;
 wire m1_n,mreq_n,iorq_n,rd_n,wr_n,rfsh_n,halt_n,busak_n;
 wire ym0_irq_n,ym1_irq_n;
 reg [7:0] cpu_data_in;
 t80sv_T80se cpu(.RESET_n(!cpu_reset),.CLK_n(clk),.CLKEN(cpu_ce),.WAIT_n(cpu_wait_n),
 .INT_n(ym0_irq_n),.NMI_n(1'b1),.BUSRQ_n(1'b1),.M1_n(m1_n),.MREQ_n(mreq_n),
 .IORQ_n(iorq_n),.RD_n(rd_n),.WR_n(wr_n),.RFSH_n(rfsh_n),.HALT_n(halt_n),
 .BUSAK_n(busak_n),.A(cpu_address),.DI(cpu_data_in),.DO(cpu_data_out));
 wire mem_rd=!mreq_n&&!rd_n&&rfsh_n;
 wire mem_wr=!mreq_n&&!wr_n&&rfsh_n;
 wire io_wr=!iorq_n&&!wr_n&&m1_n;
 reg last_rd,last_wr,last_io;
 always @(posedge clk)begin
  if(cpu_reset)begin last_rd<=0;last_wr<=0;last_io<=0;end
  else begin last_rd<=mem_rd;last_wr<=mem_wr;last_io<=io_wr;end
 end
 wire [7:0] mem_route,io_route;
 wire [15:0] mem_offset,io_offset;
 licensed_upl_route mem_map(profile==0?5'd5:5'd4,cpu_address,mem_wr,mem_route,mem_offset);
 licensed_upl_route io_map(5'd7,cpu_address,1'b1,io_route,io_offset);
 assign rom_request=cpu_rom_req||pcm_request;
 assign rom_address=pcm_request?{2'b10,pcm_addr}:(profile==0&&!m1_n&&cpu_address<16'h8000 ?{2'b01,cpu_address}:{2'b00,cpu_address});
 assign cpu_rom_read=cpu_rom_req&&!last_rd&&!cpu_reset;
 assign latch_read=mem_rd&&!last_rd&&mem_route==80&&!cpu_reset;
 assign cpu_ram_write=mem_wr&&!last_wr&&mem_route==79&&!cpu_reset;
 assign ym0_write=io_wr&&!last_io&&io_route==84&&!cpu_reset;
 assign ym1_write=io_wr&&!last_io&&io_route==85&&!cpu_reset;
 wire cpu_rom_req=mem_rd&&(mem_route==77||mem_route==78);
 wire pcm_ce;
 licensed_upl_clock_ce #(.TARGET_HZ(16300)) pcm_clock(clk,reset,pcm_ce);
 reg [15:0] pcm_addr;
 reg [1:0] pcm_state;
 reg pcm_active,pcm_end;
 reg signed [15:0] pcm_sample;
 wire pcm_request=profile==0&&pcm_state!=0;
 wire cpu_wait_n=!(cpu_rom_req&&pcm_request)&&(!cpu_rom_req||rom_wait_n);
 wire pcm_trigger=profile==0&&mem_wr&&!last_wr&&mem_route==81&&!cpu_reset;
 always @(posedge clk)begin
   if(cpu_reset||profile!=0)begin pcm_addr<=0;pcm_state<=0;pcm_active<=0;pcm_end<=0;pcm_sample<=0;end
   else if(pcm_trigger)begin pcm_addr<={cpu_data_out,8'b0};pcm_state<=0;pcm_active<=1;pcm_end<=0;pcm_sample<=0;end
   else case(pcm_state)
    0:if(pcm_ce&&pcm_active)begin if(pcm_end)begin pcm_sample<=0;pcm_active<=0;pcm_end<=0;end else pcm_state<=1;end
    1:pcm_state<=2;
    2:if(rom_wait_n)begin
       pcm_state<=0;
       if(rom_data==0)begin pcm_active<=0;pcm_end<=0;pcm_sample<=0;end
       else begin pcm_sample<={1'b0,rom_data,7'b0};
        if(pcm_addr==16'hffff)pcm_end<=1;else pcm_addr<=pcm_addr+1'b1;
       end
    end
    default:pcm_state<=0;
   endcase
 end
 wire [7:0] ram_q;
 wire [15:0] unused;
 licensed_upl_ram16 ram(clk,cpu_ram_write,mem_offset[10:0],cpu_data_out,ram_q,11'b0,unused);
 always @*begin
  cpu_data_in=8'hff;
  case(mem_route)
   77,78:cpu_data_in=rom_data;
   79:cpu_data_in=ram_q;
   80:cpu_data_in=sound_latch;
   default:begin end
  endcase
 end
 wire signed [15:0] snd0,snd1;
 wire sample0,sample1;
 jt03 ym0(.rst(chip_reset),.clk(clk),.cen(ym_ce),.din(cpu_data_out),.addr(io_offset[0]),.cs_n(!ym0_write),.wr_n(!ym0_write),
 .dout(),.irq_n(ym0_irq_n),.IOA_in(8'hff),.IOB_in(8'hff),.IOA_out(),.IOB_out(),.IOA_oe(),.IOB_oe(),
 .psg_A(),.psg_B(),.psg_C(),.fm_snd(),.psg_snd(),.snd(snd0),.snd_sample(sample0),.debug_view());
 jt03 ym1(.rst(chip_reset),.clk(clk),.cen(ym_ce),.din(cpu_data_out),.addr(io_offset[0]),.cs_n(!ym1_write),.wr_n(!ym1_write),
 .dout(),.irq_n(ym1_irq_n),.IOA_in(8'hff),.IOB_in(8'hff),.IOA_out(),.IOB_out(),.IOA_oe(),.IOB_oe(),
 .psg_A(),.psg_B(),.psg_C(),.fm_snd(),.psg_snd(),.snd(snd1),.snd_sample(sample1),.debug_view());
 wire signed [16:0] mix=$signed(snd0)+$signed(snd1);
 wire signed [17:0] mix_pcm=$signed(mix[16:1])+$signed(pcm_sample)-($signed(pcm_sample)>>>2);
 assign audio=profile!=0?mix[16:1]:mix_pcm>18'sd32767 ?16'sh7fff:mix_pcm< -18'sd32768 ?16'sh8000:mix_pcm[15:0];
 reg previous_sample; always @(posedge clk)begin if(chip_reset)previous_sample<=0;else previous_sample<=sample0;end assign audio_ce=!chip_reset&&sample0&&!previous_sample;
endmodule





