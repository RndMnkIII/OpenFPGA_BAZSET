// Blood Warrior 68000 CPU-only upper VIEW2 scroll ranges.
// SRAM addresses are 16-bit WORD addresses, not bytes.
// 0x0000..0x7fff reserved for 64 KiB CPU work RAM.
// Tail allocations: 0x8200..0x87ff, 0x8a00..0x8fff,
//                   0x9200..0x97ff, 0x9a00..0x9fff.
// Only CPU accesses, so serialized with work RAM on its existing bus;
// no new video/TOYBOX/audio owner. Caller must wait for physical SRAM ACK.
`default_nettype none
module bw_scroll_tail_map(
 input wire [23:0] byte_addr,
 output wire tail_select,
 output wire [16:0] tail_word_addr
);
 wire c0=(byte_addr>=24'h500000)&&(byte_addr<=24'h503fff);
 wire c1=(byte_addr>=24'h580000)&&(byte_addr<=24'h583fff);
 // Local byte bit13 selects scroll half; byte bits11:10 select
 // word indices 512..2047, excluding renderer-visible 0..511.
 assign tail_select=(c0||c1)&&byte_addr[13]&&(byte_addr[11:10]!=2'b00);
 assign tail_word_addr=17'h08000 | {4'b0000,c1,byte_addr[12],byte_addr[11:1]};
endmodule
`default_nettype wire
