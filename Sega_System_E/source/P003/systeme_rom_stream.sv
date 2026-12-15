// System E fixed-layout byte stream. APF CDC and host admission are separate.
// The upstream SDRAM writer acknowledges a toggled request. Do not accept the
// next byte until physical write ACK, and never release reset before final drain.
module systeme_rom_stream (
 input wire clk, reset, begin_load, end_load,
 input wire valid, input wire [18:0] addr, input wire [7:0] data,
 output wire ready, output reg error=0, output reg complete=0,
 output reg [18:0] write_addr=0, output reg [7:0] write_data=0,
 output reg write_req=0, input wire write_ack,
 output reg local_we=0, output reg [18:0] local_addr=0, output reg [7:0] local_data=0,
 output wire load_active
);
 localparam integer SIZE=19'h4a004, PROG=19'h48000;
 reg active=0, busy=0;
 reg [19:0] count=0;
 assign ready=active&&!busy&&!error&&!complete&&count<SIZE;
 assign load_active=active||busy;
 always @(posedge clk) begin
  local_we<=0;
  if(reset)begin active<=0;busy<=0;count<=0;error<=0;complete<=0;write_req<=0;end
  else begin
   if(begin_load)begin
    if(active||busy||write_req!=write_ack)begin error<=1;complete<=0;end
    else begin active<=1;count<=0;error<=0;complete<=0;end
   end
   if(busy&&write_ack==write_req)begin busy<=0;count<=count+1;end
   if(valid&&ready)begin
    if(addr!=count[18:0])error<=1;
    else if(addr<PROG)begin write_addr<=addr;write_data<=data;write_req<=~write_req;busy<=1;end
    else begin local_we<=1;local_addr<=addr;local_data<=data;count<=count+1;end
   end
   if(end_load)begin
    if(active&&!busy&&!error&&count==SIZE&&!valid)begin complete<=1;active<=0;end
    else begin error<=1;complete<=0;end
   end
  end
 end
endmodule
