// Single-line adapter for the donor SDRAM controller's aligned 32-bit bursts.
// The two constituent 16-bit words are in [15:0] then [31:16]. One client
// outstanding; hold backend request until accepted. All endpoints synchronous
// here; physical clock crossing and backend-reset flush are separate contracts.
module pocket_wordpair_cache(
 input wire clk,reset,
 input wire req,input wire [15:0] addr,
 output wire ready,valid,output wire [15:0] data,
 output wire burst_req,output wire [14:0] burst_addr,
 input wire burst_ready,burst_valid,input wire [31:0] burst_data,
 output reg fault
);
 localparam IDLE=0,ISSUE=1,WAIT=2;
 reg [1:0] state;
 reg cache_valid,selected_half;
 reg [14:0] tag,requested;
 reg [31:0] line;
 wire hit=cache_valid&&tag==addr[15:1];
 assign ready=!reset&&!fault&&state==IDLE;
 wire accept=req&&ready;
 assign burst_req=!reset&&!fault&&state==ISSUE;
 assign burst_addr=requested;
 wire response=burst_valid&&(state==WAIT||(burst_req&&burst_ready));
 assign valid=!reset&&!fault&&((accept&&hit)||response);
 assign data=(accept&&hit)?(addr[0]?line[31:16]:line[15:0]):
                         (selected_half?burst_data[31:16]:burst_data[15:0]);
 always @(posedge clk) begin
  if(reset)begin state<=IDLE;cache_valid<=0;selected_half<=0;tag<=0;requested<=0;line<=0;fault<=0;end
  else if(!fault)begin
   if(burst_valid&&!response)fault<=1;
   if(accept&&!hit)begin requested<=addr[15:1];selected_half<=addr[0];state<=ISSUE;end
   else if(response)begin cache_valid<=1;tag<=requested;line<=burst_data;state<=IDLE;end
   else if(burst_req&&burst_ready)state<=WAIT;
  end
 end
endmodule
