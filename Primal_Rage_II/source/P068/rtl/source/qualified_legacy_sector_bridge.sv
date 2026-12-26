// SPDX-License-Identifier: MIT
// Generic legacy 16-bit buffered-sector service to a 32-bit block requester.
// All signals currently share one clock. The actual APF crossing is a later
// qualification stage. A backend fault is never acknowledged as success;
// legacy clients without an error wire must time out and release their request.
module legacy_sector_bridge(
 input wire clk,reset,guest_reset,media_change,
 input wire [31:0] sd_lba,
 input wire sd_rd,sd_wr,
 output wire sd_ack,
 output wire [8:0] sd_buff_addr,
 output wire [15:0] sd_buff_dout,
 input wire [15:0] sd_buff_din,
 output wire sd_buff_wr,
 output reg transport_fault,
 output wire block_cancel,
 input wire block_busy,
 output wire req_valid,req_write,
 output reg [31:0] req_lba,
 input wire req_ready,
 input wire rsp_valid,rsp_last,rsp_error,
 input wire [31:0] rsp_data,
 output wire rsp_ready,
 output wire payload_valid,payload_last,
 output wire [31:0] payload_data,
 input wire payload_ready
);
 localparam IDLE=0,CMD=1,R_WAIT=2,R_ACK=3,R_LOW=4,R_HIGH=5,
 W_LO_ADDR=6,W_LO_CAPTURE=7,W_HI_CAPTURE=8,W_PUSH=9,W_WAIT=10,W_ACK=11,
 RELEASE=12,FAULT=13,DRAIN=14;
 reg [3:0] state;
 reg writing;
 // Remember a retired legacy request even while an accepted APF operation drains.
 reg requester_released;
 reg [6:0] idx;
 reg [15:0] lo,hi;
 wire current_req=writing?sd_wr:sd_rd;
 wire pre_ack=state==CMD||state==R_WAIT||state==W_LO_ADDR||
              state==W_LO_CAPTURE||state==W_HI_CAPTURE||state==W_PUSH||state==W_WAIT;
 wire cancel=guest_reset||media_change||(pre_ack&&!current_req);
 assign block_cancel=cancel||state==DRAIN;
 assign req_valid=state==CMD&&!cancel&&!reset;
 assign req_write=writing;
 assign payload_valid=state==W_PUSH&&!cancel&&!reset;
 assign payload_last=idx==127;
 assign payload_data={hi,lo};
 assign sd_ack=!cancel&&!reset&&(state==R_ACK||state==R_LOW||state==R_HIGH||state==W_ACK);
 assign sd_buff_addr={1'b0,idx,(state==R_HIGH||state==W_LO_CAPTURE||state==W_HI_CAPTURE)};
 assign sd_buff_dout=state==R_HIGH?rsp_data[31:16]:rsp_data[15:0];
 // Do not expose any part of a malformed terminal response to legacy clients.
 assign sd_buff_wr=!cancel&&!reset&&(state==R_LOW||state==R_HIGH)&&rsp_valid&&!rsp_error&&(rsp_last==(idx==127));
 assign rsp_ready=!cancel&&!reset&&((state==R_WAIT&&rsp_error)||(state==R_HIGH)||state==W_WAIT||
                        (writing&&pre_ack&&rsp_error));
 always @(posedge clk) begin
   if(reset)begin requester_released<=0;state<=IDLE;writing<=0;idx<=0;req_lba<=0;lo<=0;hi<=0;transport_fault<=0;end
   else begin
   if(state==IDLE) requester_released<=!sd_rd&&!sd_wr;
   else if(!sd_rd&&!sd_wr) requester_released<=1;
   if(cancel)begin state<=DRAIN;end
   else if(writing&&pre_ack&&rsp_valid&&rsp_error)begin
      transport_fault<=1;state<=FAULT;
   end
   else case(state)
     IDLE: if(sd_rd^sd_wr)begin writing<=sd_wr;req_lba<=sd_lba;idx<=0;state<=CMD;end
           else if(sd_rd&&sd_wr)begin transport_fault<=1;state<=FAULT;end
     CMD: if(req_ready)state<=writing?W_LO_ADDR:R_WAIT;
     R_WAIT: if(rsp_valid)begin
       if(rsp_error)begin transport_fault<=1;state<=FAULT;end
       else state<=R_ACK;
     end
     R_ACK: state<=R_LOW;
     R_LOW: if(rsp_valid)begin
       if(rsp_error)begin transport_fault<=1;state<=DRAIN;end
       else state<=R_HIGH;
     end
     R_HIGH: if(rsp_valid)begin
       if(rsp_error||rsp_last!=(idx==127))begin transport_fault<=1;state<=DRAIN;end
       else if(idx==127)state<=RELEASE;
       else begin idx<=idx+1'b1;state<=R_LOW;end
     end
     W_LO_ADDR: state<=W_LO_CAPTURE;
     W_LO_CAPTURE: begin lo<=sd_buff_din;state<=W_HI_CAPTURE;end
     W_HI_CAPTURE: begin hi<=sd_buff_din;state<=W_PUSH;end
     W_PUSH: if(payload_ready)begin
       if(idx==127)state<=W_WAIT;
       else begin idx<=idx+1'b1;state<=W_LO_ADDR;end
     end
     W_WAIT: if(rsp_valid)begin
       if(rsp_error||!rsp_last)begin transport_fault<=1;state<=FAULT;end
       else state<=W_ACK;
     end
     W_ACK: state<=RELEASE;
     RELEASE,FAULT,DRAIN: if((requester_released||(!sd_rd&&!sd_wr))&&!block_busy)state<=IDLE;
     default: begin transport_fault<=1;state<=DRAIN;end
   endcase
   end
 end
endmodule
