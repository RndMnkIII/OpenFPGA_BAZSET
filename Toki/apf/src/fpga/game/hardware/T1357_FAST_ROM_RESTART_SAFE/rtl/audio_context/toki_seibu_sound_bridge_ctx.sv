// Copyright (c) 2026 BAZSET. Independent original World Toki Seibu
// 68000 <-> Z80 two-byte command/reply + IM0 interrupt priority source.
// Behaviour audited against pinned MAME0.289 shared/seibusound.cpp,
// revision 774a180df2b6ef9c53e48337792256817c50f768.
// New RTL authored from hardware behaviour, not copied MAME/Jotego HDL.
// All inputs are ONE system-clock-wide qualified strobes except
// YM3812 FM IRQ level and z80_irq_ack active interval. No CDC is
// required for the proposed common 60MHz sys/video FPGA clock.
// Hardware service ack/event timing still needs original PCB oracle.
// Actual sound CPU IM0, FM and ADPCM audio not connected in this module.
module toki_seibu_sound_bridge_T985_ctx(input wire context_capture,context_restore,context_reset,

    input wire toki_step_en,
    input  wire clk_sys,reset,
    input  wire        main_write_strobe,
    input  wire [2:0]  main_word_index,
    input  wire [7:0]  main_write_byte,
    input  wire [2:0]  main_read_index,
    output reg  [7:0]  main_read_byte,
    input  wire        sound_write_strobe,
    input  wire [15:0] sound_write_address,
    input  wire [7:0]  sound_write_byte,
    input  wire [15:0] sound_read_address,
    output reg  [7:0]  sound_read_byte,
    input  wire        fm_irq_level,
    input  wire        z80_irq_ack_active,
    output wire        z80_irq_n,
    output wire [7:0]  z80_im0_vector,
    output reg  [7:0]  main_to_sound0,main_to_sound1,
    output reg  [7:0]  sound_to_main0,sound_to_main1,
    output reg         main_to_sound_pending,sound_to_main_pending,
    output reg         rst10_pending,rst18_pending,
    output reg         rst10_in_service,rst18_in_service,
    output reg  [15:0] z80_im0_rst10_acks,z80_im0_rst18_acks,
    output reg  [15:0] spurious_acks
);
    wire allow18=rst18_pending&&!rst18_in_service;
    wire allow10=rst10_pending&&!rst10_in_service;
    assign z80_irq_n=!(allow18||allow10);
    assign z80_im0_vector=allow18?8'hdf:(allow10?8'hd7:8'h00);
    reg last_ack;
    wire acknowledge=z80_irq_ack_active&&!last_ack;
    always @* begin
        main_read_byte=8'hff;
        case(main_read_index)
          3'd2:main_read_byte=sound_to_main0;
          3'd3:main_read_byte=sound_to_main1;
          3'd5:main_read_byte={7'd0,main_to_sound_pending};
          default: ;
        endcase
        sound_read_byte=8'hff;
        case(sound_read_address)
          16'h4010:sound_read_byte=main_to_sound0;
          16'h4011:sound_read_byte=main_to_sound1;
          16'h4012:sound_read_byte={7'd0,sound_to_main_pending};
          default: ;
        endcase
    end
    always @(posedge clk_sys)begin : ctx_save_block_2552
 logic [$bits(last_ack)-1:0] ctx_saved_last_ack;
 logic [$bits(main_to_sound0)-1:0] ctx_saved_main_to_sound0;
 logic [$bits(main_to_sound1)-1:0] ctx_saved_main_to_sound1;
 logic [$bits(main_to_sound_pending)-1:0] ctx_saved_main_to_sound_pending;
 logic [$bits(rst10_in_service)-1:0] ctx_saved_rst10_in_service;
 logic [$bits(rst10_pending)-1:0] ctx_saved_rst10_pending;
 logic [$bits(rst18_in_service)-1:0] ctx_saved_rst18_in_service;
 logic [$bits(rst18_pending)-1:0] ctx_saved_rst18_pending;
 logic [$bits(sound_to_main0)-1:0] ctx_saved_sound_to_main0;
 logic [$bits(sound_to_main1)-1:0] ctx_saved_sound_to_main1;
 logic [$bits(sound_to_main_pending)-1:0] ctx_saved_sound_to_main_pending;
 logic [$bits(spurious_acks)-1:0] ctx_saved_spurious_acks;
 logic [$bits(z80_im0_rst10_acks)-1:0] ctx_saved_z80_im0_rst10_acks;
 logic [$bits(z80_im0_rst18_acks)-1:0] ctx_saved_z80_im0_rst18_acks;
 if(context_capture&&!context_reset)begin
 ctx_saved_last_ack <= last_ack;
 ctx_saved_main_to_sound0 <= main_to_sound0;
 ctx_saved_main_to_sound1 <= main_to_sound1;
 ctx_saved_main_to_sound_pending <= main_to_sound_pending;
 ctx_saved_rst10_in_service <= rst10_in_service;
 ctx_saved_rst10_pending <= rst10_pending;
 ctx_saved_rst18_in_service <= rst18_in_service;
 ctx_saved_rst18_pending <= rst18_pending;
 ctx_saved_sound_to_main0 <= sound_to_main0;
 ctx_saved_sound_to_main1 <= sound_to_main1;
 ctx_saved_sound_to_main_pending <= sound_to_main_pending;
 ctx_saved_spurious_acks <= spurious_acks;
 ctx_saved_z80_im0_rst10_acks <= z80_im0_rst10_acks;
 ctx_saved_z80_im0_rst18_acks <= z80_im0_rst18_acks;
 end else if(context_restore&&!context_reset)begin
 last_ack <= ctx_saved_last_ack;
 main_to_sound0 <= ctx_saved_main_to_sound0;
 main_to_sound1 <= ctx_saved_main_to_sound1;
 main_to_sound_pending <= ctx_saved_main_to_sound_pending;
 rst10_in_service <= ctx_saved_rst10_in_service;
 rst10_pending <= ctx_saved_rst10_pending;
 rst18_in_service <= ctx_saved_rst18_in_service;
 rst18_pending <= ctx_saved_rst18_pending;
 sound_to_main0 <= ctx_saved_sound_to_main0;
 sound_to_main1 <= ctx_saved_sound_to_main1;
 sound_to_main_pending <= ctx_saved_sound_to_main_pending;
 spurious_acks <= ctx_saved_spurious_acks;
 z80_im0_rst10_acks <= ctx_saved_z80_im0_rst10_acks;
 z80_im0_rst18_acks <= ctx_saved_z80_im0_rst18_acks;
 end else begin
