// Host-domain FIFO must present ordered bytes through a CDC-proven ready/valid stream.
// This module runs entirely in clk_sys. Only the native ioctl-compatible board side is implemented.
module asuka_pocket_ingress #(parameter logic [25:0] BYTES=26'd2359296)(
 input logic clk,reset,start,finish,
 input logic valid,
 input logic [24:0] addr,
 input logic [7:0] data,
 output logic ready,
 input logic ioctl_wait,
 output logic ioctl_download,ioctl_wr,
 output logic [24:0] ioctl_addr,
 output logic [7:0] ioctl_dout,
 output logic done,error,
 output logic [25:0] received
);
 localparam IDLE=3'd0, READY=3'd1, GUARD=3'd2, DRAIN=3'd3, COMPLETE=3'd4, FAULT=3'd5;
 logic [2:0] state;
 logic finish_seen;
 wire accept=ready && valid && (addr==received[24:0]);
 assign ready=state==READY && !ioctl_wait && received<BYTES && !error;
 assign ioctl_download=(state==READY || state==GUARD || state==DRAIN) && !error;
 assign ioctl_wr=accept;
 assign ioctl_addr=addr;
 assign ioctl_dout=data;
 assign done=(state==COMPLETE) && !error;
 always_ff @(posedge clk) begin
  if(reset) begin state<=IDLE; received<=0; error<=0; finish_seen<=0; end
  else if(!error) begin
   if ((start && state!=IDLE) ||
       (finish && (state==IDLE || state==COMPLETE || finish_seen ||
                   (received + (accept ? 26'd1 : 26'd0)) != BYTES)) ||
       (valid && ready && addr!=received[24:0]) ||
       (valid && state==READY && received==BYTES)) begin
     state<=FAULT;error<=1;
   end else begin
    if(finish)finish_seen<=1;
    case(state)
     IDLE: if(start)state<=READY;
     READY: if(accept)begin received<=received+1'b1;state<=GUARD;end
            else if(received==BYTES && finish_seen) state<=DRAIN;
     // One full cycle following write: allow board request and its wait flag to register.
     GUARD: state<=DRAIN;
     DRAIN: if(!ioctl_wait)begin
       if(received==BYTES && finish_seen)state<=COMPLETE;
       else state<=READY;
     end
     COMPLETE: ;
     default: begin state<=FAULT;error<=1;end
    endcase
   end
  end
 end
endmodule

