// Generic APF staging ingress in host clock domain. No APF backpressure.
// External writer holds durable ACK until request sample, then returns ACK low.
// Word lane normalization is explicit: bridge MSB is first file byte.
module baz_pocket_stage_ingress #(
 parameter integer BYTES=64, AW=6
)(
 input logic clk,rst,
 input logic admitted,asset_wr,all_complete,
 input logic [31:0] asset_addr,asset_data,
 output logic wr_req,
 output logic [23:0] wr_addr,
 output logic [31:0] wr_data,
 input logic wr_ack,
 output logic image_ready,fault,
 output logic [24:0] accepted_bytes,retired_bytes
);
 localparam integer DEPTH=1<<AW;
 logic [31:0] fifo[0:DEPTH-1];
 logic [AW-1:0] head,tail;
 logic [AW:0] count;
 logic inflight,gap,closed;
 wire pop=inflight&&wr_ack;
 wire valid_input=admitted&&!closed&&!fault&&asset_addr=={7'd0,accepted_bytes}&&asset_addr<BYTES&&asset_addr[1:0]==0;
 wire push=asset_wr&&valid_input&&(count<DEPTH||pop);
  wire bad_event=(asset_wr&&!push)||(all_complete&&(!admitted||closed||accepted_bytes+(push?25'd4:25'd0)!=BYTES));
 assign wr_req=inflight;
 assign wr_addr=retired_bytes[23:0];
 assign wr_data=fifo[head];
 assign image_ready=closed&&!fault&&accepted_bytes==BYTES&&retired_bytes==BYTES&&count==0&&!inflight&&!gap&&!wr_ack;
 always_ff @(posedge clk) begin
  if(rst)begin head<=0;tail<=0;count<=0;inflight<=0;gap<=0;closed<=0;fault<=0;accepted_bytes<=0;retired_bytes<=0;end
  else begin
   if(asset_wr&&!push)fault<=1;
   if(all_complete)begin
    closed<=1;
    if(!admitted||closed||accepted_bytes+(push?25'd4:25'd0)!=BYTES)fault<=1;
   end
   if(push)begin
    fifo[tail]<={asset_data[7:0],asset_data[15:8],asset_data[23:16],asset_data[31:24]};
    tail<=tail+1'b1;accepted_bytes<=accepted_bytes+4;
   end
   if(pop)begin
    inflight<=0;gap<=1;head<=head+1'b1;retired_bytes<=retired_bytes+4;
   end else if(gap&&!wr_ack)gap<=0;
   else if(!inflight&&!gap&&!wr_ack&&!fault&&!bad_event&&count!=0)inflight<=1;
   case({push,pop})
    2'b10:count<=count+1'b1;
    2'b01:count<=count-1'b1;
    default:;
   endcase
  end
 end
 initial if(AW<2||AW>12||BYTES<=0||BYTES>16777216||(BYTES&3)!=0)$fatal(1,"invalid ingress geometry");
endmodule


