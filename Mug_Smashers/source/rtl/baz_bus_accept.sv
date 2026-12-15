// Generic synchronous one-transaction bridge; held strobes never retrigger writes.
// Endpoint ready/data must correspond to current request. Reset aborts pending access.
module baz_bus_accept(
  input logic clk, rst, cycle, read_cycle,
  input logic [15:0] endpoint_data,
  input logic endpoint_ready,
  output logic requesting, commit, dtack_n,
  output logic [15:0] cpu_data
);
  logic completed;
  assign requesting = cycle && !completed && !rst;
  assign commit = requesting && endpoint_ready;
  assign dtack_n = !(completed && cycle && !rst);
  always_ff @(posedge clk) begin
    if(rst) begin completed<=0; cpu_data<=16'hffff; end
    else if(!cycle) completed<=0;
    else if(commit) begin
      completed<=1;
      if(read_cycle) cpu_data<=endpoint_data;
    end
  end
endmodule
