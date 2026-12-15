
module ma216_board(
  input clk,
  input clk_sys,
  input reset,

  input [5:0] IP2720,

  output [15:0] audio_votrax,
  output [15:0] audio_dac,

  input rom_init,
  input [17:0] rom_init_address,
  input [7:0] rom_init_data
);

wire [15:0] AB;
wire [7:0] DBo;
wire WE, irq, U14_AR;
wire [7:0] U4_O, U5_dout, U6_dout;
wire [7:0] U15_D_O;
wire U10B;
wire [15:0] SC01_audio;

reg [7:0] SB1, U11_18, U7_8;

reg [1:0] inflection_reg;
reg stb;

reg [7:0] DBi;
reg [7:0] rom_hold=0;
always @(negedge clk_sys) rom_hold <= U5_dout | U6_dout;

assign audio_votrax = SC01_audio;
assign audio_dac = {~U7_8[7], U7_8[6:0], 8'h00};

always @(posedge clk)
  if (reset) DBi <= 8'h00;
  else DBi <= ~U4_O[0] ? U15_D_O : rom_hold;

cpu6502 U3(
  .clk(clk),
  .reset(reset),
  .AB(AB),
  .DI(DBi),
  .DO(DBo),
  .WE(WE),
  .IRQ(~irq),
  .NMI(U14_AR), // NMI reacts to rising edges on this core
  .RDY(1'b1)
);

x74138 U4(
  .G1(1'b1),
  .G2A(1'b0),
  .G2B(1'b0),
  .A(AB[14:12]),
  .O(U4_O)
);

dpram #(.addr_width(12),.data_width(8)) U5 (
  .clk(clk_sys),
  .addr(AB[11:0]),
  .dout(U5_dout),
  // Krull's first 4-KiB sound ROM is mapped at 0x6000-0x6fff.
  .ce(U4_O[6]),
  .oe(1'b0),
  .we(rom_init && rom_init_address >= 18'h1C000 && rom_init_address < 18'h1D000),
  .waddr(rom_init_address - 18'h1C000),
  .wdata(rom_init_data)
);

dpram #(.addr_width(12),.data_width(8)) U6 (
  .clk(clk_sys),
  .addr(AB[11:0]),
  .dout(U6_dout),
  // Krull's second 4-KiB sound ROM is mapped at 0x7000-0x7fff.
  .ce(U4_O[7]),
  .oe(1'b0),
  .we(rom_init && rom_init_address >= 18'h1D000 && rom_init_address < 18'h1E000),
  .waddr(rom_init_address - 18'h1D000),
  .wdata(rom_init_data)
);

// U7 U8 - latches for volume DAC
always @(posedge clk)
  if (reset) begin
    SB1  <= 8'h00;
    U7_8 <= 8'h00;
  end
  else if (~U4_O[1]) U7_8 <= DBo;

// U11 U18 - latches for DAC (for SC01A)
always @(posedge clk)
  if (reset) U11_18 <= 8'h00;
  else if (~U4_O[3]) U11_18 <= DBo;

// U9 latch for inflection
always @(posedge clk)
  if (reset) inflection_reg <= 2'b00;
	 else if (~U4_O[2]) inflection_reg <= DBo[7:6];

always @(posedge clk)
  if (reset) stb <= 1'b0;
  else stb <= ~U4_O[2] & WE;

VotraxSound #(.CLK_HZ(50_000_000)) U14(

    .clk(clk_sys),
    .reset_n(~reset),
    .phoneme(~DBo[5:0]),
    .inflection(inflection_reg),
    .stb(stb),
    .ar(U14_AR),
    .clk_dac(U11_18),
    
	 .audio_out(SC01_audio),
	 .audio_valid()
);

riot U15(
  .PHI2(clk),
  .RES_N(~reset),
  .CS1(~U4_O[0]),
  .CS2_N(U4_O[0]),
  .RS_N(AB[9]),
  .R_W(~WE),
  .A(AB[6:0]),
  .D_I(DBo),
  .D_O(U15_D_O),
  .PA_I({ ~&IP2720[3:0], 1'b0, ~IP2720 }),
  .PA_O(),
  .DDRA_O(),
  .PB_I({ ~U14_AR, 1'b1, ~SB1[5:0] }),
  .PB_O(),
  .DDRB_O(),
  .IRQ_N(irq)
);

endmodule

