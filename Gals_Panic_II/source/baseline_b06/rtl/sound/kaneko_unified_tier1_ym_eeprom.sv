// Original Kaneko16 Tier1 YM2149 / serial EEPROM signal path.
// Reuses exact B07 jt49 and Kaneko EEPROM HDL; no fake YM register readbacks.
// EEPROM SRAM belongs to host backup index2 and is NOT erased on system reset.
module kaneko_unified_tier1_ym_eeprom(
 input wire clk,reset_cpu,reset_por,active,
 input wire ym0_we,ym1_we,
 input wire [3:0] ym_addr,
 input wire [7:0] ym_din,
 input wire eeprom_we,
 input wire [7:0] eeprom_din,
 output wire [7:0] ym0_q,ym1_q,
 output wire [9:0] ym0_sound,ym1_sound,
 output wire [2:0] bank,
 input wire [5:0] bk_addr,
 input wire [15:0] bk_din,
 input wire bk_we,
 output wire [15:0] bk_q,
 output wire bk_dirty,
 input wire bk_dirty_clr
);
 reg [4:0] ym_div=0;
 always @(posedge clk) ym_div <= ym_div==5'd23 ? 5'd0 : ym_div+1'b1;
 wire ym_cen=(ym_div==5'd0);
 wire [7:0] ym0_iob,ym1_iob;
 wire eeprom_do;
 reg [7:0] eeprom_ctl=0;
 always @(posedge clk)
  if(reset_cpu || !active)eeprom_ctl<=8'd0;
  else if(eeprom_we)eeprom_ctl<=eeprom_din;
 jt49 u_ym0(
  .rst_n(~(reset_cpu||!active)),.clk(clk),.clk_en(ym_cen),
  .addr(ym_addr),.cs_n(~(active&&ym0_we)),
  .wr_n(~(active&&ym0_we)),.din(ym_din),.sel(1'b1),
  .dout(ym0_q),.sound(ym0_sound),
  .A(),.B(),.C(),.sample(),
  .IOA_in(8'hff),.IOA_out(),.IOA_oe(),
  .IOB_in(8'hff),.IOB_out(ym0_iob),.IOB_oe());
 jt49 u_ym1(
  .rst_n(~(reset_cpu||!active)),.clk(clk),.clk_en(ym_cen),
  .addr(ym_addr),.cs_n(~(active&&ym1_we)),
  .wr_n(~(active&&ym1_we)),.din(ym_din),.sel(1'b1),
  .dout(ym1_q),.sound(ym1_sound),
  .A(),.B(),.C(),.sample(),
  .IOA_in({7'd0,eeprom_do}),.IOA_out(),.IOA_oe(),
  .IOB_in(8'hff),.IOB_out(ym1_iob),.IOB_oe());
 assign bank=ym0_iob[2:0];
 kaneko_eeprom93c46 u_tier_eeprom(
  .clk(clk),.rst(reset_por),
  .cs(|ym1_iob),.sk(eeprom_ctl[0]),.di(eeprom_ctl[1]),.do_out(eeprom_do),
  .bk_addr(bk_addr),.bk_din(bk_din),.bk_we(bk_we),
  .bk_q(bk_q),.dirty(bk_dirty),.dirty_clr(bk_dirty_clr),
  .dbg_state(),.dbg_busy(),.dbg_wen(),.dbg_cmd(),.dbg_cmd_valid());
endmodule
