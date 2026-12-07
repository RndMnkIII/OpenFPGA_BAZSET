// Copyright (c) 2026 BAZSET. Independent Toki World sound-Z80 SoC shell.
// Combines licensed TV80 (Guy Hutchison, pinned source in vendor/tv80),
// BAZSET-owned original World SEI80BU ROM bit decode, ROM-bank selection,
// 2KiB sound RAM and exact fractional CEs from shared 60MHz sys clock.
// Uses TV80's cen; no gated/divided local FPGA clock nets.
// Inputs for YM3812/OKIM6295, coin, 68000->sound command and IRQ are
// externally supplied. FM/ADPCM synthesis and Seibu IRQ/IM0 acknowledge
// controller are NOT yet implemented; no playable audio is claimed.
// Raw ROM ports are zero-wait combinational in the SOURCE test: production
// SDRAM/cache waitstates still require correct bus handshake.
module toki_seibu_audio_soc_T985_ctx #(
    parameter integer ENABLE_IM0_VECTOR=0
)(input wire context_capture,context_restore,context_reset,output wire context_busy,context_valid,context_done,

    input wire toki_step_en,
    input  wire        clk_sys,reset,
    input  wire        seibu_irq_n,
    input  wire [7:0]  seibu_im0_vector,
    input  wire [7:0]  encrypted_rom_data,
    input  wire [7:0]  bank_rom_data,
    output wire [12:0] encrypted_rom_addr,
    output wire [15:0] bank_rom_addr,
    input  wire [7:0]  ym3812_status,oki_status,
    input  wire [7:0]  command_latch0,command_latch1,
    input  wire [7:0]  main_data_pending,coin_status,
    output wire        ce_z80,ce_ym3812,ce_oki_input,ce_oki_sample,
    output wire [15:0] z80_address,
    output wire [7:0]  z80_write_data,
    output wire        z80_m1,
    output wire        z80_halt_n,
    output wire        z80_irq_ack_active,z80_interrupt_enabled,
    output wire        sound_bank_select,
    output wire        ym3812_read,ym3812_write,
    output wire        oki_read,oki_write,
    output wire        pending_write,irq_clear_write,
                       rst10_ack_write,rst18_ack_write,
                       main_sound_data_write,coin_write,
    output wire        z80_memory_write,
    output wire        z80_bus_control_write
);
    toki_seibu_sound_clock_ce_T985_ctx sound_clk_generator(.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),

      .toki_step_en(toki_step_en),
        .clk_sys(clk_sys),.reset(reset),
        .ce_z80(ce_z80),.ce_ym3812(ce_ym3812),
        .ce_oki_input(ce_oki_input),.ce_oki_sample(ce_oki_sample)
    );
    wire [7:0] incoming_byte;
    reg [7:0] delayed_byte;
    reg [7:0] acknowledged_vector;
    reg previous_intcycle_n;
    wire [7:0] cpu_instruction_data=(ENABLE_IM0_VECTOR!=0 && !intcycle_n) ?
        (previous_intcycle_n ? seibu_im0_vector : acknowledged_vector) : incoming_byte;
    wire m1_n,iorq,no_read,write,rfsh_n,busak_n,intcycle_n;
    wire [6:0] mcycle,tstate;
    wire enabled_interrupt,stopped;
    reg active_bank;
    wire ram_write,ym_read_internal,ym_write_internal;
    wire oki_read_internal,oki_write_internal,bank_write_internal;
    wire sound_port_write=ce_z80 && write && !iorq && tstate[2];
    wire sound_port_read=ce_z80 && !write && !no_read &&
                         !iorq && tstate[2];
    assign z80_memory_write=sound_port_write;
    assign z80_bus_control_write=sound_port_write &&
        (z80_address>=16'h4000&&z80_address<=16'h401b);
    assign z80_m1=!m1_n;
    assign sound_bank_select=active_bank;
    assign z80_interrupt_enabled=enabled_interrupt;
    assign z80_irq_ack_active=(ENABLE_IM0_VECTOR!=0) && !intcycle_n;
    always @(posedge clk_sys) begin : ctx_save_block_3234
 logic [$bits(acknowledged_vector)-1:0] ctx_saved_acknowledged_vector;
 logic [$bits(active_bank)-1:0] ctx_saved_active_bank;
 logic [$bits(delayed_byte)-1:0] ctx_saved_delayed_byte;
 logic [$bits(previous_intcycle_n)-1:0] ctx_saved_previous_intcycle_n;
 if(context_capture&&!context_reset)begin
 ctx_saved_acknowledged_vector <= acknowledged_vector;
 ctx_saved_active_bank <= active_bank;
 ctx_saved_delayed_byte <= delayed_byte;
 ctx_saved_previous_intcycle_n <= previous_intcycle_n;
 end else if(context_restore&&!context_reset)begin
 acknowledged_vector <= ctx_saved_acknowledged_vector;
 active_bank <= ctx_saved_active_bank;
 delayed_byte <= ctx_saved_delayed_byte;
 previous_intcycle_n <= ctx_saved_previous_intcycle_n;
 end else begin
