// SPDX-License-Identifier: GPL-3.0-only
// BW-002 2x YM2149 register and tone engines at 1,000,000 Hz each.
// RTL vendor: Jose Tejada's JT49 GPL-3.0-or-later, commit
// 47301ed51374d6d41db4db846b7643fecf75e417 (donor Bongo).
// MAME 0.289: 800000-80001F chip0, 800200-80021F chip1; offset/2
// is PSG register number. Low byte wins on full-word writes.
// PSG0 A/B I/O are game DIP1/DIP2. Mono 0.5 + 0.5 mixing and OKI
// ROM samples require separate final audio scaling/parity tests.
module berlinwall_dual_ym2149 #(
  parameter integer CLK_SYS_HZ=47185920
)(
  input wire clk_sys, reset,
  input wire [23:0] cpu_byte_addr,
  input wire as_n, uds_n, lds_n, read_n,
  input wire [15:0] cpu_write_data,
  input wire [7:0] dip1, dip2,
  output wire selected,
  output wire [15:0] cpu_read_data,
  output wire cpu_write_pulse,
  output wire psg_ce_1mhz,
  output wire [10:0] psg_mono_unsigned,
  output wire [9:0] psg0_unsigned,
  output wire [9:0] psg1_unsigned
);
 wire cycle=!as_n && (!uds_n || !lds_n);
 wire chip0=cycle && cpu_byte_addr>=24'h800000 && cpu_byte_addr<=24'h80001e;
 wire chip1=cycle && cpu_byte_addr>=24'h800200 && cpu_byte_addr<=24'h80021e;
 assign selected=chip0||chip1;
 reg held=0;
 assign cpu_write_pulse=selected && !read_n && !held;
 always @(posedge clk_sys) begin
   if(reset || as_n || (uds_n&&lds_n))held<=0;
   else if(selected) held<=1;
 end
 wire [7:0] din = !lds_n ? cpu_write_data[7:0] : cpu_write_data[15:8];
 wire [3:0] reg_addr=cpu_byte_addr[4:1];
 wire ce2_unused;
 berlinwall_cpu_phase_nco #(.CLK_SYS_HZ(CLK_SYS_HZ), .M68K_HZ(1000000))
   u_psg_1mhz_clock_enable(.clk_sys(clk_sys),.reset(reset),
      .step_enable(1'b1),.cpu_phi1(psg_ce_1mhz),.cpu_phi2(ce2_unused));
 wire [7:0] dout0,dout1;
 wire [7:0] a0,b0,c0,a1,b1,c1;
 wire s0,s1;
 jt49 u_psg0 (
  .rst_n(!reset),.clk(clk_sys),.clk_en(psg_ce_1mhz),
  .addr(reg_addr),.cs_n(!chip0),.wr_n(!(cpu_write_pulse && chip0)),.din(din),.sel(1'b1),
  .dout(dout0),.sound(psg0_unsigned),.A(a0),.B(b0),.C(c0),.sample(s0),
  .IOA_in(dip1),.IOA_out(),.IOA_oe(),
  .IOB_in(dip2),.IOB_out(),.IOB_oe());
 jt49 u_psg1 (
  .rst_n(!reset),.clk(clk_sys),.clk_en(psg_ce_1mhz),
  .addr(reg_addr),.cs_n(!chip1),.wr_n(!(cpu_write_pulse && chip1)),.din(din),.sel(1'b1),
  .dout(dout1),.sound(psg1_unsigned),.A(a1),.B(b1),.C(c1),.sample(s1),
  .IOA_in(8'hff),.IOA_out(),.IOA_oe(),
  .IOB_in(8'hff),.IOB_out(),.IOB_oe());
 assign cpu_read_data={8'h00,(chip0 ? dout0 : dout1)};
 assign psg_mono_unsigned={1'b0,psg0_unsigned}+{1'b0,psg1_unsigned};
endmodule
