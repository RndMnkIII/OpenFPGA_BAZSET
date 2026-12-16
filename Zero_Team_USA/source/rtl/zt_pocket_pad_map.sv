// Generic digital APF gamepad-to-active-high joystick mapper.
// APF digital controller key words must already be coherent in the consumer
// clock domain. No debounce, CDC or game state is owned by this adapter.
// Defaults: A attack, B jump, Select credit, Start start, R pause,
// player 1 X service credit and Y service test ONLY when service_enable.
// Match Pocket input metadata to these parameter choices.
// APF controller-type nibble is authoritative: built-in player 1, dock
// digital/analog gamepads allowed; absent/keyboard/mouse/reserved neutral.
module zt_pocket_pad_map #(
    parameter integer ATTACK_BIT         = 4,
    parameter integer JUMP_BIT           = 5,
    parameter integer PAUSE_BIT          = 9,
    parameter integer COIN_BIT           = 14,
    parameter integer START_BIT          = 15,
    parameter integer SERVICE_CREDIT_BIT = 6,
    parameter integer SERVICE_TEST_BIT   = 7
) (
    input  wire        enable,
    input  wire        service_enable,
    input  wire [31:0] pad1,
    input  wire [31:0] pad2,
    input  wire [31:0] pad3,
    input  wire [31:0] pad4,
    output wire [15:0] joy0,
    output wire [15:0] joy1,
    output wire [15:0] joy2,
    output wire [15:0] joy3
);
    function automatic [15:0] map_pad;
        input [31:0] pad;
        input is_p1;
        input enabled;
        input service_enabled;
        begin
            map_pad = 16'b0;
            if (enabled &&
                ((is_p1 && pad[31:28] == 4'd1) ||
                 pad[31:28] == 4'd2 || pad[31:28] == 4'd3)) begin
                map_pad[0]  = pad[3]; // right
                map_pad[1]  = pad[2]; // left
                map_pad[2]  = pad[1]; // down
                map_pad[3]  = pad[0]; // up
                map_pad[4]  = pad[ATTACK_BIT];
                map_pad[5]  = pad[JUMP_BIT];
                map_pad[10] = pad[START_BIT];
                map_pad[11] = pad[COIN_BIT];
                map_pad[12] = pad[PAUSE_BIT];
                if (is_p1 && service_enabled) begin
                    map_pad[13] = pad[SERVICE_CREDIT_BIT];
                    map_pad[14] = pad[SERVICE_TEST_BIT];
                end
            end
        end
    endfunction

    assign joy0 = map_pad(pad1, 1'b1, enable, service_enable);
    assign joy1 = map_pad(pad2, 1'b0, enable, service_enable);
    assign joy2 = map_pad(pad3, 1'b0, enable, service_enable);
    assign joy3 = map_pad(pad4, 1'b0, enable, service_enable);
endmodule
