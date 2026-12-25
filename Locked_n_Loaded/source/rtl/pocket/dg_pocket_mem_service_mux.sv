// Shared service mux for legacy runtime fabric, direct DVI ROM port and
// segmented loader. All issuers hold req/payload until one done pulse.
// The system supervisor must quiesce runtime before asserting load_mode.
// A change of mode never cancels an in-flight request; no new runtime request
// can start during load_mode. Round-robin runtime arbitration.
module dg_pocket_mem_service_mux(
 input wire clk,reset,load_mode,
 input wire [2:0] req,wr,
 input wire [74:0] addr_bus,input wire [8:0] words_bus,
 input wire [191:0] wdata_bus,input wire [23:0] mask_bus,
 output wire loader_ready,output wire idle,
 output reg [2:0] done,fault,output reg [63:0] rdata,
 output reg backend_req,backend_write,output reg [24:0] backend_addr,
 output reg [2:0] backend_words,output reg [63:0] backend_wdata,
 output reg [7:0] backend_mask,
 input wire backend_ready,backend_done,backend_fault,input wire [63:0] backend_rdata
);
 reg [1:0] owner;reg last_runtime,wait_drop;
 reg [1:0] selected;reg found;
 always @* begin
  found=0;selected=0;
  if(load_mode)begin found=req[2];selected=2;end
  else if(req[0]||req[1])begin
   found=1;selected=req[0]&&req[1]?(last_runtime?2'd0:2'd1):(req[0]?2'd0:2'd1);
  end
 end
 assign idle=!backend_req&&!wait_drop;
 // Ready does not depend on loader req; loader uses this to issue its first request.
 assign loader_ready=idle&&backend_ready&&load_mode&&!reset;
 always @(posedge clk)begin
  done<=0;fault<=0;
  if(reset)begin owner<=0;last_runtime<=1;wait_drop<=0;backend_req<=0;
   backend_write<=0;backend_addr<=0;backend_words<=0;backend_wdata<=0;backend_mask<=0;rdata<=0;
  end else if(backend_req)begin
   if(backend_done)begin
    backend_req<=0;done[owner]<=1;fault[owner]<=backend_fault;
    rdata<=backend_fault?64'd0:backend_rdata;wait_drop<=1;
    if(owner!=2)last_runtime<=owner[0];
   end
  end else if(wait_drop)begin
   if(!req[owner])wait_drop<=0;
  end else if(found&&backend_ready)begin
   owner<=selected;backend_req<=1;backend_write<=wr[selected];
   backend_addr<=addr_bus[selected*25+:25];backend_words<=words_bus[selected*3+:3];
   backend_wdata<=wdata_bus[selected*64+:64];backend_mask<=mask_bus[selected*8+:8];
  end
 end
endmodule
