//============================================================================
// Ikki main Z80 — MAME ikki_state::main_map
//============================================================================
module ikki_main
(
	input [1:0] profile,
	input         clk,
	input         reset,
	input         ce_cpu,
	input         pause,

	input         irq_n,
	input         irq_source,   // 0 = vblank (scanline 240), 1 = mid (120)
	output        m1_n,
	output        iorq_n,

	input   [7:0] rom_q,
	output [15:0] rom_addr,

	output [10:0] shared_addr,
	output  [7:0] shared_din,
	input   [7:0] shared_dout,
	output        shared_we,
	output        shared_req,

	output [10:0] vram_addr,
	output  [7:0] vram_din,
	input   [7:0] vram_dout,
	output        vram_we,
	output [10:0] sprite_addr,
	output [7:0] sprite_din,
	input [7:0] sprite_dout,
	output sprite_we,
	output prot_wr,prot_rd,
	output [7:0] prot_din,
	input [7:0] prot_dout,
	output reg [2:0] scroll_ctrl,

	input   [7:0] dsw1,
	input   [7:0] dsw2,
	input   [7:0] system,
	input   [7:0] p1,
	input   [7:0] p2,

	output reg    flipscreen,
	output reg [7:0] scroll_y,
	output reg [7:0] scroll_x,
	output reg [1:0] coin_cnt
);

wire reset_n = ~reset;
wire cpu_ena = ce_cpu & ~pause;

wire [15:0] cpu_addr;
wire  [7:0] cpu_dout;
wire  [7:0] cpu_din;
wire        mreq_n, rd_n, wr_n, rfsh_n;
wire        m1_n_w, iorq_n_w;

assign m1_n   = m1_n_w;
assign iorq_n = iorq_n_w;

T80se #(.Mode(0), .T2Write(1), .IOWait(0)) cpu
(
	.RESET_n(reset_n),
	.CLK_n(clk),
	.CLKEN(cpu_ena),
	.WAIT_n(1'b1),
	.INT_n(irq_n),
	.NMI_n(1'b1),
	.BUSRQ_n(1'b1),
	.M1_n(m1_n_w),
	.MREQ_n(mreq_n),
	.IORQ_n(iorq_n_w),
	.RD_n(rd_n),
	.WR_n(wr_n),
	.RFSH_n(rfsh_n),
	.HALT_n(),
	.BUSAK_n(),
	.A(cpu_addr),
	.DI(cpu_din),
	.DO(cpu_dout)
);

wire cpu_rd = ~mreq_n & ~rd_n & rfsh_n;
wire cpu_wr = ~mreq_n & ~wr_n & cpu_ena;

assign rom_addr = cpu_addr;

// Work RAM C000-C7FF
(* ramstyle = "M10K" *) reg [7:0] work_ram [0:2047];
reg [7:0] work_q;
wire [2:0] bank; wire [3:0] io_offset,io_read,io_write;
family_decode select_bank(profile,1'b0,cpu_addr,bank,io_offset);
family_io select_io(profile,1'b0,cpu_addr,io_read,io_write);
wire work_cs = bank==2; // C000-C7FF

always @(posedge clk) begin
	if (cpu_wr & work_cs)
		work_ram[cpu_addr[10:0]] <= cpu_dout;
	work_q <= work_ram[cpu_addr[10:0]];
end

// Shared C800-CFFF
wire shared_cs = bank==3;
assign shared_addr = cpu_addr[10:0];
assign shared_din  = cpu_dout;
assign shared_we   = cpu_wr & shared_cs;
assign shared_req  = shared_cs & ~mreq_n & rfsh_n & (~rd_n | ~wr_n);

// VRAM D000-D7FF
wire vram_cs = bank==4;
assign vram_addr = cpu_addr[10:0];
assign vram_din  = cpu_dout;
assign vram_we   = cpu_wr & vram_cs;

// I/O / control
wire io_cs=bank==6;
wire sprite_cs=bank==5;
assign sprite_addr=cpu_addr[10:0];assign sprite_din=cpu_dout;assign sprite_we=cpu_wr&&sprite_cs;
wire pw=~mreq_n&~wr_n&&(io_write==5)&&!pause;
wire pr=~mreq_n&~rd_n&&(io_read==8)&&!pause;
reg pw_d=0,pr_d=0;
always @(posedge clk)if(reset)begin pw_d<=0;pr_d<=0;end else begin pw_d<=pw;pr_d<=pr;end
assign prot_wr=pw&&!pw_d;assign prot_rd=pr&&!pr_d;assign prot_din=cpu_dout;

always @(posedge clk) begin
	if (reset) begin
		flipscreen <= 1'b0;
		scroll_y   <= 8'd0;
		scroll_x   <= 8'd0;
		coin_cnt   <= 2'b00;
		scroll_ctrl<=0;
	end else if (cpu_wr & io_cs) begin
		case (io_write)
			1: begin flipscreen<=profile==0?cpu_dout[2]:profile==1?cpu_dout[0]:cpu_dout[3]; if(profile>=2)scroll_ctrl<=cpu_dout[7:5];end
			2: coin_cnt<=cpu_dout[1:0];
			3: scroll_y<=cpu_dout;
			4: scroll_x<=cpu_dout;
			default: ;
		endcase
	end
end

reg [7:0] cpu_din_r;
always @(*) begin
	cpu_din_r = 8'hFF;
	if (bank==1)
		cpu_din_r = rom_q;
	else if (work_cs)
		cpu_din_r = work_q;
	else if (shared_cs)
		cpu_din_r = shared_dout;
	else if (vram_cs)
		cpu_din_r = vram_dout;
	else if(sprite_cs)cpu_din_r=sprite_dout;
	else if(io_cs)begin
		case(io_read)
			1:cpu_din_r=dsw1;
			2:cpu_din_r=dsw2;
			3:cpu_din_r=system;
			4:cpu_din_r=p1;
			5:cpu_din_r=p2;
			6:cpu_din_r=profile==0?{6'b0,irq_source,1'b0}:{7'b0,irq_source};
			7:cpu_din_r=0;
			8:cpu_din_r=prot_dout;
			default: cpu_din_r = 8'hFF;
		endcase
	end
end
assign cpu_din = cpu_din_r;

wire _unused = cpu_rd;

endmodule
