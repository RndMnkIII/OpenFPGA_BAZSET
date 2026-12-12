// Generic single-clock boot-stream contract; no game logic or ROM content.
// Start/end are command beats, mutually exclusive with byte writes.
module arcade_stream_guard #(
  parameter integer PAYLOAD_BYTES = 64,
  parameter integer ADDR_W = 16,
  parameter CHECK_CRC=0, parameter [31:0] EXPECTED_CRC=0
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
  reg [ADDR_W:0] count;
  reg [31:0] crc_state;
  function automatic [31:0] crc_step(input [31:0] prev,input [7:0] byte_in);
    reg [31:0] c; integer k;
    begin c=prev^{24'b0,byte_in};
      for(k=0;k<8;k=k+1)c=(c>>1)^(c[0]?32'hedb88320:32'd0);
      crc_step=c;
    end
  endfunction
  wire checksum_ok=!CHECK_CRC || ((~crc_state)==EXPECTED_CRC);
  wire legal_byte = loading && !failed && (count < PAYLOAD_BYTES) && ({1'b0,addr} == count);
  assign write_enable = reset_n && valid && legal_byte && !start && !finish && !abort_load;
  assign write_addr = addr;
  assign write_data = data;
  assign game_reset = !reset_n || !loaded || loading || failed;
  always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
      count<=0; crc_state<=32'hffffffff; loading<=0; loaded<=0; failed<=0;
    end else if (abort_load) begin
      count<=0; crc_state<=32'hffffffff; loading<=0; loaded<=0; failed<=1;
    end else if (start) begin
      count<=0; crc_state<=32'hffffffff; loading<=!(finish||valid); loaded<=0; failed<=finish||valid;
    end else if (finish) begin
      loaded<=loading && !failed && !valid && count==PAYLOAD_BYTES && checksum_ok;
      failed<=!(loading && !failed && !valid && count==PAYLOAD_BYTES && checksum_ok);
      loading<=0;
    end else if (valid) begin
      if (legal_byte) begin count<=count+1'b1; if(CHECK_CRC) crc_state<=crc_step(crc_state,data); end
      else begin failed<=1; loaded<=0; loading<=0; end
    end
  end
endmodule

