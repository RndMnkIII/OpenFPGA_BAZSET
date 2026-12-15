// SPDX-License-Identifier: GPL-3.0-only
// MAME 0.289 galpani2_state::galpani2_mem1 / galpani2_mem2.
// Single game profile with *two independently addressed 68000 CPUs*.
// Enables are address windows only, not a complete functional machine.
// CPU1: 0 ROM 1 WORKRAM 2 spriteram 3 sprite regs 4 bg8pal 5 palette
// 6 bg8.0 7 bg8.x0 8 bg8.y0 9 bg8.1 10 bg8.x1 11 bg8.y1
// 12 bg8paldark 13 EEPROM 14 MCU reset 15 MCU NMI1 16 inputs
// 17 OKI1 18 OKI2 19 OKI1 bank 20 OKI2 bank 21 watchdog
// 22 coin/card lockout 23 reserved.
// CPU2: 0 sub-ROM 1 sub-WRAM 2 bg15 RAM 3 MCU NMI2
// 4 ROM data bank select 5 ROM data bank window 6 watchdog.
module kaneko_galpani2_bus_decode(
    input  wire [23:0] main_addr,
    input  wire [23:0] sub_addr,
    output wire [23:0] main_cs,
    output wire [6:0]  sub_cs,
    // Additional MAME-mapped regions missing from original GP2 decoder.
    // 0x110000 stack/POST, 0x300000 scratch, two write-only NOPs,
    // and read-only NOP/checks used by the prototype driver.
    output wire [4:0]  main_aux_cs
);
   assign main_cs[0] = main_addr[23:20]==4'd0;
   assign main_cs[1] = (main_addr[23:16]==8'h10);
   assign main_cs[2] = (main_addr[23:13]==11'h181);
   assign main_cs[3] = (main_addr[23:5]==19'h18200);
   assign main_cs[4] = (main_addr[23:9]==15'h1880);
   assign main_cs[5] = (main_addr[23:15]==9'h71);
   assign main_cs[6] = (main_addr[23:18]==6'h10);
   assign main_cs[7] = (main_addr[23:1]==23'h240000);
   assign main_cs[8] = (main_addr[23:1]==23'h220000);
   assign main_cs[9] = (main_addr[23:18]==6'h14);
   assign main_cs[10] = (main_addr[23:1]==23'h2c0000);
   assign main_cs[11] = (main_addr[23:1]==23'h2a0000);
   assign main_cs[12] = (main_addr[23:15]==9'h70);
   assign main_cs[13] = (main_addr[23:1]==23'h18c000);
   assign main_cs[14] = main_addr==24'h640000;
   assign main_cs[15] = main_addr==24'h680000;
   assign main_cs[16] = (main_addr[23:3]==21'hf0000);
   assign main_cs[17] = main_addr==24'hc00000;
   assign main_cs[18] = main_addr==24'hc40000;
   assign main_cs[19] = main_addr==24'hc80000;
   assign main_cs[20] = main_addr==24'hcc0000;
   assign main_cs[21] = (main_addr[23:1]==23'h300000);
   assign main_cs[22] = main_addr==24'h6c0000;
   assign main_cs[23] = 1'b0;

   assign main_aux_cs[0] = (main_addr[23:4]==20'h11000);
   assign main_aux_cs[1] = (main_addr[23:13]==11'h180);
   assign main_aux_cs[2] = (main_addr[23:1]==23'h186000);
   assign main_aux_cs[3] = (main_addr[23:1]==23'h18a000);
   // Original nine read-only checks share high address and low bits.
   wire aux4_prefix=(main_addr[23:8]==16'h5405)&&(main_addr[2:1]==2'b01);
   wire [4:0] aux4_slot=main_addr[7:3];
   assign main_aux_cs[4]=aux4_prefix &&
       ((aux4_slot==5'h0e)||(aux4_slot==5'h0f)||(aux4_slot==5'h13)||
        ((aux4_slot>=5'h14)&&(aux4_slot<=5'h19)));

   assign sub_cs[0] = sub_addr[23:18]==6'd0;
   assign sub_cs[1] = (sub_addr[23:18]==6'h4);
   assign sub_cs[2] = (sub_addr[23:21]==3'h2);
   assign sub_cs[3] = sub_addr==24'h780000;
   assign sub_cs[4] = (sub_addr[23:1]==23'h3e0000);
   assign sub_cs[5] = sub_addr[23]; // 8MiB CPU2 data ROM window
   assign sub_cs[6] = (sub_addr[23:1]==23'h380000);
endmodule
