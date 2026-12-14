// SPDX-License-Identifier: GPL-3.0-or-later
// M77 four-way joystick gate for MiSTer 8-way controllers.
// Inputs are active-low {UP,DOWN,LEFT,RIGHT}, just like MAME.
module jtkick_4way(
    input         rst,
    input         clk,
    input  [3:0]  raw,
    output [3:0]  clean
);

wire h_valid = raw[0] ^ raw[1]; // one and only one direction on X
wire v_valid = raw[2] ^ raw[3]; // one and only one direction on Y
reg last_horizontal;

// Preserve the last unambiguous axis while the pad enters a diagonal.
// For an ambiguous simultaneous diagonal from neutral, horizontal wins.
// Opposing directions neutralize their axis rather than cancel unpredictably.
always @(posedge clk or posedge rst) begin
    if (rst)
        last_horizontal <= 1'b1;
    else if (h_valid && !v_valid)
        last_horizontal <= 1'b1;
    else if (v_valid && !h_valid)
        last_horizontal <= 1'b0;
end

assign clean[1:0] = h_valid && (!v_valid || last_horizontal) ? raw[1:0] : 2'b11;
assign clean[3:2] = v_valid && (!h_valid || !last_horizontal) ? raw[3:2] : 2'b11;

endmodule
