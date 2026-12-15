
module rbisland_cchip
(
	input        clk_sys,     // 48.000 MHz system clock
	input        reset,

	input        mem_cs,       // 0x800000-0x8007FF
	input        asic_cs,      // 0x800800-0x800FFF
	input        wr,           // write strobe, already LDS-qualified
	input  [9:0] addr,         // cpu_a[10:1] at the call site, local offset within whichever window
	input  [7:0] din,
	output [7:0] dout,

	input        ext_irq,      // raw vblank in (pulse or level, any width -- see jttc0030cmd.v)

	input        ioctl_download,
	input        ioctl_wr,
	input [24:0] ioctl_addr,
	input  [7:0] ioctl_dout,
	input  [7:0] ioctl_index,
	input        dl_en,
	input [24:0] dl_addr,

	input        service,
	input  [1:0] cab_1p,        // player 1/2 start
	input  [1:0] coin,
	input        tilt,
	input  [5:0] joystick1,

	input        pause
);

reg [1:0] div_cnt = 2'd0;
always @(posedge clk_sys) begin
	div_cnt <= div_cnt + 2'd1;
end
wire cen12 = (div_cnt == 2'd0) & ~pause;

wire        cs   = mem_cs | asic_cs;
wire [10:0] addr11 = {asic_cs, addr};

wire [11:0] mrom_addr;
wire [7:0]  mrom_data;
wire [12:0] eprom_addr;
wire [7:0]  eprom_data;

reg [7:0] mask_rom [0:4095];
reg [7:0] eprom     [0:8191];

always @(posedge clk_sys) begin
	if (dl_en && ioctl_wr) begin
		if (dl_addr < 25'h1000)
			mask_rom[dl_addr[11:0]] <= ioctl_dout;
		else if (dl_addr < 25'h3000)
			eprom[dl_addr[24:0] - 25'h1000] <= ioctl_dout;
	end
end
reg [7:0] mrom_data_r, eprom_data_r;
always @(posedge clk_sys) begin
	mrom_data_r  <= mask_rom[mrom_addr];
	eprom_data_r <= eprom[eprom_addr];
end
assign mrom_data  = mrom_data_r;
assign eprom_data = eprom_data_r;

reg [7:0] cc_pa, cc_pb, cc_pc;
always @(posedge clk_sys) begin
	cc_pa <= {service, cab_1p[0], cab_1p[1], 5'h1f};
	cc_pb <= {6'h3f, ~coin[1:0]};
	cc_pc <= {joystick1[5], joystick1[4], joystick1[0], joystick1[1], 3'b111, tilt};
end

jttc0030cmd u_cchip
(
	.rst (reset),
	.clk (clk_sys),
	.cen (cen12),

	.cs   (cs),
	.addr (addr11),
	.din  (din),
	.dout (dout),
	.rnw  (~wr),
	.dtack_n (),

	.int1  (ext_irq),
	.nmi_n (1'b1),

	.pa_in (cc_pa), .pb_in (cc_pb), .pc_in (cc_pc),
	.pa_out (), .pb_out (), .pc_out (),

	.an (8'hff),

	.mrom_addr  (mrom_addr),
	.mrom_data  (mrom_data),
	.eprom_addr (eprom_addr),
	.eprom_data (eprom_data),

	.dbg_pc    (),
	.dbg_fetch ()
);

endmodule
