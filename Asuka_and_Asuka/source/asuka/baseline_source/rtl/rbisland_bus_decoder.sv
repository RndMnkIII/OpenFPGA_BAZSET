
`include "game_config.svh"

module rbisland_bus_decoder #(
	parameter int GAME_ID = `GAME_RAINBOW
)
(
	input             clk,
	input             reset,

	input      [23:1] cpu_a,
	input             cpu_as_n,
	input             cpu_rw,        // 1 = read, 0 = write
	input             cpu_uds_n,
	input             cpu_lds_n,
	output reg        cpu_dtack_n,

	output reg        dbg_unmapped,
	output reg  [7:0] dbg_unmapped_addr,

	input      [15:0] cpu_dout,      // data from CPU (writes)
	output reg [15:0] cpu_din,       // data to CPU (reads)

	output            rom_cs,
	input      [15:0] rom_dout,
	input             rom_ready,     // asserted when rom_dout is valid

	output            work_ram_cs,
	output            work_ram_we,
	input      [15:0] work_ram_dout,

	output            ext_ram_cs,
	output            ext_ram_we,
	input      [15:0] ext_ram_dout,

	output            palette_cs,
	output            palette_we,
	input      [15:0] palette_dout,

	output            tilemap_cs,     // 0xC00000-0xC0FFFF
	output            tilemap_we,
	input      [15:0] tilemap_dout,
	output            yscroll_cs,     // 0xC20000-0xC20003 (mirrored A1)
	output            xscroll_cs,     // 0xC40000-0xC40003 (mirrored A1)
	output            vcu_ctrl_cs,    // 0xC50000-0xC50003 (mirrored A1)

	output            sprite_ram_cs,  // 0xD00000-0xD03FFF
	output            sprite_ram_we,
	input      [15:0] sprite_ram_dout,
	output            sprite_ctrl_cs, // 0x3A0000-0x3A0001

	output            dswa_cs,        // 0x390000-0x390003 (mirrored A1)
	input      [15:0] dswa_din,
	output            dswb_cs,        // 0x3B0000-0x3B0003 (mirrored A1)
	input      [15:0] dswb_din,

	output            watchdog_cs,    // 0x3C0000-0x3C0003 (mirrored A1)

	output            ciu_port_cs,    // 0x3E0000-0x3E0001, LDS byte write only
	output            ciu_comm_cs,    // 0x3E0002-0x3E0003, LDS byte r/w
	output            ciu_wr,         // write-cycle level, qualified by LDS_n already
	output            ciu_rd,         // read-cycle level, qualified by LDS_n already
	input       [7:0] ciu_comm_din,

	output            cchip_mem_cs,   // 0x800000-0x8007FF, LDS byte only
	output            cchip_asic_cs,  // 0x800800-0x800FFF, LDS byte only
	output            cchip_wr,       // write strobe, qualified by LDS_n already
	input       [7:0] cchip_din
);

wire bus_active = ~cpu_as_n;

