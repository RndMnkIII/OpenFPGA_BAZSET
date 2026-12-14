// Optional board DIP override registers. Independent of ROM payload format.
// Host writes data, then commits via control; begin_load restores board defaults.
// Coherent 33-bit mailbox: no per-bit asynchronous DIP sampling.
module bazset_dip_host(
 input wire host_clk,sys_clk,async_reset,host_reset,begin_load,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_wdata,
 output wire select_read,output reg [31:0] bridge_rdata,
 output reg dip_override,output reg [31:0] dip_raw
);
 localparam [31:0] DATA=32'hf7000000,CONTROL=32'hf7000004;
 reg [31:0] shadow;
 reg [32:0] desired,tx;
 reg tx_valid;
 wire tx_ready,rx_valid;
 wire [32:0] rx;
 wire sys_reset;
 bazset_reset_release sys_rst(sys_clk,async_reset,sys_reset);
 assign select_read=bridge_addr==DATA||bridge_addr==CONTROL;
 always @* begin
  case(bridge_addr)
   DATA:bridge_rdata=shadow;
   CONTROL:bridge_rdata={31'd0,desired[32]};
   default:bridge_rdata=0;
  endcase
 end
 bazset_pcm_mailbox #(.WIDTH(33)) crossing(
  host_clk,sys_clk,async_reset,tx_valid,tx,tx_ready,rx_valid,rx,1'b1
 );
 always @(posedge host_clk)begin
  if(host_reset)begin
   shadow<=0;desired<=0;tx<=0;tx_valid<=0;
  end else begin
   if(begin_load)begin shadow<=0;desired<=0;end
   else if(bridge_wr)begin
    if(bridge_addr==DATA)shadow<=bridge_wdata;
    if(bridge_addr==CONTROL)desired<={bridge_wdata[0],shadow};
   end
   if(!tx_valid||tx_ready)begin
    tx_valid<=desired!=tx;
    if(desired!=tx)tx<=desired;
   end
  end
 end
 always @(posedge sys_clk or posedge sys_reset)begin
  if(sys_reset)begin dip_override<=0;dip_raw<=0;end
  else if(rx_valid)begin dip_override<=rx[32];dip_raw<=rx[31:0];end
 end
endmodule
