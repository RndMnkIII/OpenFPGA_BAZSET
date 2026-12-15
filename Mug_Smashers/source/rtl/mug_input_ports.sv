// Physical input and DIP mapper. Reference: MAME mugsmash.cpp
// BSD-3-Clause blob 1470ccf9ea7d1705f2a5aa6e2e16385554bff8fb.
// P1/P2 controls are asserted high on input:
//   [0]right [1]left [2]up [3]down [4]B1 [5]B2 [6]B3 [7]start
// Coin input [0]=coin1, [1]=coin2, both asserted high.
// SW1/SW2 vectors are physical active-low/raw switch levels;
// bit[0] is DIP1, bit[7] DIP8. Default raw bytes are E1/DA.
// DIP bits are not inverted/normalized again by this mapper.
// Port selected by 68000 byte address bits [2:1].
module mug_input_ports (
    input logic [1:0] port_sel,
    input logic [7:0] p1_pressed,
    input logic [7:0] p2_pressed,
    input logic [1:0] coin_pressed,
    input logic [7:0] sw1_n,
    input logic [7:0] sw2_n,
    output logic [15:0] port_data
);
    always_comb begin
        port_data = 16'hffff;
        case (port_sel)
            2'd0: begin
                port_data[7:0] = ~p1_pressed;
                port_data[9:8] = ~coin_pressed;
                port_data[13:12] = sw1_n[7:6];
            end
            2'd1: begin
                port_data[7:0] = ~p2_pressed;
                port_data[13:8] = sw1_n[5:0];
            end
            2'd2: port_data[13:8] = sw2_n[5:0];
            2'd3: port_data[9:8] = sw2_n[7:6];
            default: port_data = 16'hffff;
        endcase
    end
endmodule
