// BAZSET Diamond Run B190 -- production JTFRAME -> pinned MAME control ports.
// JTFRAME merge_keyjoy/joysticks output game_start/game_coin/game_joy1
// ACTIVE LOW. This selected QSF has JTFRAME_JOY_RLDU=1; reorder.v output
// becomes bit0=RIGHT, bit1=LEFT, bit2=DOWN, bit3=UP (no second swap!).
// MAME original diamrun P1 bits: 0=R,1=L,2=D,3=U,4=Action.
// Cabinet original SYSTEM: bit0 Start1, bit1 Start2, bit6 Coin1, bit7 Coin2.
// Input reordering and active-level conversion are in THIS selected module;
// live game top instantiates it, and the regression instantiates it directly.
// No altered MAME ROM bytes or unnecessary second-player game buttons.
module diamrun_jtframe_input_adapter_b190(
  input wire [3:0] cab_1p,
  input wire [3:0] coin,
  input wire [4:0] joystick1,
  output wire [7:0] system_port,
  output wire [7:0] p1_port,
  output wire [7:0] p2_port
);
  diamrun_inputs u_mame_ports (
    .start1(~cab_1p[0]), .start2(~cab_1p[1]),
    .coin1(~coin[0]), .coin2(~coin[1]),
    .p1_right(~joystick1[0]), .p1_left(~joystick1[1]),
    .p1_down(~joystick1[2]), .p1_up(~joystick1[3]),
    .p1_action(~joystick1[4]),
    .system_port(system_port),
    .p1_port(p1_port),
    .p2_port(p2_port)
  );
endmodule
