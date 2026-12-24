// Reusable address decoder for an MC68000/Z80 arcade hardware bus profile.
// No CPU, game logic or ROM data included. Decode only, side effects external.
module arcade_bus_decode(
 input wire [23:0] main_addr, input wire main_write, input wire main_lower_byte,
 input wire [15:0] snd_addr, input wire snd_write,
 output wire main_rom,work_ram,sprite_ram,palette_ram,sound_latch,
 output wire controls,dips,coins,ignored_write,
 output wire snd_rom,snd_ram,snd_bank,snd_chip,snd_latch
);
 assign main_rom=!main_write && main_addr<24'h040000;
 assign work_ram=main_addr[23:16]==8'h04;
 assign sprite_ram=main_addr[23:14]==10'h020;
 assign palette_ram=main_write && main_addr[23:11]==13'h280;
 assign sound_latch=main_write && main_lower_byte && main_addr[23:1]==23'h080000;
 assign controls=!main_write && main_addr[23:1]==23'h0c0000;
 assign dips=!main_write && main_addr[23:1]==23'h0c0001;
 assign coins=!main_write && main_addr[23:1]==23'h0c0004;
 assign ignored_write=main_write && (main_addr[23:11]==13'h640 || main_addr[23:11]==13'h644);
 assign snd_rom=!snd_write && !snd_addr[15];
 assign snd_ram=snd_addr[15:11]==5'h10;
 assign snd_bank=snd_write && snd_addr==16'h9000;
 assign snd_chip=snd_addr==16'h9800;
 assign snd_latch=!snd_write && snd_addr==16'ha000;
endmodule
