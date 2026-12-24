// Pac-Man P001 runtime adapter. Existing BAZFRAME CE and unchanged Rodimus board/CPU.
// Private host-loaded bytes; no embedded program or game asset data.
module bf_pacman_game_p001 #(
 parameter integer CE_NUM=1, CE_DEN=8
)(
 input wire clk, reset, run_enable,
 input wire load_we, input wire [17:0] load_addr, input wire [7:0] load_data,
 input wire [7:0] in0,in1,dsw1,dsw2,
 input wire pause,
 output wire [7:0] red,green,blue,
 output wire hs,vs,hblank,vblank,pixel_ce,
 output wire signed [15:0] audio,
 output wire [15:0] cpu_addr,
 output wire cpu_m1_n,cpu_mreq_n,cpu_rd_n
);
 wire run=run_enable && !reset;
 wire loading=load_we && !run;
 bf_clock_enable #(.NUM(CE_NUM),.DEN(CE_DEN)) ce(.clk(clk),.rst(reset),.run(run),.tick(pixel_ce));
 chip_pool_pkg::z80sed_i_t cpu_i;
 chip_pool_pkg::z80sed_o_t cpu_o, secondary_o;
 ram_pool_pkg::pram_i_t [6:0] pr_i;
 ram_pool_pkg::pram_o_t [6:0] pr_o;
 assign secondary_o.a=0; assign secondary_o.dout=0;
 assign secondary_o.m1_n=1; assign secondary_o.mreq_n=1; assign secondary_o.iorq_n=1;
 assign secondary_o.rd_n=1; assign secondary_o.wr_n=1; assign secondary_o.rfsh_n=1;
 assign cpu_addr=cpu_o.a;
 assign cpu_m1_n=cpu_o.m1_n;
 assign cpu_mreq_n=cpu_o.mreq_n;
 assign cpu_rd_n=cpu_o.rd_n;
 wire [15:0] prog_a,gfx_a,gfx_b;
 wire [7:0] lut_a,lut_b,wave_a;
 wire [4:0] pal_a;
 reg [7:0] prog[0:65535], gfx[0:65535], lut[0:255], palette[0:31], wave[0:255];
 reg [7:0] prog_q,gfx_a_q,gfx_b_q,lut_a_q,lut_b_q,pal_q,wave_q;
 always @(posedge clk) begin
   if(loading && load_addr < 18'h10000) prog[load_addr[15:0]]<=load_data;
   if(loading && load_addr >= 18'h10000 && load_addr < 18'h20000) gfx[load_addr[15:0]]<=load_data;
   if(loading && load_addr >= 18'h20000 && load_addr < 18'h20020) palette[load_addr[4:0]]<=load_data;
   if(loading && load_addr >= 18'h20020 && load_addr < 18'h20120) lut[8'(load_addr-18'h20020)]<=load_data;
   if(loading && load_addr >= 18'h20800 && load_addr < 18'h20900) wave[load_addr[7:0]]<=load_data;
   prog_q<=prog[prog_a];
   gfx_a_q<=gfx[loading ? load_addr[15:0] : gfx_a];
   gfx_b_q<=gfx[gfx_b];
   lut_a_q<=lut[loading ? 8'(load_addr-18'h20020) : lut_a];
   lut_b_q<=lut[lut_b];
   pal_q<=palette[pal_a];
   wave_q<=wave[wave_a];
 end
 t80sv_T80sed cpu(
  .RESET_n(run && cpu_i.reset_n),.CLK_n(clk),.CLKEN(run && cpu_i.ce),
  .WAIT_n(cpu_i.wait_n),.INT_n(cpu_i.int_n),.NMI_n(cpu_i.nmi_n),.BUSRQ_n(1'b1),
  .M1_n(cpu_o.m1_n),.MREQ_n(cpu_o.mreq_n),.IORQ_n(cpu_o.iorq_n),
  .RD_n(cpu_o.rd_n),.WR_n(cpu_o.wr_n),.RFSH_n(cpu_o.rfsh_n),
  .HALT_n(),.BUSAK_n(),.A(cpu_o.a),.DI(cpu_i.di),.DO(cpu_o.dout)
 );
 pacman_board board(
  .clk(clk),.reset(!run),.ce6(pixel_ce),.pause(pause),
  .variant(8'd0),.rom_dec(4'd0),.gfx_dec(4'd0),.wide_hblank(1'b0),
  .sdr_req(),.sdr_addr(),.sdr_data(8'd0),.sdr_busy(1'b0),
  .in0(in0),.in1(in1),.dsw1(dsw1),.dsw2(dsw2),.ioctl_addr({7'd0,load_addr}),
  .crt_flip(1'b0),.h_adj(4'sd0),.v_adj(4'sd0),
  .video_r(red),.video_g(green),.video_b(blue),.video_hs(hs),.video_vs(vs),
  .video_hblank(hblank),.video_vblank(vblank),.audio(audio),
  .pm_z80sed_0_i(cpu_i),.z80sed_0_o(cpu_o),.sch_z80sed_1_i(),.z80sed_1_o(secondary_o),
  .s26_s2650_0_i(),.s2650_0_o('0),.pm_ay_i(),.sch_ay_i(),.ay_o('0),
  .vv_sn76489_i(),.s26_sn76489_i(),.sn76489_o('0),
  .prog_a(prog_a),.prog_q(prog_q),.gfx_a_a(gfx_a),.gfx_a_q(gfx_a_q),
  .gfx_b_a(gfx_b),.gfx_b_q(gfx_b_q),.lut_a_a(lut_a),.lut_a_q(lut_a_q),
  .lut_b_a(lut_b),.lut_b_q(lut_b_q),.clk_a_a(),.clk_a_q(8'd0),.clk_b_a(),.clk_b_q(8'd0),
  .pal_a(pal_a),.pal_q(pal_q),.jrpal_a(),.jrlo_q(8'd0),.jrhi_q(8'd0),
  .wave_a(wave_a),.wave_q(wave_q),.sch_rom_a(),.sch_rom_d(8'd0),.pr_i(pr_i),.pr_o(pr_o)
 );
 pacman_work_ram_p003 #(.AW(12)) ram0(
  .clk(clk),.addr(pr_i[0].a_addr[11:0]),.d(pr_i[0].a_d),
  .we(run && pr_i[0].a_we),.q(pr_o[0].a_q));
 assign pr_o[0].b_q=8'd0; // Rodimus base board never consumes this port.

 pacman_local_ram_p001 #(.AW(12)) ram1(
  .clk(clk),.a_addr(pr_i[1].a_addr[11:0]),.a_d(pr_i[1].a_d),.a_we(run && pr_i[1].a_we),.a_q(pr_o[1].a_q),
  .b_addr(pr_i[1].b_addr[11:0]),.b_d(pr_i[1].b_d),.b_we(run && pr_i[1].b_we),.b_q(pr_o[1].b_q));
 pacman_local_ram_p001 #(.AW(8)) ram2(
  .clk(clk),.a_addr(pr_i[2].a_addr[7:0]),.a_d(pr_i[2].a_d),.a_we(run && pr_i[2].a_we),.a_q(pr_o[2].a_q),
  .b_addr(pr_i[2].b_addr[7:0]),.b_d(pr_i[2].b_d),.b_we(run && pr_i[2].b_we),.b_q(pr_o[2].b_q));
 pacman_local_ram_p001 #(.AW(4)) ram3(
  .clk(clk),.a_addr(pr_i[3].a_addr[3:0]),.a_d(pr_i[3].a_d),.a_we(run && pr_i[3].a_we),.a_q(pr_o[3].a_q),
  .b_addr(pr_i[3].b_addr[3:0]),.b_d(pr_i[3].b_d),.b_we(run && pr_i[3].b_we),.b_q(pr_o[3].b_q));
 pacman_local_ram_p001 #(.AW(4)) ram4(
  .clk(clk),.a_addr(pr_i[4].a_addr[3:0]),.a_d(pr_i[4].a_d),.a_we(run && pr_i[4].a_we),.a_q(pr_o[4].a_q),
  .b_addr(pr_i[4].b_addr[3:0]),.b_d(pr_i[4].b_d),.b_we(run && pr_i[4].b_we),.b_q(pr_o[4].b_q));
 pacman_local_ram_p001 #(.AW(4)) ram5(
  .clk(clk),.a_addr(pr_i[5].a_addr[3:0]),.a_d(pr_i[5].a_d),.a_we(run && pr_i[5].a_we),.a_q(pr_o[5].a_q),
  .b_addr(pr_i[5].b_addr[3:0]),.b_d(pr_i[5].b_d),.b_we(run && pr_i[5].b_we),.b_q(pr_o[5].b_q));
 pacman_local_ram_p001 #(.AW(10)) ram6(
  .clk(clk),.a_addr(pr_i[6].a_addr[9:0]),.a_d(pr_i[6].a_d),.a_we(run && pr_i[6].a_we),.a_q(pr_o[6].a_q),
  .b_addr(pr_i[6].b_addr[9:0]),.b_d(pr_i[6].b_d),.b_we(run && pr_i[6].b_we),.b_q(pr_o[6].b_q));
