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
module toki_seibu_sound_memory_map_T985_ctx(
    input wire toki_step_en,
    // Context requests are accepted only when audio execution is held.
    input wire context_reset,context_capture,context_restore,
    output wire context_busy,
    output reg context_valid=0,output reg context_done=0,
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
    wire selected_rom=(z80_address<16'h2000);
    wire selected_ram=(z80_address>=16'h2000 && z80_address<=16'h27ff);
    wire selected_bank=(z80_address>=16'h8000);
    wire [7:0] decrypted;
    assign encrypted_rom_address=z80_address[12:0];
    assign banked_rom_address={bank_select,z80_address[14:0]};
    assign ram_address=z80_address[10:0];
    assign ram_write=z80_write && selected_ram;
    // One inferred synchronous 4KiB dual-port RAM with two 2KiB banks.
    // Capture copies the active bank; restore switches to the saved bank.
    // Game reset preserves the live work RAM, matching the original.
    (* ramstyle="M10K" *) reg [7:0] work_ram [0:4095];
    reg active_bank=0, restored=0;
    reg [7:0] saved_read_q,copy_q;
    reg [10:0] copy_addr=0;
    localparam IDLE=2'd0,CAP_READ=2'd1,CAP_WRITE=2'd2;
    reg [1:0] copy_state=IDLE;
    assign context_busy=copy_state!=IDLE;
    wire [11:0] work_read_addr={active_bank,copy_state==CAP_READ?copy_addr:ram_address};
    wire work_read_en=copy_state==CAP_READ||(copy_state==IDLE&&toki_step_en);
    wire [11:0] work_write_addr=copy_state==CAP_WRITE?{~active_bank,copy_addr}:{active_bank,ram_address};
    wire work_write_en=!context_reset&&((copy_state==CAP_WRITE)||(copy_state==IDLE&&toki_step_en&&ram_write));
    wire [7:0] work_write_data=copy_state==CAP_WRITE?copy_q:z80_write_data;
    always @(posedge clk_sys)begin
      if(work_write_en)work_ram[work_write_addr]<=work_write_data;
      if(work_read_en)copy_q<=work_ram[work_read_addr];
    end
    reg use_saved_read=0;
    wire [7:0] ram_read_q=use_saved_read?saved_read_q:copy_q;
    always @(posedge clk_sys)begin
      context_done<=0;
      if(context_reset)begin
        copy_state<=IDLE;copy_addr<=0;context_valid<=0;use_saved_read<=0;restored<=0;
      end else case(copy_state)
        IDLE:begin
          if(!toki_step_en&&context_capture)begin
            saved_read_q<=ram_read_q;use_saved_read<=1;
            copy_addr<=0;copy_state<=CAP_READ;context_valid<=0;restored<=0;
          end else if(!toki_step_en&&context_restore&&context_valid&&!restored)begin
            active_bank<=~active_bank;use_saved_read<=1;
            restored<=1;context_done<=1;
          end else if(toki_step_en)begin use_saved_read<=0;if(restored)context_valid<=0;end
        end
        CAP_READ:copy_state<=CAP_WRITE;
        CAP_WRITE:begin
          if(&copy_addr)begin copy_state<=IDLE;context_valid<=1;context_done<=1;end
          else begin copy_addr<=copy_addr+1'b1;copy_state<=CAP_READ;end
        end
        default:copy_state<=IDLE;
      endcase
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