begin
        if(reset)begin
            main_to_sound0<=8'd0;main_to_sound1<=8'd0;
            sound_to_main0<=8'd0;sound_to_main1<=8'd0;
            main_to_sound_pending<=1'b0;
            sound_to_main_pending<=1'b0;
            rst10_pending<=1'b0;rst18_pending<=1'b0;
            rst10_in_service<=1'b0;rst18_in_service<=1'b0;
            last_ack<=1'b0;
            z80_im0_rst10_acks<=16'd0;
            z80_im0_rst18_acks<=16'd0;
            spurious_acks<=16'd0;
        end else if(toki_step_en) begin
            last_ack<=z80_irq_ack_active;
            // YM3812 IRQ is level-driven; falling edge clears request,
            // not the service latch. RST10_EOI occurs on Z80 write4002.
            rst10_pending<=fm_irq_level;
            if(main_write_strobe)begin
                case(main_word_index)
                  3'd0:main_to_sound0<=main_write_byte;
                  3'd1:main_to_sound1<=main_write_byte;
                  3'd4:rst18_pending<=1'b1;
                  3'd2,3'd6:begin
                      sound_to_main_pending<=1'b0;
                      main_to_sound_pending<=1'b1;
                  end
                  default: ;
                endcase
            end
            if(sound_write_strobe)begin
                case(sound_write_address)
                  16'h4000:begin
                      main_to_sound_pending<=1'b0;
                      sound_to_main_pending<=1'b1;
                  end
                  16'h4001,16'h4003:rst18_in_service<=1'b0;
                  16'h4002:rst10_in_service<=1'b0;
                  16'h4018:sound_to_main0<=sound_write_byte;
                  16'h4019:sound_to_main1<=sound_write_byte;
                  default: ;
                endcase
            end
            if(acknowledge)begin
                // MAME IM0 priority: Seibu command RST18 precedes
                // FM-IRQ RST10. Service status is latched until EOI.
                if(allow18)begin
                    rst18_pending<=1'b0;
                    rst18_in_service<=1'b1;
                    z80_im0_rst18_acks<=z80_im0_rst18_acks+16'd1;
                end else if(allow10)begin
                    rst10_in_service<=1'b1;
                    z80_im0_rst10_acks<=z80_im0_rst10_acks+16'd1;
                end else spurious_acks<=spurious_acks+16'd1;
            end
        end
    end
 end
end

endmodule