localparam [23:0] ROM_BASE        = `CFG_ROM_BASE(GAME_ID);
localparam [23:0] WORK_RAM_BASE   = `CFG_WORK_RAM_BASE(GAME_ID);
localparam [23:0] PALETTE_BASE    = `CFG_PALETTE_BASE(GAME_ID);
localparam [23:0] EXT_RAM_BASE    = `CFG_EXT_RAM_BASE(GAME_ID);
localparam [23:0] EXT_RAM_TOP     = `CFG_EXT_RAM_TOP(GAME_ID);
localparam [23:0] DSWA_BASE       = `CFG_DSWA_BASE(GAME_ID);
localparam [23:0] SPRCTRL_BASE    = `CFG_SPRCTRL_BASE(GAME_ID);
localparam [23:0] DSWB_BASE       = `CFG_DSWB_BASE(GAME_ID);
localparam [23:0] WATCHDOG_BASE   = `CFG_WATCHDOG_BASE(GAME_ID);
localparam [23:0] CIU_BASE        = `CFG_CIU_BASE(GAME_ID);
localparam [23:0] CCHIP_MEM_BASE  = `CFG_CCHIP_MEM_BASE(GAME_ID);
localparam [23:0] CCHIP_ASIC_BASE = `CFG_CCHIP_ASIC_BASE(GAME_ID);
localparam [23:0] TILEMAP_BASE    = `CFG_TILEMAP_BASE(GAME_ID);
localparam [23:0] YSCROLL_BASE    = `CFG_YSCROLL_BASE(GAME_ID);
localparam [23:0] XSCROLL_BASE    = `CFG_XSCROLL_BASE(GAME_ID);
localparam [23:0] VCUCTRL_BASE    = `CFG_VCUCTRL_BASE(GAME_ID);
localparam [23:0] SPRITERAM_BASE  = `CFG_SPRITERAM_BASE(GAME_ID);

wire sel_rom      = bus_active && (cpu_a[23:19] == ROM_BASE[23:19]);                            // 512KB
wire sel_work_ram = bus_active && (cpu_a[23:14] == WORK_RAM_BASE[23:14]);                       // 16KB
wire sel_palette  = bus_active && (cpu_a[23:12] == PALETTE_BASE[23:12]);                        // 4KB
wire sel_ext_ram  = bus_active && (cpu_a[23:1]  >= EXT_RAM_BASE[23:1]) &&
                                   (cpu_a[23:1]  <= (EXT_RAM_TOP[23:1] - 23'd0));                // 12KB
wire sel_dswa     = bus_active && (cpu_a[23:2]  == DSWA_BASE[23:2]);
wire sel_sprctrl  = bus_active && (cpu_a[23:1]  == SPRCTRL_BASE[23:1]);
wire sel_dswb     = bus_active && (cpu_a[23:2]  == DSWB_BASE[23:2]);
wire sel_watchdog = bus_active && (cpu_a[23:2]  == WATCHDOG_BASE[23:2]);
wire sel_ciu_grp  = bus_active && (cpu_a[23:2]  == CIU_BASE[23:2]);
wire sel_cchip_mem  = bus_active && (cpu_a[23:11] == CCHIP_MEM_BASE[23:11]);                    // 2KB
wire sel_cchip_asic = bus_active && (cpu_a[23:11] == CCHIP_ASIC_BASE[23:11]);                   // 2KB
wire sel_tilemap  = bus_active && (cpu_a[23:16] == TILEMAP_BASE[23:16]);                        // 64KB
wire sel_yscroll  = bus_active && (cpu_a[23:2]  == YSCROLL_BASE[23:2]);
wire sel_xscroll  = bus_active && (cpu_a[23:2]  == XSCROLL_BASE[23:2]);
wire sel_vcuctrl  = bus_active && (cpu_a[23:2]  == VCUCTRL_BASE[23:2]);
wire sel_spriteram= bus_active && (cpu_a[23:14] == SPRITERAM_BASE[23:14]);                      // 16KB

wire sel_ciu_port = sel_ciu_grp && (cpu_a[1] == 1'b0);
wire sel_ciu_comm = sel_ciu_grp && (cpu_a[1] == 1'b1);

assign rom_cs        = sel_rom;
assign work_ram_cs   = sel_work_ram;
assign palette_cs    = sel_palette;
assign ext_ram_cs    = sel_ext_ram;
assign tilemap_cs    = sel_tilemap;
assign sprite_ram_cs = sel_spriteram;
assign sprite_ctrl_cs= sel_sprctrl;
assign dswa_cs        = sel_dswa;
assign dswb_cs        = sel_dswb;
assign watchdog_cs    = sel_watchdog;
assign yscroll_cs     = sel_yscroll;
assign xscroll_cs     = sel_xscroll;
assign vcu_ctrl_cs    = sel_vcuctrl;
assign ciu_port_cs    = sel_ciu_port;
assign ciu_comm_cs    = sel_ciu_comm;
assign cchip_mem_cs   = sel_cchip_mem;
assign cchip_asic_cs  = sel_cchip_asic;

wire wr_cycle = bus_active && !cpu_rw;

assign work_ram_we = wr_cycle && sel_work_ram;
assign ext_ram_we  = wr_cycle && sel_ext_ram;
assign palette_we  = wr_cycle && sel_palette;
assign tilemap_we  = wr_cycle && sel_tilemap;
assign sprite_ram_we = wr_cycle && sel_spriteram;

assign cchip_wr = wr_cycle && !cpu_lds_n && (sel_cchip_mem || sel_cchip_asic);
assign ciu_wr   = wr_cycle && !cpu_lds_n && (sel_ciu_port  || sel_ciu_comm);
assign ciu_rd   = bus_active && cpu_rw && !cpu_lds_n && sel_ciu_comm;

always_comb begin
	cpu_din = 16'h0000;
	if (sel_rom)          cpu_din = rom_dout;
	else if (sel_work_ram) cpu_din = work_ram_dout;
	else if (sel_palette)  cpu_din = palette_dout;
	else if (sel_ext_ram)  cpu_din = ext_ram_dout;
	else if (sel_dswa)     cpu_din = dswa_din;
	else if (sel_dswb)     cpu_din = dswb_din;
	else if (sel_tilemap)  cpu_din = tilemap_dout;
	else if (sel_spriteram) cpu_din = sprite_ram_dout;
	else if (sel_ciu_comm) cpu_din = {8'h00, ciu_comm_din};
	else if (sel_cchip_mem || sel_cchip_asic) cpu_din = {8'h00, cchip_din};
end

reg as_n_d;
always @(posedge clk) as_n_d <= cpu_as_n;

wire any_internal_sel = sel_work_ram | sel_palette | sel_ext_ram | sel_dswa | sel_sprctrl |
                         sel_dswb | sel_watchdog | sel_ciu_port | sel_ciu_comm |
                         sel_cchip_mem | sel_cchip_asic | sel_tilemap | sel_yscroll |
                         sel_xscroll | sel_vcuctrl | sel_spriteram;

always @(posedge clk) begin
	if (reset) begin
		cpu_dtack_n <= 1'b1;
	end else begin
		if (cpu_as_n) begin
			cpu_dtack_n <= 1'b1;                                   // idle: no cycle in progress
		end else if (sel_rom) begin
			cpu_dtack_n <= ~rom_ready;                             // wait for SDRAM/BRAM data valid
		end else begin
			cpu_dtack_n <= as_n_d;
		end
	end
end

wire unmapped_sel = bus_active && !sel_rom && !any_internal_sel;

always @(posedge clk) begin
	if (reset) begin
		dbg_unmapped      <= 1'b0;
		dbg_unmapped_addr <= 8'd0;
	end else if (unmapped_sel && !dbg_unmapped) begin
		dbg_unmapped      <= 1'b1;
		dbg_unmapped_addr <= cpu_a[23:16];   // region byte
	end
end

endmodule
