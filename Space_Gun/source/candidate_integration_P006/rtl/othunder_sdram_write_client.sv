// Single-byte download writer for the MiSTer 3-port SDRAM controller.
// One request remains asserted (req != ack) until the controller acknowledges
// it. The client therefore cannot overwrite a pending transaction or lose a
// byte at the SDRAM interface.
module othunder_sdram_write_client #(
    parameter logic [26:0] BASE = 27'h000000
)(
    input  logic        clk,
    input  logic        reset,
    input  logic        wr,
    input  logic [26:0] byte_addr,
    input  logic [7:0]  data,
    output logic        ready,
    input  logic        ack,
    output logic [24:1] sdram_addr,
    output logic        wrl,
    output logic        wrh,
    output logic [15:0] din,
    output logic        req
);
    logic pending;
    logic ack_seen;
    logic [26:0] held_addr;
    logic [7:0] held_data;

    assign ready = !pending;
    assign sdram_addr = held_addr[24:1];
    assign wrl = pending && !held_addr[0];
    assign wrh = pending &&  held_addr[0];
    assign din = held_addr[0] ? {held_data, 8'h00} : {8'h00, held_data};
    assign req = pending ? ~ack_seen : ack_seen;

    always_ff @(posedge clk) begin
        if (reset) begin
            pending <= 1'b0;
            ack_seen <= 1'b0;
            held_addr <= '0;
            held_data <= '0;
        end else begin
            if (pending && (ack == req)) begin
                pending <= 1'b0;
                ack_seen <= ack;
            end else if (!pending && wr) begin
                held_addr <= byte_addr - BASE;
                held_data <= data;
                pending <= 1'b1;
            end
        end
    end
endmodule
