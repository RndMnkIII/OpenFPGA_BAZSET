// Space Gun digital aim fallback, adapted from the tested per-vblank
// Operation Thunderbolt joygun pattern. Player cursors are independent.
// Coordinates here are SCREEN coordinates; Space Gun inverts X at the
// ADC connection to match MAME's PORT_REVERSE cabinet input.
module spacegun_joypad_aim (
    input wire clk,
    input wire reset,
    input wire vblank,
    input wire [3:0] p1_dirs,  // MiSTer R,L,D,U = bits 0,1,2,3
    input wire [3:0] p2_dirs,
    input wire [1:0] speed,    // high,highest,lowest,low
    input wire p1_mouse_moved,
    input tri0 p1_analog_reclaim, p2_analog_reclaim,
    output reg p1_selected,
    output reg p2_selected,
    output reg [7:0] p1_x,
    output reg [7:0] p1_y,
    output reg [7:0] p2_x,
    output reg [7:0] p2_y
);
    reg vblank_d;
    wire frame_ce = vblank && !vblank_d;
    wire [7:0] step = (speed == 2'd1) ? 8'd9 :
                      (speed == 2'd2) ? 8'd3 :
                      (speed == 2'd3) ? 8'd5 : 8'd7;
    // Shared 9-bit two's-complement deltas; each direction uses the same
    // widened adder. Since steps are 3..9, bit8 denotes unsigned overflow
    // (forward) or modular underflow (backward), never a valid coordinate.
    wire [8:0] step_pos = {1'b0,step};
    wire [8:0] step_neg = (speed == 2'd1) ? 9'd503 :
                          (speed == 2'd2) ? 9'd509 :
                          (speed == 2'd3) ? 9'd507 : 9'd505;
    function automatic [7:0] step_axis(input [7:0] pos, input backwards);
        reg [8:0] sum;
        begin
            sum = {1'b0,pos} + (backwards ? step_neg : step_pos);
            step_axis = sum[8] ? (backwards ? 8'd0 : 8'hff) : sum[7:0];
        end
    endfunction
    always @(posedge clk) begin
        if (reset) begin
            vblank_d <= vblank;
            p1_x <= 8'd128; p1_y <= 8'd128;
            p2_x <= 8'd128; p2_y <= 8'd128;
            p1_selected <= 1'b0; p2_selected <= 1'b0;
        end else begin
            vblank_d <= vblank;
            // Mouse motion reclaims P1 only until the next D-pad movement.
            if (|p1_dirs) p1_selected <= 1'b1;
            if (|p2_dirs) p2_selected <= 1'b1;
            // A pointing device wins even if the host synthesizes D-pad bits.
            if (p1_mouse_moved || p1_analog_reclaim) p1_selected <= 1'b0;
            if (p2_analog_reclaim) p2_selected <= 1'b0;
            if (frame_ce) begin
                // Exact case: unknown/opposing direction pairs hold position.
                case ({p1_dirs[1],p1_dirs[0]})
                    2'b10,2'b01: p1_x <= step_axis(p1_x,p1_dirs[1]);
                    default: ;
                endcase
                // Exact case: unknown/opposing direction pairs hold position.
                case ({p1_dirs[3],p1_dirs[2]})
                    2'b10,2'b01: p1_y <= step_axis(p1_y,p1_dirs[3]);
                    default: ;
                endcase
                // Exact case: unknown/opposing direction pairs hold position.
                case ({p2_dirs[1],p2_dirs[0]})
                    2'b10,2'b01: p2_x <= step_axis(p2_x,p2_dirs[1]);
                    default: ;
                endcase
                // Exact case: unknown/opposing direction pairs hold position.
                case ({p2_dirs[3],p2_dirs[2]})
                    2'b10,2'b01: p2_y <= step_axis(p2_y,p2_dirs[3]);
                    default: ;
                endcase
            end
        end
    end
endmodule
