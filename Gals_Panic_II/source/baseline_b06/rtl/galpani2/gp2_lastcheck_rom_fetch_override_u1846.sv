// U1846 read-side, opt-in CPU1 original 68000 DBRA watchdog delay reduction.
// MAME 0.289 unmodified galpani2 main ROM disassembled:
// 00850E move.w #FFFF,D0; 008512 move.w #000F,D1
// 008516 clr.w $600000; 00851C dbra D0,$8516; 008520 dbra D1,$8516
// 008524 jsr $89A8; 00852A jmp $7566.
// Only the immediate operand words at 008510 and 008514 are intercepted.
// CPU-visible program reads ONLY; actual ROM/MRA/game logic unchanged.
// OSD 00 original, 01 fast (16x fewer outer loops), 10 skip (one loop),
//     11 reserved behaves NORMAL to fail safe.
// No forced acknowledgement, protection response, PC jump or spoofed DONE.
module gp2_lastcheck_rom_fetch_override_u1846 (
 input wire active,
 input wire [7:0] game_id,
 input wire rom_read,
 input wire [2:0] cpu_fc,
 input wire [23:1] cpu_word_addr,
 input wire [1:0] mode,
 input wire [15:0] original_rom_word,
 output wire [15:0] cpu_visible_word,
 output wire override_d0,
 output wire override_d1
);
 wire program_read=(cpu_fc==3'b010 || cpu_fc==3'b110);
 wire valid=active && rom_read && program_read;
 wire profile40=game_id==8'h40;
 wire profile42=game_id==8'h42;
 wire fast=(mode==2'b01), skip=(mode==2'b10);
 assign override_d0=valid && skip && original_rom_word==16'hffff && ((profile40&&cpu_word_addr==23'h004288)||(profile42&&cpu_word_addr==23'h004389));
 assign override_d1=valid && (fast||skip) && original_rom_word==16'h000f && ((profile40&&cpu_word_addr==23'h00428a)||(profile42&&cpu_word_addr==23'h00438b));
 assign cpu_visible_word=(override_d0||override_d1)?16'h0000:original_rom_word;
endmodule
