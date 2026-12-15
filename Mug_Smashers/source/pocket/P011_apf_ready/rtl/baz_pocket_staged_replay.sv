// Generic one-image staging replay, independent of APF/Pocket pin implementation.
// Memory returns aligned word in little-byte-order (byte address 0 in data[7:0]).
// Staging is immutable and retired before image_ready is asserted.
// Existing indexed loader is the authority for start/commit/verification.
module baz_pocket_staged_replay #(
 parameter integer L0=16,L2=8,L3=12,L4=20,L5=4
)(
 input logic clk,rst,image_ready,storage_fault,boot_fault,
 output logic rd_req,
 output logic [23:0] rd_addr,
 input logic rd_ack,
 input logic [31:0] rd_data,
 input logic host_wait,
 output logic host_download,host_wr,
 output logic [15:0] host_index,
 output logic [26:0] host_addr,
 output logic [7:0] host_data,
 output logic replay_done,fault
);
 typedef enum logic [3:0] {IDLE,OPEN,READ,READ_GAP,WAIT_BYTE,PULSE,CLOSE,GAP,NEXT,DONE,FAIL_DRAIN,FAIL} state_t;
 state_t st;
 logic [2:0] region;
 logic [23:0] absolute_byte;
 logic [31:0] word_buf;
 logic [26:0] local_byte;
 function automatic integer length(input logic [2:0] i);
  case(i) 0:length=L0;2:length=L2;3:length=L3;4:length=L4;5:length=L5;default:length=0;endcase
 endfunction
 assign host_index={13'b0,region};
 assign host_addr=local_byte;
 assign host_data=word_buf[{absolute_byte[1:0],3'b0}+:8];
 assign rd_addr={absolute_byte[23:2],2'b00};
 assign rd_req=st==READ||st==FAIL_DRAIN;
 assign host_download=st==OPEN||st==READ||st==READ_GAP||st==WAIT_BYTE||st==PULSE;
 assign host_wr=st==PULSE&&!storage_fault&&!boot_fault;
 assign replay_done=st==DONE;
 assign fault=st==FAIL||st==FAIL_DRAIN;
 always_ff @(posedge clk) begin
  if(rst)begin st<=IDLE;region<=0;absolute_byte<=0;local_byte<=0;word_buf<=0;end
  else if(st==FAIL_DRAIN)begin if(rd_ack)st<=FAIL;end
  else if(storage_fault||boot_fault)begin
   // Do not abort an outstanding physical read on a functional failure.
   st<=(st==READ&&!rd_ack)?FAIL_DRAIN:FAIL;
  end
  else case(st)
   IDLE:if(image_ready&&!host_wait&&!rd_ack)st<=OPEN;
   OPEN:st<=READ;
   READ:if(rd_ack)begin word_buf<=rd_data;st<=READ_GAP;end
   READ_GAP:if(!rd_ack)st<=WAIT_BYTE;
   WAIT_BYTE:if(!host_wait)st<=PULSE;
   PULSE:begin
    if(local_byte==27'(length(region)-1))st<=CLOSE;
    else begin local_byte<=local_byte+1'b1;absolute_byte<=absolute_byte+1'b1;
      // Keep cached word until all four byte lanes retire.
      st<=absolute_byte[1:0]==3?READ:WAIT_BYTE;
    end
   end
   CLOSE:st<=GAP;
   GAP:if(region==5)st<=DONE;else st<=NEXT;
   NEXT:if(!host_wait&&!rd_ack)begin
    region<=region==0?3'd2:region+1'b1;local_byte<=0;absolute_byte<=absolute_byte+1'b1;st<=OPEN;
   end
   DONE:st<=DONE;
   default:st<=FAIL;
  endcase
 end
 initial begin
  if(L0<=0||L2<=0||L3<=0||L4<=0||L5<=0||((L0|L2|L3|L4|L5)&3)!=0||L0+L2+L3+L4+L5>16777216)
   $fatal(1,"invalid aligned region lengths");
 end
endmodule

