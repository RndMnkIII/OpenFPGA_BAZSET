// Copyright (c) 2026 BAZSET. Independent source-only Toki World Z80 map.
// Behaviour checked against pinned original toki.cpp Seibu sound Z80 map.
// 0000-1FFF encrypted 8.m3 instruction M1 vs data, 2000-27FF RAM,
// 4000-401B sound bridge/FM/coin control, 6000 OKI, 8000-FFFF banked 7.m7.
// This block is only a combinational memory/control decoder + 2KiB
// internal sound work RAM. It is NOT a Z80, digital audio synthesizer,
// analog audio mixer, timing-accurate SEI80BU or complete MiSTer bus.
//
// Read request and write request are mutually exclusive, asserted for
// the duration of the owning Z80 bus transaction. Upstream must ensure
// control strobes are issued ONCE per transaction, not once per clock.
module toki_seibu_sound_memory_map_T985(
    input wire toki_step_en,
    input  wire        clk_sys,
    input  wire [15:0] z80_address,
    input  wire        z80_read,
    input  wire        z80_write,
    input  wire        z80_m1_opcode,
    input  wire [7:0]  z80_write_data,
    input  wire        bank_select,
    output wire [12:0] encrypted_rom_address,
    input  wire [7:0]  encrypted_rom_byte,
    output wire [15:0] banked_rom_address,
    input  wire [7:0]  banked_rom_byte,
    input  wire [7:0]  ym3812_status,oki_status,
    input  wire [7:0]  command_latch0,command_latch1,
    input  wire [7:0]  main_data_pending,coin_status,
    output reg  [7:0]  z80_read_data,
    output wire [10:0] ram_address,
    output wire        ram_write,
    output wire        ym3812_read,ym3812_write,
    output wire        oki_read,oki_write,
    output wire        bank_write,pending_write,irq_clear_write,
                       rst10_ack_write,rst18_ack_write,
                       main_sound_data_write,coin_write
);
    reg [7:0] work_ram [0:2047];
    wire selected_rom=(z80_address<16'h2000);
    wire selected_ram=(z80_address>=16'h2000 && z80_address<=16'h27ff);
    wire selected_bank=(z80_address>=16'h8000);
    wire [7:0] decrypted;
    assign encrypted_rom_address=z80_address[12:0];
    assign banked_rom_address={bank_select,z80_address[14:0]};
    assign ram_address=z80_address[10:0];
    assign ram_write=z80_write && selected_ram;
    reg [7:0] ram_read_q;
    always @(posedge clk_sys)if(toki_step_en)begin
        if(ram_write) work_ram[ram_address]<=z80_write_data;
        ram_read_q<=work_ram[ram_address];
    end
    toki_sei80bu_sound_decrypt decrypt(
        .address(z80_address),.encrypted_byte(encrypted_rom_byte),
        .opcode_fetch(z80_m1_opcode),.decoded_byte(decrypted)
    );
    wire sound_ym=(z80_address==16'h4008 || z80_address==16'h4009);
    assign ym3812_read=z80_read && sound_ym;
    assign ym3812_write=z80_write && sound_ym;
    assign oki_read=z80_read && (z80_address==16'h6000);
    assign oki_write=z80_write && (z80_address==16'h6000);
    assign pending_write=z80_write && (z80_address==16'h4000);
    assign irq_clear_write=z80_write && (z80_address==16'h4001);
    assign rst10_ack_write=z80_write && (z80_address==16'h4002);
    assign rst18_ack_write=z80_write && (z80_address==16'h4003);
    assign bank_write=z80_write && (z80_address==16'h4007);
    assign main_sound_data_write=z80_write &&
        (z80_address==16'h4018 || z80_address==16'h4019);
    assign coin_write=z80_write && (z80_address==16'h401b);
    always @* begin
        z80_read_data=8'hff;
        if(z80_read)begin
            if(selected_rom)z80_read_data=decrypted;
            else if(selected_ram)z80_read_data=ram_read_q;
            else if(selected_bank)z80_read_data=banked_rom_byte;
            else if(sound_ym)z80_read_data=ym3812_status;
            else if(z80_address==16'h4010)z80_read_data=command_latch0;
            else if(z80_address==16'h4011)z80_read_data=command_latch1;
            else if(z80_address==16'h4012)z80_read_data=main_data_pending;
            else if(z80_address==16'h4013)z80_read_data=coin_status;
            else if(z80_address==16'h6000)z80_read_data=oki_status;
        end
    end
endmodule
