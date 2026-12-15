// KH Video Diamond Run Z80 sound-memory mapper, not a full Z80/YM2203 system.
// Pinned MAME gng.cpp commit 7e7a99fd7b5a725a5c60ebc632c166cc2c655335.
// Standalone source-only component: caller handles Z80 MREQ/RFSH, RAM and YM chip.
// MAME gng_state::sound_map() maps YM2203 addresses as WRITE-ONLY.
module diamrun_sound_map (
    input  wire        bus_valid,
    input  wire        bus_write,
    input  wire        accept,
    input  wire [15:0] z80_addr,
    input  wire [7:0]  rom_data,
    input  wire [7:0]  ram_data,
    input  wire [7:0]  sound_latch,
    output reg  [7:0]  z80_rdata,
    output wire [14:0] rom_addr,
    output wire [10:0] ram_addr,
    output wire        rom_read,
    output wire        ram_read,
    output wire        ram_write,
    output wire        latch_read,
    output wire        ym0_write,
    output wire        ym1_write,
    output wire        ym_reg_addr,
    output wire        unhandled_read
);
    wire rd = bus_valid && !bus_write;
    wire wr = bus_valid && bus_write && accept;
    wire rom_cs = z80_addr <= 16'h7fff;
    wire ram_cs = z80_addr >= 16'hc000 && z80_addr <= 16'hc7ff;
    assign rom_addr = z80_addr[14:0];
    assign ram_addr = z80_addr[10:0];
    assign rom_read = rd && rom_cs;
    assign ram_read = rd && ram_cs;
    assign ram_write = wr && ram_cs;
    assign latch_read = rd && (z80_addr == 16'hc800);
    assign ym0_write = wr && (z80_addr == 16'he000 || z80_addr == 16'he001);
    assign ym1_write = wr && (z80_addr == 16'he002 || z80_addr == 16'he003);
    assign ym_reg_addr = z80_addr[0];
    assign unhandled_read = rd && !rom_read && !ram_read && !latch_read;
    always_comb begin
        z80_rdata = 8'hff; // provisional MAME unmapped value; physical bus unknown
        if (z80_addr <= 16'h7fff)
            z80_rdata = rom_data;
        else if (z80_addr >= 16'hc000 && z80_addr <= 16'hc7ff)
            z80_rdata = ram_data;
        else if (z80_addr == 16'hc800)
            z80_rdata = sound_latch;
    end
endmodule
