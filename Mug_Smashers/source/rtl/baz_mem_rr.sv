// Generic parameterized-client, single-outstanding synchronous 16-bit memory arbiter.
// All interfaces share clk. Clients hold req, address, write, we and wdata
// until ack, then must deassert req for >=1 sampled cycle before reissuing.
// Backend holds ack/data for the request through response capture. It may
// keep ack high after req drops, but must return ack low before next request.
module baz_mem_rr #(
 parameter integer ADDR_W=24,
 parameter integer CLIENTS=4
)(
 input  logic                     clk,rst,
 input  logic [CLIENTS-1:0]       c_req,c_write,
 input  logic [CLIENTS*ADDR_W-1:0]      c_addr,
 input  logic [CLIENTS*2-1:0]     c_we,
 input  logic [CLIENTS*16-1:0]    c_wdata,
 output logic [CLIENTS-1:0]       c_ack,
 // Valid ONLY for the corresponding asserted c_ack.
 output logic [CLIENTS*16-1:0]    c_rdata,
 output logic                     mem_req,mem_write,
 output logic [ADDR_W-1:0]        mem_addr,
 output logic [1:0]               mem_we,
 output logic [15:0]              mem_wdata,
 input  logic                     mem_ack,
 input  logic [15:0]              mem_rdata
);
 typedef enum logic [1:0] {IDLE, BUSY, ACK_HELD} state_t;
 state_t state;
 localparam integer IW=CLIENTS>1?$clog2(CLIENTS):1;
 logic [IW-1:0] rr, owner, choice,candidate;
 integer candidate_int;
 logic found;
 logic [15:0] response;
 integer i;
 always_comb begin
   choice=rr;
   found=1'b0;
   candidate=rr;
   candidate_int=0;
   for(i=0;i<CLIENTS;i=i+1) begin
     candidate_int=int'(rr)+i;
     if(candidate_int>=CLIENTS) candidate_int=candidate_int-CLIENTS;
     candidate=IW'(candidate_int);
     if(!found && c_req[candidate]) begin
       found=1'b1;
       choice=candidate;
     end
   end
 end
 always_comb begin
   mem_req=(state==BUSY);
   c_ack='0;
   if(state==ACK_HELD) c_ack[owner]=1'b1;
   c_rdata={CLIENTS{response}};
 end
 always_ff @(posedge clk) begin
   if(rst) begin
     state<=IDLE;
     rr<=0;
     owner<=0;
     mem_write<=0;
     mem_addr<='0;
     mem_we<=0;
     mem_wdata<=0;
     response<=0;
   end else case(state)
     IDLE: begin
       // Do not accept a new transaction while a stale backend ack remains.
       if(!mem_ack && found) begin
         owner<=choice;
         mem_write<=c_write[choice];
         mem_addr<=c_addr[choice*ADDR_W+:ADDR_W];
         mem_we<=c_we[choice*2+:2];
         mem_wdata<=c_wdata[choice*16+:16];
         state<=BUSY;
       end
     end
     BUSY: begin
       if(mem_ack) begin
         response<=mem_rdata;
         rr<=owner==IW'(CLIENTS-1)?'0:owner+1'b1;
         state<=ACK_HELD;
       end
     end
     ACK_HELD: begin
       if(!c_req[owner]) state<=IDLE;
     end
     default:state<=IDLE;
   endcase
 end
endmodule
