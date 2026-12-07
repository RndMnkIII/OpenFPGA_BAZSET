// SPDX-License-Identifier: GPL-3.0-or-later
// Original Taito Chack'n Pop 1983 active-LOW input ports; MiSTer MRA
// sequential 6-button order: bits4/5 bombs, bit6 P1 Start,
// bit7 P2 Start, bit8 Coin/Credit, bit9 Service.
// MAME (chaknpop.cpp): SYSTEM bit2 Coin1, bit3 Coin2, bit4 P1 Start,
// bit5 P2 Start, bit6 Service1, bit7 Tilt (unused).
// Never hard-code the SNES SELECT/START positions here: MiSTer remaps
// physical defaults to MRA-defined virtual positions at hps_io.
module chack_input_mapper(
 input logic [31:0] joystick_0,joystick_1,
 output logic [7:0] p1_n,p2_n,system_n
);
 // MiSTer joystick directional bits: bit0 RIGHT, bit1 LEFT,
 // bit2 DOWN, bit3 UP. MAME port bits 0 LEFT,1 RIGHT,2 DOWN,3 UP.
 assign p1_n={2'b11,~joystick_0[5],~joystick_0[4],
                   ~joystick_0[3],~joystick_0[2],
                   ~joystick_0[0],~joystick_0[1]};
 assign p2_n={2'b11,~joystick_1[5],~joystick_1[4],
                   ~joystick_1[3],~joystick_1[2],
                   ~joystick_1[0],~joystick_1[1]};
 // P1 coin = first pad's mapped coin; P2 coin = second pad.
 // P2 Start accepted via dedicated P2-start slot (bit7) on either
 // pad or Start (bit6) on pad 2; no P1 coin/start swapped with P2.
 // Service=bit9 on either pad. Tilt physically unmapped.
 assign system_n={1'b1,
                   ~(joystick_0[9] | joystick_1[9]),
                   ~(joystick_0[7] | joystick_1[7] | joystick_1[6]),
                   ~joystick_0[6],
                   ~joystick_1[8],
                   ~joystick_0[8],
                   2'b11};
endmodule
