// Copyright (c) 2026 BAZSET. Toki Seibu Z80 + original 68000
// command/response and RST10/RST18 IM0 interrupt bridge.
// Independent RTL hardware proposal audited from pinned MAME0.289
// shared/seibusound.cpp, with unchanged permissive hutch31 TV80 CPU.
// No Jotego/JTFRAME RTL. Z80 M1 separate from operand data and IM0
// opcode vector. Only ZERO-WAIT original ROM source tests so far.
// YM3812 FM and OKIM6295 audio engines, real 68000 bus timing, SDRAM
// waitstate/cache, physical PCB and Quartus STA remain unimplemented.
module toki_seibu_audio_irq_soc_T985_ctx(input wire context_capture,context_restore,context_reset,output wire context_busy,context_valid,context_done,

    input wire toki_step_en,
    input  wire        clk_sys,reset,
    input  wire        main_write_strobe,
    input  wire [2:0]  main_word_index,
    input  wire [7:0]  main_write_byte,
    input  wire [2:0]  main_read_index,
    output wire [7:0]  main_read_byte,
    input  wire        fm_irq_level,
    input  wire [7:0]  encrypted_rom_data,bank_rom_data,
    output wire [12:0] encrypted_rom_addr,
    output wire [15:0] bank_rom_addr,
    input  wire [7:0]  ym3812_status,oki_status,coin_status,
    output wire [15:0] z80_address,
    output wire [7:0]  z80_write_data,
    output wire        z80_m1,z80_halt_n,z80_interrupt_enabled,
    output wire        z80_irq_n,z80_irq_ack_active,
    output wire [7:0]  z80_im0_vector,
    output wire        sound_bank_select,
    output wire        ce_z80,ce_ym3812,ce_oki_input,ce_oki_sample,
    output wire        ym3812_read,ym3812_write,
    output wire        oki_read,oki_write,
    output wire        command_pending,reply_pending,
    output wire [15:0] command_irq_acks,fm_irq_acks,spurious_irq_acks
);
    wire [7:0] command0,command1,reply0,reply1;
    wire [7:0] extra_bridge_read_unused;
    wire main_write_to_sound,pending_write,irq_clear_write;
    wire rst10_ack_write,rst18_ack_write,coin_write;
    wire main_sound_data_write;
    wire z80_memory_write;
    wire z80_bus_control_write;
    wire rst10_pending,rst18_pending,rst10_in_service,rst18_in_service;
    toki_seibu_sound_bridge_T985_ctx command_irq(.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),

      .toki_step_en(toki_step_en),
       .clk_sys(clk_sys),.reset(reset),
       .main_write_strobe(main_write_strobe),
       .main_word_index(main_word_index),
       .main_write_byte(main_write_byte),
       .main_read_index(main_read_index),
       .main_read_byte(main_read_byte),
       .sound_write_strobe(z80_memory_write),
       .sound_write_address(z80_address),
       .sound_write_byte(z80_write_data),
       .sound_read_address(z80_address),
       .sound_read_byte(extra_bridge_read_unused),
       .fm_irq_level(fm_irq_level),
       .z80_irq_ack_active(z80_irq_ack_active),
       .z80_irq_n(z80_irq_n),
       .z80_im0_vector(z80_im0_vector),
       .main_to_sound0(command0),.main_to_sound1(command1),
       .sound_to_main0(reply0),.sound_to_main1(reply1),
       .main_to_sound_pending(command_pending),
       .sound_to_main_pending(reply_pending),
       .rst10_pending(rst10_pending),
       .rst18_pending(rst18_pending),
       .rst10_in_service(rst10_in_service),
       .rst18_in_service(rst18_in_service),
       .z80_im0_rst10_acks(fm_irq_acks),
       .z80_im0_rst18_acks(command_irq_acks),
       .spurious_acks(spurious_irq_acks)
    );
    toki_seibu_audio_soc_T985_ctx #(.ENABLE_IM0_VECTOR(1)) sound_cpu(.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),.context_busy(context_busy),.context_valid(context_valid),.context_done(context_done),

      .toki_step_en(toki_step_en),
        .clk_sys(clk_sys),.reset(reset),
        .seibu_irq_n(z80_irq_n),
        .seibu_im0_vector(z80_im0_vector),
        .encrypted_rom_data(encrypted_rom_data),
        .bank_rom_data(bank_rom_data),
        .encrypted_rom_addr(encrypted_rom_addr),
        .bank_rom_addr(bank_rom_addr),
        .ym3812_status(ym3812_status),.oki_status(oki_status),
        .command_latch0(command0),.command_latch1(command1),
        .main_data_pending({7'd0,reply_pending}),
        .coin_status(coin_status),
        .ce_z80(ce_z80),.ce_ym3812(ce_ym3812),
        .ce_oki_input(ce_oki_input),.ce_oki_sample(ce_oki_sample),
        .z80_address(z80_address),.z80_write_data(z80_write_data),
        .z80_m1(z80_m1),.z80_halt_n(z80_halt_n),
        .z80_irq_ack_active(z80_irq_ack_active),
        .z80_interrupt_enabled(z80_interrupt_enabled),
        .sound_bank_select(sound_bank_select),
        .ym3812_read(ym3812_read),.ym3812_write(ym3812_write),
        .oki_read(oki_read),.oki_write(oki_write),
        .pending_write(pending_write),.irq_clear_write(irq_clear_write),
        .rst10_ack_write(rst10_ack_write),
        .rst18_ack_write(rst18_ack_write),
        .main_sound_data_write(main_sound_data_write),
        .coin_write(coin_write),
        .z80_memory_write(z80_memory_write),
        .z80_bus_control_write(z80_bus_control_write)
    );
endmodule
