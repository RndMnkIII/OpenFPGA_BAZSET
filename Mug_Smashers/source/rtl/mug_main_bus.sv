// Standalone board address decode; byte addresses as captured on a 68000 bus.
// Reference: MAME mugsmash.cpp, BSD-3-Clause, blob 1470ccf9ea7d1705f2a5aa6e2e16385554bff8fb.
// No game code/assets. This combinational module does not generate DTACK.
// All selects are qualified by AS, at least one data strobe and non-IACK.
// Integrator must hold read data/DTACK until the CPU completes the cycle.
module mug_main_bus (
    input  logic [23:0] byte_addr,
    input  logic        as_n,
    input  logic        uds_n,
    input  logic        lds_n,
    input  logic        rw,
    input  logic        iack,
    output logic        rom_cs,
    output logic [1:0]  tile_cs,
    output logic        video_regs_cs,
    output logic        palette_cs,
    output logic        control_regs_cs,
    output logic        input_cs,
    output logic        work_ram_cs,
    output logic        sprite_ram_cs,
    output logic        mapped,
    output logic [1:0]  write_byte_en,
    output logic [1:0]  reg_index,
    output logic        sound_cmd_wr
);
    logic data_cycle;

    always_comb begin
        data_cycle       = !as_n && (!uds_n || !lds_n) && !iack;
        rom_cs           = 1'b0;
        tile_cs          = 2'b00;
        video_regs_cs    = 1'b0;
        palette_cs       = 1'b0;
        control_regs_cs  = 1'b0;
        input_cs         = 1'b0;
        work_ram_cs      = 1'b0;
        sprite_ram_cs    = 1'b0;
        mapped           = 1'b0;
        write_byte_en    = 2'b00;
        reg_index        = byte_addr[2:1];
        sound_cmd_wr     = 1'b0;

        if (data_cycle) begin
            // Exact bounded comparisons avoid mirroring unused address space.
            rom_cs          = rw && (byte_addr <= 24'h07ffff);
            tile_cs[0]      = (byte_addr[23:12] == 12'h080);
            tile_cs[1]      = (byte_addr[23:12] == 12'h082);
            video_regs_cs   = !rw && (byte_addr[23:3] == 21'h18000);
            palette_cs      = (byte_addr >= 24'h100000 && byte_addr <= 24'h1005ff);
            control_regs_cs = !rw && (byte_addr[23:3] == 21'h28000);
            input_cs        = rw && (byte_addr[23:3] == 21'h30000);
            work_ram_cs     = (byte_addr[23:16] == 8'h1c);
            sprite_ram_cs   = (byte_addr[23:14] == 10'h080);
            mapped          = rom_cs || (|tile_cs) || video_regs_cs ||
                              palette_cs || control_regs_cs || input_cs ||
                              work_ram_cs || sprite_ram_cs;
            if (!rw && mapped)
                write_byte_en = {!uds_n, !lds_n};
            // Active-low LDS selects the wired low byte of the command latch.
            // Convert this level to one write pulse per accepted transaction.
            sound_cmd_wr = control_regs_cs && (reg_index == 2'd1) && !lds_n;
        end
    end
endmodule