endmodule
// Same-clock byte RAM, one-cycle read, own-port write-through.
// Cross-port same-address writes are not assumed to be defined.
module pacman_local_ram_p001 #(parameter integer AW=8)(
 input wire clk, input wire [AW-1:0] a_addr,b_addr,
 input wire [7:0] a_d,b_d,input wire a_we,b_we,output reg [7:0] a_q,b_q
);
 reg [7:0] mem[0:(1<<AW)-1];
 integer k;
 initial for(k=0;k<(1<<AW);k=k+1) mem[k]=0;
 always @(posedge clk) begin
  if(a_we) mem[a_addr]<=a_d;
  if(b_we) mem[b_addr]<=b_d;
  a_q<=a_we?a_d:mem[a_addr];
  b_q<=b_we?b_d:mem[b_addr];
 end
endmodule

// Single-port synchronous work RAM. Preserve one-edge read and write-first behavior.
module pacman_work_ram_p003 #(parameter integer AW=12)(
 input wire clk,input wire [AW-1:0] addr,input wire [7:0] d,
 input wire we,output reg [7:0] q
);
 (* ramstyle = "M10K" *) reg [7:0] mem[0:(1<<AW)-1];
 integer k;
 initial for(k=0;k<(1<<AW);k=k+1) mem[k]=0;
 always @(posedge clk) begin
  if(we) begin mem[addr]<=d;q<=d;end
  else q<=mem[addr];
 end
endmodule
