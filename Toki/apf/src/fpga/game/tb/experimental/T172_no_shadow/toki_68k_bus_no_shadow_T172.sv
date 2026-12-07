// Copyright (c) 2026 BAZSET. Independently authored 68000 memory/IO map.
// Original TAD Toki behavioral map from pinned MAME seibu/toki.cpp.
// CAUTION: functional memory prototype only; not cycle-accurate PCB waitstates,
// sound device, video DMA, palette collision, or SDRAM ROM loader.
module toki_68k_bus_no_shadow_T172(
    input  wire        clk,
    input  wire        reset,
    input  wire [23:1] address,
    input  wire        bus_read,
    input  wire        bus_write,
    input  wire        write_pulse,
    input  wire [1:0]  byte_en, // bit1=68000 UDS, bit0=LDS
    input  wire [15:0] write_data,
    input  wire [15:0] rom_data,
    input  wire [15:0] dsw,
    input  wire [15:0] inputs,
    input  wire [15:0] system_inputs,
    input  wire [7:0]  sound_read_data,
    input  wire [14:0] video_ram_word,
    output reg  [15:0] video_ram_data,
    output reg  [15:0] read_data,
    output wire [18:1] rom_word_address,
    output wire [7:0]  sound_write_data,
    output wire        sound_write_strobe,
    output wire        tile_dma_write_strobe,
    output wire        sprite_dma_write_strobe,
    output wire [8:0]  bg_x,
    output wire [8:0]  bg_y,
    output wire [8:0]  fg_x,
    output wire [8:0]  fg_y,
    output wire        bg_opaque_base,
    output wire        flip_screen
);
    wire [23:0] a={address,1'b0};
    wire region_ram=(a>=24'h060000) && (a<=24'h06ffff);
    wire region_rom=(a<=24'h05ffff);
    wire region_sound=(a>=24'h080000) && (a<=24'h08000d);
    wire region_control=(a>=24'h0a0000) && (a<=24'h0a005f);
    // T172 isolated physical RAM candidate: no duplicate CPU work RAM.
    // The connected T150/T144 physical donor port0 owns all RAM data.
    // This placeholder video port is NOT a display pipeline; T119 supplies
    // actual native registered pixels in T153. Do not use for RBF video.
    wire write_commit=write_pulse && bus_write;
    always @(posedge clk) video_ram_data <= 16'h0000;
    always @* begin
        read_data=16'hffff;
        if (bus_read) begin
            if (region_rom) read_data=rom_data;
            else if (region_ram) read_data=16'hffff; // external RAM in T150 overrides
            else if (region_sound) read_data={8'hff,sound_read_data};
            else if (a==24'h0c0000) read_data=dsw;
            else if (a==24'h0c0002) read_data=inputs;
            else if (a==24'h0c0004) read_data=system_inputs;
        end
    end
    assign rom_word_address=address[18:1];
    assign sound_write_data=write_data[7:0];
    assign sound_write_strobe=write_commit && region_sound && byte_en[0];
    assign tile_dma_write_strobe=write_commit && (a==24'h0a0040);
    assign sprite_dma_write_strobe=write_commit && (a==24'h0a0048);
    toki_scroll_regs control(
        .clk(clk),.reset(reset),
        .wr(write_commit && region_control),
        .index(address[6:1]),.wr_data(write_data),.byte_en(byte_en),
        .bg_x(bg_x),.bg_y(bg_y),.fg_x(fg_x),.fg_y(fg_y),
        .bg_opaque_base(bg_opaque_base),.flip_screen(flip_screen));
endmodule