begin
        if(reset)begin
            delayed_byte<=8'hff;
            acknowledged_vector<=8'd0;
            previous_intcycle_n<=1'b1;
            active_bank<=1'b0;
        end else if(toki_step_en) begin
            previous_intcycle_n<=intcycle_n;
            // The IRQ bridge drops RST18/RST10 request when IACK starts.
            // Latch vector FIRST so the TV80 M1 T2 sample cannot see a
            // later spurious-vector 00 after the bridge clears the IRQ.
            if(ENABLE_IM0_VECTOR!=0 && !intcycle_n && previous_intcycle_n)
                acknowledged_vector<=seibu_im0_vector;
            // Replicate TV80's reference T2 operand data latch, but
            // only when the source's fractional Z80 CE advances state.
            if(ce_z80 && tstate[2] && !write && !no_read)
                delayed_byte<=cpu_instruction_data;
            if(sound_port_write && bank_write_internal)
                active_bank<=z80_write_data[0];
        end
    end
 end
end

    tv80_core_ctx #(.Mode(0),.IOWait(1)) sound_cpu(.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),

        .reset_n(!reset),.clk(clk_sys),.cen(ce_z80&&toki_step_en),.wait_n(1'b1),
        .int_n(seibu_irq_n),.nmi_n(1'b1),.busrq_n(1'b1),
        .m1_n(m1_n),.iorq(iorq),.no_read(no_read),.write(write),
        .rfsh_n(rfsh_n),.halt_n(z80_halt_n),.busak_n(busak_n),
        .A(z80_address),.dout(z80_write_data),
        .dinst(cpu_instruction_data),.di(delayed_byte),
        .mc(mcycle),.ts(tstate),.intcycle_n(intcycle_n),
        .IntE(enabled_interrupt),.stop(stopped)
    );
    toki_seibu_sound_memory_map_T985_ctx bus(.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),.context_busy(context_busy),.context_valid(context_valid),.context_done(context_done),

      .toki_step_en(toki_step_en),
        .clk_sys(clk_sys),.z80_address(z80_address),
        // Always supply combinational program data; gate the externally
        // visible side-effectful sound status reads separately below.
        .z80_read(1'b1),.z80_write(sound_port_write),
        .z80_m1_opcode(!m1_n),.z80_write_data(z80_write_data),
        .bank_select(active_bank),
        .encrypted_rom_address(encrypted_rom_addr),
        .encrypted_rom_byte(encrypted_rom_data),
        .banked_rom_address(bank_rom_addr),.banked_rom_byte(bank_rom_data),
        .ym3812_status(ym3812_status),.oki_status(oki_status),
        .command_latch0(command_latch0),.command_latch1(command_latch1),
        .main_data_pending(main_data_pending),.coin_status(coin_status),
        .z80_read_data(incoming_byte),.ram_address(),.ram_write(ram_write),
        .ym3812_read(ym_read_internal),.ym3812_write(ym_write_internal),
        .oki_read(oki_read_internal),.oki_write(oki_write_internal),
        .bank_write(bank_write_internal),.pending_write(pending_write),
        .irq_clear_write(irq_clear_write),
        .rst10_ack_write(rst10_ack_write),.rst18_ack_write(rst18_ack_write),
        .main_sound_data_write(main_sound_data_write),
        .coin_write(coin_write)
    );
    assign ym3812_read=ym_read_internal && sound_port_read;
    assign ym3812_write=ym_write_internal;
    assign oki_read=oki_read_internal && sound_port_read;
    assign oki_write=oki_write_internal;
endmodule
