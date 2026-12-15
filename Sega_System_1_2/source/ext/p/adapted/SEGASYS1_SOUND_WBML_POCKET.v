// P001 isolated candidate, B24 first module + actual A30 SndPlayReq, namespaced.
// Retains B24 PSG wait/clock/audio; A30 soundtrack substitution tied disabled.
// Copyright (c) 2017,19 MiSTer-X

`define EN_SCPU	(ROMAD[18:15]==4'b000_0) // $0-$7fff

module SEGASYS1_POCKET_SOUND_SELECTABLE #(parameter WBML_JUKEBOX_ENABLE=0)
(
	input         clk40M,
	input         reset,

	input   [7:0] sndno,
	input         sndstart,
	input         irq_tick,

	output [15:0] sndout,
	output [7:0] psg_stem0,
	output [7:0] psg_stem1,

	input         ROMCL,		// Downloaded ROM image
	input  [24:0] ROMAD,
	input   [7:0] ROMDT,
	input         ROMEN,
 input music_allowed, jukebox_on, input [7:0] jukebox_id, output jukebox_busy
);


//----------------------------------
//  ClockGen
//----------------------------------
wire clk4M_en,clk2M_en;
SndClkGen clkgen(clk40M,clk4M_en,clk2M_en);


//----------------------------------
//  Z80 (4 MHz, 20 MHz master / 5)
//----------------------------------
wire [15:0] cpu_ad;
wire  [7:0] cpu_di, cpu_do;
wire        cpu_mreq, cpu_iorq, cpu_rd, cpu_wr;
wire            cpu_irq, cpu_nmi;
wire			cpu_irqa, cpu_nmia;

wire cpu_mw, cpu_cs_rom, cpu_cs_ram, cpu_wr_ram, cpu_cs_psg0, cpu_cs_psg1, cpu_cs_com;
// The sound Z80 acknowledges a new 8255 mode-2 command when it READS
// the Port-A command latch at E000-FFFF (MAME sound_data_r -> pc6_w 0,1).
// This is later than its NMI vector fetch at 0066.
wire sndcmd_read_ack = cpu_cs_com && cpu_mreq && cpu_rd;
SndADec adec(
	cpu_mreq, cpu_wr, cpu_mw,
	cpu_ad, cpu_cs_rom, cpu_cs_ram, cpu_wr_ram, cpu_cs_psg0, cpu_cs_psg1, cpu_cs_com
);

Z80IP cpu(
	.clk(clk40M),
	.clk_en(clk4M_en & cpuwait_n),
	.reset(reset),
	.adr(cpu_ad),
	.data_in(cpu_di),
	.data_out(cpu_do),
	.m1(),
	.rfsh(),
	.intreq(cpu_irq),
	.intack(cpu_irqa),
	// 8255 mode2 Port A sound-command OBF handshake pulses NMI.
	// See SndPlayReq: one event per CPU sound command, cleared on E000 read.
	.nmireq(cpu_nmi),
	.nmiack(cpu_nmia),
	.mx(cpu_mreq),
	.ix(cpu_iorq),
	.rd(cpu_rd),
	.wr(cpu_wr),
	.wait_n(1'b1)
);

wire  [7:0]		rom_dt;		// ROM
wire  [7:0]		ram_do;		// RAM
wire  [7:0]		comlatch;	// Sound Command Latch

DLROM #(15,8) subir( clk40M, cpu_ad[14:0], rom_dt, ROMCL,ROMAD,ROMDT,ROMEN & `EN_SCPU );
SRAM_2048 wram( clk40M, cpu_ad[10:0], ram_do, cpu_wr_ram, cpu_do );

dataselector3 scpudisel(
	cpu_di,
	cpu_cs_rom, rom_dt,
	cpu_cs_ram, ram_do,
	cpu_cs_com, comlatch,
	8'hFF
);


generate if(WBML_JUKEBOX_ENABLE)begin : jukebox_arbiter
PocketWbmlSndPlayReqSelectable sndreq (
	clk40M, reset,
	sndno, sndstart, irq_tick, sndcmd_read_ack,
	cpu_irq, cpu_irqa, cpu_nmi, cpu_nmia,
	comlatch,music_allowed,1'b0,4'd0,jukebox_on,jukebox_id,jukebox_busy
);
end else begin : b24_arbiter
SndPlayReq sndreq (
	clk40M, reset,
	sndno, sndstart, irq_tick, sndcmd_read_ack,
	cpu_irq, cpu_irqa, cpu_nmi, cpu_nmia,
	comlatch
);
assign jukebox_busy=1'b0;
end endgenerate


//----------------------------------
//  PSGs
//----------------------------------
wire [7:0] psg0out, psg1out;
wire       psg0wait, psg1wait;
wire       cpuwait_n = psg0wait & psg1wait;

