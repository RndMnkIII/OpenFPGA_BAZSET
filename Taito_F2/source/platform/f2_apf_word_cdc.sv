// APF ROM slot 1: ordered 32-bit host words, little endian, exact length.
// FIFO stores BEGIN, WORD, END events in order across the two clock domains.
// Overflow or malformed transfer is sticky until common configuration reset.
// Pin-level APF replay, CRC expectation and physical Gray-bus constraints are separate gates.
module f2_apf_word_cdc #(parameter LG=9, parameter [15:0] ROM_SLOT=16'd1)(
 input wire host_clk,sys_clk,reset,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output reg slot_ack,slot_ok,
 input wire word_valid,input wire [31:0] word_addr,word_data,
 input wire allcomplete,
 output reg host_fault,
 input wire begin_ready,byte_ready,
 output reg load_begin,load_end,
 output wire byte_valid,output wire [7:0] byte_data,
 output wire sys_fault,
 output reg [31:0] received_bytes,stream_crc,
 output reg crc_valid
);
 `include "f2_container_sizes.vh"
 localparam BEGIN=2'd0,WORD=2'd1,END=2'd2;
 localparam DEPTH=1<<LG;
 reg [33:0] fifo[0:DEPTH-1];
 reg [LG:0] wp,wg,rp,rg;
 (* async_reg="true" *) reg [LG:0] r1,r2,w1,w2;
 (* async_reg="true" *) reg [1:0] hr,sr,ready_sync,fault_sync;
 always @(posedge host_clk or posedge reset)
  if(reset)hr<=3;else hr<={hr[0],1'b0};
 always @(posedge sys_clk or posedge reset)
  if(reset)sr<=3;else sr<={sr[0],1'b0};
 wire hreset=hr[1],sreset=sr[1];
 function [LG:0] gray(input [LG:0] x);begin gray=x^(x>>1);end endfunction
 wire full=wg=={~r2[LG:LG-1],r2[LG-2:0]};
 wire empty=rg==w2;
 reg started,finished,prev_complete;
 reg [31:0] expected,accepted;
 wire new_req=slot_req&&!slot_ack;
 wire finish=allcomplete&&!prev_complete;
 wire admit=!started&&!host_fault&&!full&&ready_sync[1]&&slot_id==ROM_SLOT&&valid_container_size(slot_size);
 wire valid_word=started&&!finished&&accepted<expected&&word_addr==accepted&&(word_addr[1:0]==0);
 wire [31:0] remaining=expected-accepted;
 wire [31:0] count=remaining>=4?32'd4:remaining;
 task push(input [1:0] tag,input [31:0] payload);
 begin fifo[wp[LG-1:0]]<={tag,payload};wp<=wp+1'b1;wg<=gray(wp+1'b1);end endtask
 always @(posedge host_clk)begin
  if(hreset)begin
   wp<=0;wg<=0;r1<=0;r2<=0;ready_sync<=0;started<=0;finished<=0;
   slot_ack<=0;slot_ok<=0;host_fault<=0;expected<=0;accepted<=0;prev_complete<=0;
  end else begin
   r1<=rg;r2<=r1;ready_sync<={ready_sync[0],begin_ready};
   prev_complete<=allcomplete;
   if(!slot_req)begin slot_ack<=0;slot_ok<=0;end
   if(new_req)begin
    slot_ack<=1;slot_ok<=admit&&!word_valid&&!finish;
    if(admit&&!word_valid&&!finish)begin
     started<=1;expected<=slot_size;accepted<=0;push(BEGIN,slot_size);
    end else if(started||word_valid||finish)host_fault<=1;
   end else if(!host_fault)begin
    if(word_valid)begin
     if(full||!valid_word||finish)host_fault<=1;
     else begin push(WORD,word_data);accepted<=accepted+count;end
    end else if(finish)begin
     if(full||!started||finished||accepted!=expected)host_fault<=1;
     else begin push(END,0);finished<=1;end
    end
   end
  end
 end
 reg [33:0] head;
 reg head_valid,active,done,local_fault;
 reg [1:0] lane;
 reg [31:0] sys_expected,crc;
 wire [1:0] tag=head[33:32];
 wire advance=byte_valid&&byte_ready;
 function [31:0] crc_byte(input [31:0] c,input [7:0] b);
 integer i;reg [31:0] t;
 begin t=c^{24'd0,b};for(i=0;i<8;i=i+1)t=t[0]?(t>>1)^32'hedb88320:t>>1;crc_byte=t;end endfunction
 assign sys_fault=fault_sync[1]||local_fault;
 assign byte_valid=head_valid&&tag==WORD&&active&&!sys_fault&&received_bytes<sys_expected;
 assign byte_data=head[{1'b0,lane,3'b000}+:8];
 always @(posedge sys_clk)begin
  if(sreset)begin
   rp<=0;rg<=0;w1<=0;w2<=0;fault_sync<=0;head<=0;head_valid<=0;active<=0;done<=0;
   local_fault<=0;load_begin<=0;load_end<=0;lane<=0;sys_expected<=0;
   received_bytes<=0;crc<=32'hffffffff;stream_crc<=0;crc_valid<=0;
  end else begin
   w1<=wg;w2<=w1;fault_sync<={fault_sync[0],host_fault};load_begin<=0;load_end<=0;
   if(!sys_fault)begin
    if(!head_valid&&!empty)begin head<=fifo[rp[LG-1:0]];head_valid<=1;rp<=rp+1'b1;rg<=gray(rp+1'b1);lane<=0;end
    else if(head_valid)case(tag)
     BEGIN:begin
      if(active||done||!begin_ready)local_fault<=1;
      else begin load_begin<=1;active<=1;sys_expected<=head[31:0];head_valid<=0;end
     end
     WORD:begin
      if(!active||received_bytes>=sys_expected)local_fault<=1;
      else if(advance)begin
       crc<=crc_byte(crc,byte_data);received_bytes<=received_bytes+1'b1;
       if(lane==3||received_bytes+1==sys_expected)head_valid<=0;
       else lane<=lane+1'b1;
      end
     end
     END:begin
      if(!active||received_bytes!=sys_expected)local_fault<=1;
      else begin load_end<=1;active<=0;done<=1;head_valid<=0;stream_crc<=~crc;crc_valid<=1;end
     end
     default:local_fault<=1;
    endcase
   end
  end
 end
endmodule
