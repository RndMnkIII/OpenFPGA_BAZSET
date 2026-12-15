// Generic depth-two ordered posted-write queue on a held-request bus.
// Upstream must hold request/payload until ACK and sample req low between
// transactions. Caller qualifies writes only to private ordinary mutable RAM.
// All non-posted requests fence earlier writes; no speculative forwarding.
// flush inhibits NEW admissions but drains committed requests. rst cancels
// transport and discards posts: legal only with coherent downstream reset
// and explicit permission to discard pending RAM state (cold reset).
// d_ack MUST be registered/request-associated and become low after d_req drops. Fast empty passthrough depends on no combinational req to ACK.
// Backend must finish every accepted request; timeout/fault is external.
module b91_ordered_post_queue_fast #(parameter integer ADDR_W=23)(
 input logic clk,rst,flush,u_req,u_post_eligible,u_write,
 input logic [ADDR_W-1:0] u_addr,
 input logic [1:0] u_we,
 input logic [15:0] u_wdata,
 output logic u_ack,
 output logic [15:0] u_rdata,
 output logic idle,
 output logic [1:0] occupancy,
 output logic d_req,d_write,
 output logic [ADDR_W-1:0] d_addr,
 output logic [1:0] d_we,
 output logic [15:0] d_wdata,
 input logic d_ack,
 input logic [15:0] d_rdata
);
 typedef enum logic [1:0] {UI,UWAIT,URESP} ustate_t;
 typedef enum logic [1:0] {DI,DPOST,DPASS,DDRAIN} dstate_t;
 ustate_t us;
 dstate_t ds;
 logic rp,wp,abandoned;
 logic [ADDR_W-1:0] q_addr[0:1],pass_addr;
 logic [1:0] q_we[0:1],pass_we;
 logic [15:0] q_data[0:1],pass_data,response;
 logic pass_write;
 wire pop=ds==DPOST&&d_ack&&!rst;
 wire want=us==UI&&u_req&&!flush&&!rst;
 // A full queue may turn over its retiring head on this edge. Old data
 // remains visible to downstream until the sampled completion.
 wire push=want&&u_post_eligible&&u_write&&(|u_we)&&
            (occupancy<2||pop);
 wire pass=want&&!(u_post_eligible&&u_write&&(|u_we))&&
            occupancy==0&&ds==DI&&!d_ack;
 wire direct=ds==DPASS&&d_ack&&us==UWAIT&&!abandoned&&!rst;
 // Register posted ACK to break feedback through upstream ownership mux.
 assign u_ack=!rst&&(us==URESP||direct);
 assign u_rdata=direct?d_rdata:response;
 assign idle=!rst&&occupancy==0&&ds==DI&&us==UI&&!d_ack&&!push&&!pass;
 assign d_req=!rst&&(ds==DPOST||ds==DPASS||pass);
 assign d_write=ds==DPOST||(ds==DPASS&&pass_write)||(pass&&u_write);
 assign d_addr=ds==DPOST?q_addr[rp]:pass?u_addr:pass_addr;
 assign d_we=ds==DPOST?q_we[rp]:pass?u_we:pass_we;
 assign d_wdata=ds==DPOST?q_data[rp]:pass?u_wdata:pass_data;
 always_ff @(posedge clk)begin
  if(rst)begin
   us<=UI;ds<=DI;rp<=0;wp<=0;occupancy<=0;abandoned<=0;
   pass_addr<=0;pass_we<=0;pass_data<=0;pass_write<=0;response<=0;
  end else begin
   case({push,pop})
    2'b10:occupancy<=occupancy+1'b1;
    2'b01:occupancy<=occupancy-1'b1;
    default: ;
   endcase
   if(push)begin
    q_addr[wp]<=u_addr;q_we[wp]<=u_we;q_data[wp]<=u_wdata;
    wp<=~wp;
   end
   if(pop)rp<=~rp;
   case(us)
    UI:if(push)begin us<=URESP;response<=0;end
       else if(pass)begin us<=UWAIT;abandoned<=0;end
    UWAIT:begin
     if(!u_req)abandoned<=1;
     if(ds==DPASS&&d_ack)begin
      response<=d_rdata;
      if(abandoned||!u_req)us<=UI;
      else us<=URESP;
     end
    end
    URESP:if(!u_req)us<=UI;
    default:us<=UI;
   endcase
   case(ds)
    DI:if(!d_ack)begin
     if(occupancy!=0)ds<=DPOST;
     else if(pass)begin
      pass_addr<=u_addr;pass_we<=u_we;pass_data<=u_wdata;
      pass_write<=u_write;ds<=DPASS;
     end
    end
    DPOST:if(d_ack)ds<=DDRAIN;
    DPASS:if(d_ack)ds<=DDRAIN;
    DDRAIN:if(!d_ack)ds<=DI;
    default:ds<=DI;
   endcase
  end
 end
endmodule

