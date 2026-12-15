// Generic single-clock boot-stream contract; no game logic or ROM content.
// Start/end are command beats, mutually exclusive with byte writes.
module arcade_stream_guard #(
  parameter integer PAYLOAD_BYTES = 64,
  parameter integer ADDR_W = 16
)(
  input wire clk, reset_n, start, finish, abort_load, valid,
  input wire [ADDR_W-1:0] addr,
  input wire [7:0] data,
  output wire write_enable,
  output wire [ADDR_W-1:0] write_addr,
  output wire [7:0] write_data,
  output reg loading, loaded, failed,
  output wire game_reset
);
  localparam integer CW=(PAYLOAD_BYTES<2)?1:$clog2(PAYLOAD_BYTES+1);
  localparam [CW-1:0] LIMIT=CW'(PAYLOAD_BYTES);
  reg [CW-1:0] count;
  wire [ADDR_W:0] extended_count=(ADDR_W+1)'(count);
  wire legal_byte = loading && !failed && (count < LIMIT) && ({1'b0,addr} == extended_count);
  assign write_enable = reset_n && valid && legal_byte && !start && !finish && !abort_load;
  assign write_addr = addr;
  assign write_data = data;
  assign game_reset = !reset_n || !loaded || loading || failed;
  always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
      count<=0; loading<=0; loaded<=0; failed<=0;
    end else if (abort_load) begin
      count<=0; loading<=0; loaded<=0; failed<=1;
    end else if (start) begin
      count<=0; loading<=!(finish||valid); loaded<=0; failed<=finish||valid;
    end else if (finish) begin
      loaded<=loading && !failed && !valid && count==LIMIT;
      failed<=!(loading && !failed && !valid && count==LIMIT);
      loading<=0;
    end else if (valid) begin
      if (legal_byte) count<=count+1'b1;
      else begin failed<=1; loaded<=0; loading<=0; end
    end
  end
endmodule


