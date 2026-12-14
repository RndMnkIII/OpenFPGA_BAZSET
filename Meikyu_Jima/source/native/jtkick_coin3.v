// SPDX-License-Identifier: GPL-3.0-or-later
// Kickle Cubicle M77: MAME specifies PORT_IMPULSE(19) for Coin 3.
// Coin 1 and Coin 2 remain direct physical coin inputs.
module jtkick_coin3(
    input wire clk,
    input wire rst,
    input wire LVBL,
    input wire coin3_n,        // physical active-low momentary input
    output wire coin3_game_n  // active-low fixed-width game input
);
    reg previous_lvbl;
    reg armed;
    reg [4:0] frames_left;

    assign coin3_game_n = (frames_left == 5'd0);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            previous_lvbl <= 1'b1;
            armed <= 1'b1;
            frames_left <= 5'd0;
        end else begin
            previous_lvbl <= LVBL;
            // Consume every downstroke, including those ignored while an
            // earlier coin impulse is active. This prevents a second coin
            // appearing later if a mid-pulse re-press remains held.
            armed <= coin3_n;
            if (!coin3_n && armed && frames_left == 5'd0) begin
                // One accepted physical press emits one 19-frame pulse.
                frames_left <= 5'd19;
            end else if (previous_lvbl && !LVBL && frames_left != 5'd0) begin
                // Advance only at the native game's frame boundary.
                frames_left <= frames_left - 5'd1;
            end
        end
    end
endmodule
