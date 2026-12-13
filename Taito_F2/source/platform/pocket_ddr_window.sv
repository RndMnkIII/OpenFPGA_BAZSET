// Isolated Pocket address translation experiment; not a memory controller.
// Byte addresses; source interface has 64-bit beats. No save-state region.
module pocket_ddr_window (
    input wire [31:0] logical_addr,
    input wire [7:0] burst_beats,
    output reg [24:0] physical_addr,
    output reg valid
);
    localparam [31:0] FB_LOGICAL = 32'h38000000;
    localparam [31:0] SPR_LOGICAL = 32'h38100000;
    localparam [31:0] FB_BYTES = 32'h00080000;
    localparam [31:0] SPR_BYTES = 32'h00800000;
    localparam [24:0] FB_PHYSICAL = 25'h1500000;
    localparam [24:0] SPR_PHYSICAL = 25'h1580000;
    wire [32:0] end_exclusive = {1'b0,logical_addr}+{22'd0,burst_beats,3'b000};
    always @* begin
        physical_addr = 0;
        valid = 0;
        if (burst_beats != 0 && logical_addr[2:0] == 0) begin
            if (logical_addr >= FB_LOGICAL && end_exclusive <= {1'b0,FB_LOGICAL}+FB_BYTES) begin
                physical_addr = FB_PHYSICAL + 25'(logical_addr-FB_LOGICAL);
                valid = 1;
            end else if (logical_addr >= SPR_LOGICAL && end_exclusive <= {1'b0,SPR_LOGICAL}+SPR_BYTES) begin
                physical_addr = SPR_PHYSICAL + 25'(logical_addr-SPR_LOGICAL);
                valid = 1;
            end
        end
    end
endmodule
