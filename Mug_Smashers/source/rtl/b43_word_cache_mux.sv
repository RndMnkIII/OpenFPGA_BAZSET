// Generic low-latency held-request immutable cache and bypass mux.
// Contract matches B32. Fall-through is allowed only when the entire old
// transaction has drained. First admission and direct ACK are combinational;
// latched ownership controls all subsequent cycles, including stale ACK.
// Upstream request must not depend combinationally on ACK; a sampled low
// separates distinct upstream transactions. Caller qualifies immutable reads
// and coordinates flush/reload before changing backing data.
module b43_word_cache_mux #(parameter integer ADDR_W=23)(
 input logic clk,rst,flush,u_req,u_eligible,u_write,
 input logic [ADDR_W-1:0] u_addr,
 input logic [1:0] u_we,
 input logic [15:0] u_wdata,
 output logic u_ack,
 output logic [15:0] u_rdata,
 output logic idle,
 output logic d_req,d_write,
 output logic [ADDR_W-1:0] d_addr,
 output logic [1:0] d_we,
 output logic [15:0] d_wdata,
 input logic d_ack,
 input logic [15:0] d_rdata
);
 typedef enum logic [2:0] {IDLE,CACHE,BYPASS,RESP,DRAIN} state_t;
 state_t state;
 logic [ADDR_W-1:0] held_addr,c_addr;
 logic held_write,abandoned,c_req,c_ack,c_d_req;
 logic [1:0] held_we;
 logic [15:0] held_wdata,response,c_data;
 wire cache_owned=(state==CACHE);
 wire bypass_owned=(state==BYPASS);
 wire ready=state==IDLE&&!d_ack&&!c_ack&&!c_d_req&&!rst;
 wire admit=ready&&u_req&&!flush;
 assign idle=ready&&!admit;
 wire admit_cache=admit&&u_eligible&&!u_write;
 wire admit_bypass=admit&&!admit_cache;
 wire direct_cache=cache_owned&&c_ack&&!abandoned;
 wire direct_bypass=bypass_owned&&d_ack&&!abandoned;
 assign c_req=(cache_owned||admit_cache)&&!rst;
 b43_immutable_word_cache8 #(.TAG_W(ADDR_W)) cache(
  .clk,.rst,.flush,.u_req(c_req),.u_addr(cache_owned?held_addr:u_addr),
  .u_ack(c_ack),.u_rdata(c_data),.d_req(c_d_req),.d_addr(c_addr),
  .d_ack(d_ack&&cache_owned),.d_rdata
 );
 assign u_ack=(state==RESP||direct_cache||direct_bypass)&&!rst;
 assign u_rdata=direct_cache?c_data:direct_bypass?d_rdata:response;
 assign d_req=!rst&&(bypass_owned||admit_bypass||(cache_owned&&c_d_req));
 assign d_write=bypass_owned?held_write:admit_bypass&&u_write;
 assign d_addr=bypass_owned?held_addr:admit_bypass?u_addr:c_addr;
 assign d_we=bypass_owned?held_we:admit_bypass?u_we:2'b00;
 assign d_wdata=bypass_owned?held_wdata:admit_bypass?u_wdata:16'h0000;
 always_ff @(posedge clk)begin
  if(rst)begin
   state<=IDLE;held_addr<=0;held_write<=0;held_we<=0;
   held_wdata<=0;response<=0;abandoned<=0;
  end else case(state)
   IDLE:if(admit)begin
    held_addr<=u_addr;held_write<=u_write;held_we<=u_we;
    held_wdata<=u_wdata;abandoned<=0;
    if(admit_cache)state<=CACHE;
    else state<=BYPASS;
   end
   CACHE:begin
    if(!u_req)abandoned<=1;
    if(c_ack)begin
     response<=c_data;
     if(!abandoned&&u_req)state<=RESP;
     else state<=DRAIN;
    end else if(flush&&(abandoned||!u_req)&&!c_d_req)state<=DRAIN;
   end
   BYPASS:begin
    if(!u_req)abandoned<=1;
    if(d_ack)begin
     response<=d_rdata;
     if(!abandoned&&u_req)state<=RESP;
     else state<=DRAIN;
    end
   end
   RESP:if(!u_req)state<=DRAIN;
   DRAIN:if(!d_ack&&!c_ack&&!c_d_req)state<=IDLE;
   default:state<=IDLE;
  endcase
 end
endmodule
