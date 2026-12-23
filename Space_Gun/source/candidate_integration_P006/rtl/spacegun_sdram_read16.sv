// Single-beat SDRAM reader. byte_addr is region-local; BASE is its flat SDRAM byte base.
module spacegun_sdram_read16 #(
    parameter logic [26:0] BASE = 27'h000000
)(
    input  logic clk, reset,
    input  logic read_req,
    input  logic [26:0] byte_addr,
    output logic [15:0] read_data,
    output logic read_ack,
    output logic [24:1] sdram_addr,
    output logic sdram_req,
    input  logic [15:0] sdram_dout,
    input logic sdram_ack
);
    logic busy, done;
    logic [24:1] held_addr;
    assign sdram_addr = held_addr;
    // The outstanding request itself holds the toggle until completion.
    assign read_ack = busy && (sdram_ack == sdram_req);

    always_ff @(posedge clk) begin
        if (reset) begin
            busy <= 1'b0; done <= 1'b0; sdram_req <= 1'b0;
            held_addr <= '0; read_data <= '0;
        end else if (done && !read_req) begin
            done <= 1'b0;
        end else if (!busy && !done && read_req) begin
            held_addr <= 24'((byte_addr + BASE) >> 1);
            sdram_req <= ~sdram_req;
            busy <= 1'b1;
        end else if (read_ack) begin
            read_data <= {sdram_dout[7:0], sdram_dout[15:8]};
            busy <= 1'b0;
            done <= 1'b1;
        end
    end
endmodule
