// GENERATED CANDIDATE; not selected by production QSF.
// Experimental bank-parallel backend. Independent logical request routers,
// one fair arbiter per physical chip, one PSRAM guard/shadow per die pair.
// All clients hold request/payload through their own done; no host policy here.
module dg_pocket_parallel_backend_rowtail_p005 #(parameter integer N=4, parameter [4*N-1:0] CLIENT_BANK_MASKS={4*N{1'b1}}, parameter bit FAST_OTHER_GAP=0)(
 input wire clk,cold_reset,
 input wire [N-1:0] req,write,
 input wire [N*25-1:0] addr,input wire [N*3-1:0] words,
 input wire [N*64-1:0] wdata,input wire [N*8-1:0] mask,
 output wire [N-1:0] ready,done,fault,output wire [N*64-1:0] rdata,
 output wire [3:0] phy_req,phy_write,output wire [99:0] phy_addr,
 output wire [11:0] phy_words,output wire [255:0] phy_wdata,
 output wire [31:0] phy_mask,input wire [3:0] phy_done,phy_fault,input wire [255:0] phy_rdata
);
 localparam integer IW=(N>1)?$clog2(N):1;
 wire [3:0] rreq [0:N-1],rdone[0:N-1],rfault[0:N-1];
 wire [N-1:0] rwrite;
 wire [24:0] raddr [0:N-1];wire [2:0] rwords[0:N-1];
 wire [63:0] rwdata[0:N-1];wire [7:0] rmask[0:N-1];
 wire [255:0] bank_rdata;
 genvar c,b;
 generate for(c=0;c<N;c=c+1)begin:client
  dg_pocket_mem_router_rowtail_p005 #(.BANK_MASK(CLIENT_BANK_MASKS[4*c+:4]),.FAST_GFX(c==2 && CLIENT_BANK_MASKS[4*c+:4]==4'b0001)) router(.clk(clk),.reset(cold_reset),
   .req(req[c]),.write(write[c]),.addr(addr[c*25+:25]),.words(words[c*3+:3]),
   .wdata(wdata[c*64+:64]),.mask(mask[c*8+:8]),.ready(ready[c]),.done(done[c]),
   .fault(fault[c]),.rdata(rdata[c*64+:64]),.bank_req(rreq[c]),.bank_write(rwrite[c]),
   .bank_addr(raddr[c]),.bank_words(rwords[c]),.bank_wdata(rwdata[c]),.bank_mask(rmask[c]),
   .bank_done(rdone[c]),.bank_fault(rfault[c]),.bank_rdata(bank_rdata));
 end
 for(b=0;b<4;b=b+1)begin:bank
  localparam IDLE=0,BUSY=1,GAP=2;
  reg [1:0] state;
  reg [IW-1:0] owner,choice;
  reg [N-1:0] rr_mask;
  wire [N-1:0] reqs,eligible;
  for(c=0;c<N;c=c+1)begin:reqbits
   assign reqs[c]=rreq[c][b];
  end
  assign eligible=|(reqs&rr_mask)?reqs&rr_mask:reqs;
  wire found=|reqs;
  integer i;
  always @* begin
   choice=0;
   for(i=N-1;i>=0;i=i-1)
    if(eligible[i])choice=IW'(i);
  end
  wire b_req=state==BUSY&&!cold_reset;
  wire b_done,b_fault,b_ready;
  // Q012: each bank has three actual clients in the production memory map.
  // OR selected owner payload only over structurally reachable inputs.
  wire [100:0] owner_payload[0:N-1];
  reg [100:0] selected_payload;
  integer payload_i;
  for(c=0;c<N;c=c+1)begin:payload
   if(CLIENT_BANK_MASKS[4*c+b])
    assign owner_payload[c]={101{owner==IW'(c)}}&{rwrite[c],raddr[c],rwords[c],rwdata[c],rmask[c]};
   else assign owner_payload[c]=0;
  end
  always @* begin
   selected_payload=0;
   for(payload_i=0;payload_i<N;payload_i=payload_i+1)
    selected_payload=selected_payload|owner_payload[payload_i];
  end
  wire b_write;
  wire [24:0] b_addr;
  wire [2:0] b_words;
  wire [63:0] b_wdata;
  wire [7:0] b_mask;
  assign {b_write,b_addr,b_words,b_wdata,b_mask}=selected_payload;
  for(c=0;c<N;c=c+1)begin:ack
   assign rdone[c][b]=CLIENT_BANK_MASKS[4*c+b]&&b_req&&owner==IW'(c)&&b_done;
   assign rfault[c][b]=CLIENT_BANK_MASKS[4*c+b]&&b_req&&owner==IW'(c)&&b_fault;
  end
  always @(posedge clk) begin
   if(cold_reset)begin state<=IDLE;owner<=0;rr_mask<={N{1'b1}};end
   else case(state)
    IDLE:if(found&&b_ready)begin owner<=choice;state<=BUSY;end
    BUSY:if(b_done)begin rr_mask<=owner==IW'(N-1)?{N{1'b1}}:({N{1'b1}} << (owner+1));state<=GAP;end
    GAP:if(!b_done&&b_ready)begin
     // Low request/ACK gap has already occupied this complete
     // stage-clock cycle and b_ready proves receiver can accept.
     // Direct SRAM and idle PSRAM guards use the same safe grant
     // edge. Generic clients retain SDRAM-only Q154 by default.
     if((b==0||FAST_OTHER_GAP)&&found)begin owner<=choice;state<=BUSY;end
     else state<=IDLE;
    end
    default:state<=IDLE;
   endcase
  end
  if(b==1||b==2)begin:guarded
   wire [22:0] native_addr;
   dg_pocket_psram_guard #(.FAST_ORDINARY(1)) guard(.clk(clk),.cold_reset(cold_reset),.req(b_req),.write(b_write),
    .addr(b_addr),.words(b_words),.wdata(b_wdata),.mask(b_mask),.ready(b_ready),
    .done(b_done),.fault(b_fault),.rdata(bank_rdata[64*b+:64]),
    .native_req(phy_req[b]),.native_write(phy_write[b]),.native_addr(native_addr),
    .native_words(phy_words[3*b+:3]),.native_wdata(phy_wdata[64*b+:64]),.native_mask(phy_mask[8*b+:8]),
    .native_done(phy_done[b]),.native_fault(phy_fault[b]),.native_rdata(phy_rdata[64*b+:64]));
   assign phy_addr[25*b+:25]={2'b0,native_addr};
  end else begin:direct
   assign b_ready=!phy_done[b];
   assign phy_req[b]=b_req;assign phy_write[b]=b_write;
   assign phy_addr[25*b+:25]=b_addr;assign phy_words[3*b+:3]=b_words;
   assign phy_wdata[64*b+:64]=b_wdata;assign phy_mask[8*b+:8]=b_mask;
   assign b_done=phy_done[b];assign b_fault=phy_fault[b];
   assign bank_rdata[64*b+:64]=phy_rdata[64*b+:64];
  end
 end endgenerate
endmodule
