`default_nettype none
// First and latest sustained bus waits; all inputs must share clk.
module gp2_stall_history(
 input wire clk, reset, active, as_n, dtack_n, rw_n, uds_n, lds_n,
 input wire [2:0] fc, input wire [23:1] addr, input wire [23:0] selects,
 output reg first_valid, latest_valid, output reg [23:0] first_addr, latest_addr,
 output reg [23:0] first_selects, latest_selects, output reg [7:0] first_controls, latest_controls,
 output reg [15:0] latest_age, output reg latest_age_saturated,
input wire [4:0] ack_sources_n, output reg [4:0] first_ack_sources_n, latest_ack_sources_n
);
 reg [15:0] age;
 reg captured;
 wire waiting = active && !as_n && dtack_n;
 always @(posedge clk) begin
  if (reset) begin
   age<=0; captured<=0; first_valid<=0; latest_valid<=0;
   first_addr<=0; latest_addr<=0; first_selects<=0; latest_selects<=0;
   first_controls<=0; latest_controls<=0; first_ack_sources_n<=0; latest_ack_sources_n<=0; latest_age<=0; latest_age_saturated<=0;
  end else if (!waiting) begin age<=0; captured<=0; end
  else begin
   if (age != 16'hffff) age<=age+1'b1;
   if (!captured && age==16'd255) begin
    captured<=1; latest_ack_sources_n<=ack_sources_n; latest_valid<=1; latest_addr<={addr,1'b0}; latest_selects<=selects;
    latest_controls<={1'b0,fc,rw_n,uds_n,lds_n,dtack_n}; latest_age<=16'd256; latest_age_saturated<=0;
    if (!first_valid) begin
     first_ack_sources_n<=ack_sources_n; first_valid<=1; first_addr<={addr,1'b0}; first_selects<=selects;
     first_controls<={1'b0,fc,rw_n,uds_n,lds_n,dtack_n};
    end
   end else if (captured) begin
    if (age==16'hffff) begin latest_age<=16'hffff; latest_age_saturated<=1; end
    else latest_age<=age+1'b1;
   end
  end
 end
endmodule
`default_nettype wire
