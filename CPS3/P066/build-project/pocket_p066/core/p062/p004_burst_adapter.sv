// Isolated native 8/32-halfword cache burst to normalized 16-byte backend.
// Length sideband must be supplied by an explicit qualified native mux adapter.
// Backend done means retired; reset requires backend quiescence/abort.
module p004_burst_adapter (
 input logic clk,rst,
 input logic rd,wr,long_line,pair_line,
 input logic pair_physical,
 input logic [26:0] addr,
 input logic [15:0] din,
 output logic [15:0] dout,
 output logic ack,dok,rdy,error,
 output logic req,req_wr,
 output logic [26:0] req_addr,
 output logic [127:0] req_din,
 input logic done,
 input logic [127:0] req_dout, req_dout_hi
);
 typedef enum logic[3:0]{IDLE,R_REQ,R_DROP,R_ACK,R_GAP,R_STREAM,W_ACK,W_CAPTURE,W_REQ,W_DROP,W_DONE,FAULT} st_t;
 st_t st;
 logic [511:0] buf_data;
 logic [26:0] base;
 logic [1:0] chunk,last_chunk;
 logic [4:0] beat,last_beat;
 logic [1:0] gap;
 always_comb begin
   req=(st==R_REQ || st==W_REQ);
   req_wr=(st==W_REQ);
   req_addr=base+{21'b0,chunk,4'b0};
   req_din=buf_data[127:0]; // All legal writes are single 16B lines.
   ack=(st==R_ACK || st==W_ACK);
   dok=(st==R_STREAM);
   rdy=(st==W_DONE || (st==R_STREAM && beat==last_beat));
   dout=buf_data[16*beat+:16];
 end
 always_ff @(posedge clk) begin
   if(rst)begin
     st<=IDLE;buf_data<=0;base<=0;chunk<=0;last_chunk<=0;beat<=0;last_beat<=0;gap<=0;error<=0;
   end else begin
     case(st)
       IDLE: if(rd||wr)begin
         if((rd&&wr)||addr[3:0]!=0||(long_line&&(wr||addr[5:0]!=0))||(pair_line&&(wr||addr[4:0]!=0)))begin error<=1;st<=FAULT;end
         else begin base<=addr;chunk<=0;last_chunk<=long_line?3:pair_line?1:0;last_beat<=long_line?31:pair_line?15:7;beat<=0;st<=rd?R_REQ:W_ACK;end
       end
       R_REQ: if(done)begin buf_data[128*chunk+:128]<=req_dout; if(pair_physical)begin if(chunk[1])buf_data[511:384]<=req_dout_hi;else buf_data[255:128]<=req_dout_hi;chunk<=chunk+1'b1;end st<=R_DROP;end
       R_DROP: if(!done)begin
         if(chunk==last_chunk)st<=R_ACK;
         else begin chunk<=chunk+1'b1;st<=R_REQ;end
       end
       R_ACK: begin gap<=2;st<=R_GAP;beat<=0;end
       R_GAP: if(gap==1)st<=R_STREAM;else gap<=gap-1'b1;
       R_STREAM: if(beat==last_beat)st<=IDLE;else beat<=beat+1'b1;
       W_ACK: begin buf_data[15:0]<=din;beat<=1;st<=W_CAPTURE;end
       W_CAPTURE: begin
         buf_data[16*beat[2:0]+:16]<=din;
         if(beat==last_beat)begin chunk<=0;st<=W_REQ;end
         else beat<=beat+1'b1;
       end
       W_REQ: if(done)st<=W_DROP;
       W_DROP: if(!done)begin
         st<=W_DONE; // Long writes are rejected in IDLE.
       end
       W_DONE: st<=IDLE;
       FAULT: st<=FAULT;
       default: begin st<=FAULT;error<=1;end
     endcase
   end
 end
endmodule
