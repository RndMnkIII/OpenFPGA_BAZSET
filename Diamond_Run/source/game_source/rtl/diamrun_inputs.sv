// Diamond Run, 1989 KH Video. Original single action + 4-way P1 port.
// Pinned MAME src/mame/capcom/gng.cpp diamrun INPUT_PORTS_START.
// Input booleans 1 = button held; CPU port bits are active-LOW.
// Arbitration for digital diagonals is a provisional FPGA/host policy and is
// NOT a claim about the physical four-way mechanical stick or MAME host.
module diamrun_inputs (
    input  wire start1,
    input  wire start2,
    input  wire coin1,
    input  wire coin2,
    input  wire p1_right,
    input  wire p1_left,
    input  wire p1_down,
    input  wire p1_up,
    input  wire p1_action,
    output wire [7:0] system_port,
    output wire [7:0] p1_port,
    output wire [7:0] p2_port
);
    // Both directions on the same axis cancel. Horizontal wins simultaneous
    // vertical and horizontal; this is a *provisional* 4-way conversion for
    // modern digital controllers, not measured KH Video joystick behavior.
    wire r = p1_right && !p1_left;
    wire l = p1_left  && !p1_right;
    wire d = p1_down  && !p1_up;
    wire u = p1_up    && !p1_down;
    wire horizontal = r || l;
    wire go_down = d && !horizontal;
    wire go_up   = u && !horizontal;
    assign system_port = {~coin2,~coin1,4'b1111,~start2,~start1};
    assign p1_port = {3'b111,~p1_action,~go_up,~go_down,~l,~r};
    assign p2_port = 8'hff; // MAME: P2 has no defined gameplay inputs
endmodule