sn76489_top psg0(
	.clock_i(clk40M),
	.clock_en_i(clk2M_en),
	.res_n_i(~reset),
	.ce_n_i(~(cpu_cs_psg0 & cpu_mreq)),
	.we_n_i(~cpu_wr),
	.d_i(cpu_do),
	.ready_o(psg0wait),
	.aout_o(psg0out)
);

sn76489_top psg1(
	.clock_i(clk40M),
	.clock_en_i(clk4M_en),
	.res_n_i(~reset),
	.ce_n_i(~(cpu_cs_psg1 & cpu_mreq)),
	.we_n_i(~cpu_wr),
	.d_i(cpu_do),
	.ready_o(psg1wait),
	.aout_o(psg1out)
);

assign psg_stem0 = psg0out;
assign psg_stem1 = psg1out;

// Original board does not mix the two PSGs equally: the 2 MHz PSG is attenuated
// before feeding the 4 MHz PSG path. MAME models the analogue balance as 40% / 60%.
// 102/256 and 154/256 closely reproduce that ratio without a divider.
wire [15:0] psg0_scaled = psg0out * 8'd102;
wire [15:0] psg1_scaled = psg1out * 8'd154;
wire [16:0] psg_mix = psg0_scaled + psg1_scaled;
wire [7:0] psgout = psg_mix[15:8];
// 16-bit MiSTer unsigned PCM: scale 8-bit PSG sum into all 16 bits.
// A 7-bit concatenation had halved the output amplitude.
assign sndout = { psgout, 8'h00 };

endmodule

module PocketWbmlSndPlayReqSelectable
(
    input          clk,
    input          reset,
    input    [7:0] sndno,
    input          sndstart,
    input          irq_tick,
    input          sndcmd_read_ack,
    output reg     cpu_irq,
    input          cpu_irqa,
    output reg     cpu_nmi,
    input          cpu_nmia,
    output reg [7:0] comlatch,
 input music_allowed,music_apply,
 input [3:0] music_select,
 input jukebox_on,input [7:0] jukebox_id,output jukebox_busy
);

// MAME PPI is programmed in 8255 mode2 (control word 0xC0).
// Port A writes assert the /OBF handshake (NMI to sound Z80); a read/ack
// deasserts it. Merely wiring raw Port C bit7 low holds NMI forever and
// prevents a new falling edge for subsequent music/sound commands.
// This is a minimal edge/command-read approximation of mode2 handshake.
// Production SNDRQ is an I/O write strobe, potentially multiple clk40M
// cycles wide, so its RISING edge is the only new-command event.
reg prev_sndstart;
reg [3:0] music_mode=0;
reg stage_active=0,pending_music=0;
reg [7:0] stage_id=0,pending_id=0,stage_playing_id=0;
reg [7:0] resume_id=0,preview_target=0;
reg resume_valid=0,preview_owned=0;
localparam JB_IDLE=0,JB_STOP=1,JB_PLAY=2,JB_STEADY=3,JB_EXIT_STOP=4,JB_RESTORE=5,JB_EXIT_ACK=6;
reg [2:0] jb_state=JB_IDLE;
reg [2:0] jb_settle_irqs=0;
wire jb_settled=jb_settle_irqs>=3'd4;
assign jukebox_busy=music_allowed&&(jukebox_on||preview_owned);
function is_scene_music(input [7:0] id);
 begin case(id)
 8'h04,8'h05,8'h08,8'h20,8'h3a,8'h3c:is_scene_music=1;
 default:is_scene_music=0;
 endcase end
endfunction
function is_stage(input [7:0] id);
 begin case(id)
 8'h03,8'h21,8'h2e,8'h34,8'h23,8'h2c,8'h0a,8'h25,8'h31,8'h37: is_stage=1;
 default:is_stage=0;
 endcase end
endfunction
function is_interrupting_music(input [7:0] id);
 begin case(id)
 8'h00,8'h04,8'h05,8'h06,8'h07,8'h08,8'h09,8'h0b,8'h0c,8'h0d,
 8'h20,8'h24,8'h2d,8'h3a,8'h3c,8'h3e,8'hff: is_interrupting_music=1;
 default:is_interrupting_music=0;
 endcase end
endfunction
function [7:0] choose_theme(input [7:0] id,input [3:0] mode);
 begin case(mode)
 1:choose_theme=8'h0a;
 2:choose_theme=8'h2e;
 3:choose_theme=8'h23;
 4:choose_theme=8'h3a;
 5:choose_theme=8'h06;
 6:choose_theme=8'h07;
 7:choose_theme=8'h0d;
 8:choose_theme=8'h24;
 9:choose_theme=8'h03;
 10:choose_theme=8'h21;
 11:choose_theme=8'h2c;
 12:choose_theme=8'h34;
 13:choose_theme=8'h37;
 default:choose_theme=id;
 endcase end
endfunction
wire [3:0] selected_mode=music_allowed?(music_apply?(music_select<=13?music_select:4'd0):music_mode):4'd0;
// Do not change the 8255 latch while the Z80 is still reading it.
wire injected_slot=!cpu_nmi&&!sndstart&&!sndcmd_read_ack;
wire stage_stop=stage_active&&sndno[7]&&sndno[6:0]==stage_id[6:0];
wire [7:0] mapped_command=music_allowed&&is_stage(sndno)?choose_theme(sndno,selected_mode):
                      music_allowed&&stage_stop?(stage_playing_id|8'h80):sndno;
always @(posedge clk or posedge reset) begin
    if (reset) begin
        cpu_irq       <= 1'b0;
        cpu_nmi       <= 1'b0;
        prev_sndstart <= 1'b0;
        comlatch      <= 8'h00;
        music_mode<=0;stage_active<=0;pending_music<=0;stage_id<=0;pending_id<=0;stage_playing_id<=0;
        preview_owned<=0;jb_state<=JB_IDLE;preview_target<=0;resume_valid<=0;resume_id<=0;jb_settle_irqs<=0;
    end else begin
        prev_sndstart <= sndstart;
        // Allow the sound ROM to process the stop request before the next
        // injected preview/restoration NMI. Original game commands bypass this.
        if(jb_state!=JB_PLAY && jb_state!=JB_RESTORE)
            jb_settle_irqs<=0;
        else if(injected_slot && irq_tick && !jb_settled)
            jb_settle_irqs<=jb_settle_irqs+1'b1;

        if (cpu_irqa) cpu_irq <= 1'b0;
        if (irq_tick) cpu_irq <= 1'b1;
        // NMI vector acknowledge at 0066 must NOT clear 8255 mode2 /OBF.
        // Clear on the actual E000 sound command read (pc6 strobe in MAME).
        if (sndcmd_read_ack) cpu_nmi <= 1'b0;
        if(!music_allowed) begin
            music_mode<=0;stage_active<=0;pending_music<=0;
            preview_owned<=0;jb_state<=JB_IDLE;resume_valid<=0;
        end else if(music_apply&&!jukebox_busy) begin
            music_mode<=selected_mode;
            if(stage_active&&selected_mode!=music_mode)begin
                pending_music<=1;pending_id<=choose_theme(stage_id,selected_mode);
            end
        end
        // Preserve original command ownership and ACK timing; only substitute
        // verified background music IDs, never effects or special scene songs.
        if (sndstart && !prev_sndstart) begin
            comlatch <= mapped_command;
            cpu_nmi <= 1'b1;
            if(music_allowed)begin
                if(is_stage(sndno))begin
                    stage_active<=1;stage_id<=sndno;stage_playing_id<=mapped_command;pending_music<=0;
                    resume_valid<=1;resume_id<=mapped_command;
                end else if(is_interrupting_music(sndno)||stage_stop)begin
                    stage_active<=0;pending_music<=0;resume_valid<=is_scene_music(sndno);resume_id<=sndno;
                end
                // A residual CPU write on the pause boundary takes priority.
                if(jukebox_on||preview_owned)begin
                    preview_owned<=1;preview_target<=jukebox_id;
                    jb_state<=jukebox_on?JB_STOP:JB_EXIT_STOP;pending_music<=0;
                end
            end
        end else if(music_allowed&&jukebox_on)begin
            pending_music<=0;
            if(!preview_owned||preview_target!=jukebox_id||jb_state>=JB_EXIT_STOP)begin
                preview_owned<=1;preview_target<=jukebox_id;jb_state<=JB_STOP;
            end else if(injected_slot)begin
                case(jb_state)
                    JB_STOP:begin comlatch<=8'hff;cpu_nmi<=1;jb_state<=JB_PLAY;end
                    JB_PLAY:if(jb_settled)begin comlatch<=preview_target;cpu_nmi<=1;jb_state<=JB_STEADY;end
                    default:begin end
                endcase
            end
        end else if(music_allowed&&preview_owned)begin
            if(jb_state<JB_EXIT_STOP)jb_state<=JB_EXIT_STOP;
            else if(injected_slot)begin
                case(jb_state)
                    JB_EXIT_STOP:begin comlatch<=8'hff;cpu_nmi<=1;jb_state<=JB_RESTORE;end
                    JB_RESTORE:if(resume_valid)begin
                                 if(jb_settled)begin comlatch<=resume_id;cpu_nmi<=1;jb_state<=JB_EXIT_ACK;end
                               end else begin preview_owned<=0;jb_state<=JB_IDLE;end
                    JB_EXIT_ACK:begin preview_owned<=0;jb_state<=JB_IDLE;end
                    default:begin preview_owned<=0;jb_state<=JB_IDLE;end
                endcase
            end
        end else if(music_allowed&&pending_music&&!music_apply&&injected_slot)begin
            comlatch<=pending_id;cpu_nmi<=1;pending_music<=0;stage_playing_id<=pending_id;resume_id<=pending_id;resume_valid<=1;
        end
    end
end
endmodule
