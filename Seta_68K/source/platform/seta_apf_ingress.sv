// GPL-3.0. APF slot 1 ordered ROM stream, host 32-bit words to sys bytes.
// Container: ST69, game/DIP0/DIP1/DIP2, flip/reserved[3], prepacked ROM.
// An overflowing or malformed host transfer fails closed; no unverified run.
module seta_apf_ingress #(parameter LG=11)(
 input wire host_clk,clk,reset,begin_ready,finish_ready,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 input wire word_valid,input wire [31:0] word_addr,word_data,input wire allcomplete,
 output reg slot_ack=0,output wire slot_ok,output reg host_fault=0,setup_done=0,
 output wire boot_done,
 output reg loaded=0,output reg [4:0] game=0,
 output reg [7:0] dip0=255,dip1=255,dip2=255,output reg flip_sw=0,
 output reg ioctl_download=0,ioctl_wr=0,output reg [26:0] ioctl_addr=0,
 output reg [7:0] ioctl_dout=0,input wire ioctl_wait
);
 localparam BEGIN_TAG=0,WORD_TAG=1,END_TAG=2;
 reg [33:0] fifo[0:(1<<LG)-1];
 reg [LG:0] wp=0,wg=0,rp=0,rg=0;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [LG:0] r1=0,r2=0,w1=0,w2=0;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] readys=0,done_sync=0,fault_sync=0,sys_fault_sync=0;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] hr=3,sr=3;
 always @(posedge host_clk or posedge reset) if(reset)hr<=3;else hr<={hr[0],1'b0};
 always @(posedge clk or posedge reset) if(reset)sr<=3;else sr<={sr[0],1'b0};
 function automatic [LG:0] gray(input [LG:0] x);gray=x^(x>>1);endfunction
 wire full=wg=={~r2[LG:LG-1],r2[LG-2:0]};
 wire empty=rg==w2;
 reg started=0,finished=0,prev_complete=0,done_seen=0,end_pending=0;
 reg [31:0] expected=0,accepted=0;
 reg done_toggle=0,sys_fault=0;
 // Host status and slot success fail closed on asynchronous reset assertion.
 reg slot_ok_q=0;
 assign boot_done=!hr[1]&&readys[1]&&!host_fault;
 assign slot_ok=!hr[1]&&slot_ok_q;
 task push(input [1:0] tag,input [31:0] payload);
 begin fifo[wp[LG-1:0]]<={tag,payload};wp<=wp+1'b1;wg<=gray(wp+1'b1);end
 endtask
 always @(posedge host_clk) begin
  if(hr[1])begin wp<=0;wg<=0;r1<=0;r2<=0;readys<=0;done_sync<=0;sys_fault_sync<=0;
   // A request during reset receives a held NACK, not indefinite BU.
   // Retain its ACK across release until req drops; do not admit it later.
   slot_ack<=slot_req;slot_ok_q<=0;host_fault<=0;setup_done<=0;started<=0;finished<=0;
   prev_complete<=0;done_seen<=0;end_pending<=0;expected<=0;accepted<=0;
  end else begin
   r1<=rg;r2<=r1;readys<={readys[0],begin_ready};done_sync<={done_sync[0],done_toggle};
   sys_fault_sync<={sys_fault_sync[0],sys_fault};prev_complete<=allcomplete;
   if(sys_fault_sync[1])begin host_fault<=1;setup_done<=0;end
   if(done_sync[1]!=done_seen)begin
    done_seen<=done_sync[1];started<=0;finished<=0;end_pending<=0;setup_done<=!host_fault&&!sys_fault_sync[1];
   end
   if(!slot_req)begin slot_ack<=0;slot_ok_q<=0;end
   if(slot_req&&!slot_ack)begin
    slot_ack<=1;slot_ok_q<=0;
    if(!started&&!host_fault&&!full&&readys[1]&&slot_id==16'd1&&slot_size>12&&
       slot_size<=32'h01f0000c&&slot_size[1:0]==0&&!word_valid)begin
      slot_ok_q<=1;setup_done<=0;started<=1;end_pending<=0;expected<=slot_size;accepted<=0;push(BEGIN_TAG,slot_size);
    end
   end else if(!host_fault && started)begin
    // A final word and allcomplete may coincide. Queue the END after it,
    // waiting for FIFO space since this is an internally generated token.
    if(end_pending)begin
      if(word_valid)host_fault<=1;
      else if(!full)begin push(END_TAG,0);end_pending<=0;end
    end else if(word_valid)begin
      if(full||finished||word_addr!=accepted||accepted>=expected||
         ((allcomplete&&!prev_complete)&&(accepted+4!=expected)))host_fault<=1;
      else begin
        push(WORD_TAG,word_data);accepted<=accepted+4;
        if(allcomplete&&!prev_complete)begin finished<=1;end_pending<=1;end
      end
    end else if(allcomplete&&!prev_complete)begin
      if(finished||accepted!=expected)host_fault<=1;
      else begin
        finished<=1;
        if(full)end_pending<=1;else push(END_TAG,0);
      end
    end
   end
  end
 end
 localparam FETCH=0,DECODE=1,SEND=2,GAP=3,DRAIN=4,FINISH=5;
 reg [2:0] state=FETCH;
 reg [33:0] head=0;
 reg [1:0] lane=0;
 wire [1:0] next_lane=lane+1'b1;
 reg [1:0] header=0;
 reg active=0;
 reg [31:0] remaining=0;
 always @(posedge clk)begin
  if(sr[1])begin rp<=0;rg<=0;w1<=0;w2<=0;fault_sync<=0;state<=FETCH;
   loaded<=0;active<=0;header<=0;remaining<=0;lane<=0;sys_fault<=0;done_toggle<=0;
   ioctl_download<=0;ioctl_wr<=0;ioctl_addr<=0;ioctl_dout<=0;game<=0;dip0<=255;dip1<=255;dip2<=255;flip_sw<=0;
  end else begin
   w1<=wg;w2<=w1;fault_sync<={fault_sync[0],host_fault};ioctl_wr<=0;
   if(fault_sync[1]||sys_fault)begin loaded<=0;active<=0;ioctl_download<=0;end
   // If the actual intake memory becomes unavailable mid-transfer, no
   // partial transfer is recoverable. Loss after full completion also revokes
   // the loaded image. SRAM may legitimately be unready BEFORE completion.
   else if((active&&!begin_ready)||(loaded&&!finish_ready))begin
    sys_fault<=1;loaded<=0;active<=0;ioctl_download<=0;
   end
   else case(state)
    FETCH:if(!empty)begin head<=fifo[rp[LG-1:0]];rp<=rp+1'b1;rg<=gray(rp+1'b1);state<=DECODE;end
    DECODE:case(head[33:32])
     BEGIN_TAG:begin
      if(active||!begin_ready)sys_fault<=1;
      else begin loaded<=0;active<=1;header<=0;remaining<=head[31:0];ioctl_addr<=0;state<=FETCH;end
     end
     WORD_TAG:begin
      if(!active||remaining<4)sys_fault<=1;
      else if(header==0)begin
       if(head[31:0]!=32'h39365453)sys_fault<=1;else begin header<=1;remaining<=remaining-4;state<=FETCH;end
      end else if(header==1)begin
       if(head[7:0]>28)sys_fault<=1;
       else begin game<=head[4:0];dip0<=head[15:8];dip1<=head[23:16];dip2<=head[31:24];header<=2;remaining<=remaining-4;state<=FETCH;end
      end else if(header==2)begin
       if(head[31:1]!=0)sys_fault<=1;
       else begin flip_sw<=head[0];header<=3;remaining<=remaining-4;ioctl_download<=1;state<=FETCH;end
      end else begin lane<=0;state<=SEND;end
     end
     END_TAG:begin
      if(!active||header!=3||remaining!=0)sys_fault<=1;
      // Last registered byte may still be waiting for physical SDRAM ACK.
      else if(!ioctl_wait)begin ioctl_download<=0;state<=FINISH;end
     end
     default:sys_fault<=1;
    endcase
    SEND:if(!ioctl_wait)begin ioctl_dout<=head[{lane,3'b000}+:8];ioctl_wr<=1;state<=GAP;end
    GAP:state<=DRAIN; // registered byte path may delay wait by one edge
    DRAIN:if(!ioctl_wait)begin
      ioctl_addr<=ioctl_addr+1'b1;remaining<=remaining-1'b1;
      // Fuse only even bytes: the paired odd write can raise delayed wait.
      // GAP remains intact for the downstream registered wait path.
      if(lane==3)begin
       if(!empty)begin head<=fifo[rp[LG-1:0]];rp<=rp+1'b1;rg<=gray(rp+1'b1);state<=DECODE;end
       else state<=FETCH;
      end else if(!lane[0])begin lane<=next_lane;ioctl_dout<=head[{next_lane,3'b000}+:8];ioctl_wr<=1;state<=GAP;end else begin lane<=next_lane;state<=SEND;end
    end
    // A drained, validated image is not setup-complete until the
    // independent whole-SRAM clear and SDRAM initialisation both finish.
    FINISH:if(!ioctl_wait&&finish_ready)begin loaded<=1;active<=0;done_toggle<=~done_toggle;state<=FETCH;end
    default:sys_fault<=1;
   endcase
  end
 end
endmodule




// Native big-endian APF bridge to LSB-first ST69 ingress, full 32 MiB
// slot window. The ingress state machine checks exact size/order and alignment.
module seta_apf_bridge_window(
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_wr_data,
 output wire word_valid,output wire [31:0] word_addr,word_data
);
 assign word_valid = bridge_wr && bridge_addr[31:25]==7'h08;
 assign word_addr = bridge_addr - 32'h10000000;
 assign word_data = {bridge_wr_data[7:0],bridge_wr_data[15:8],bridge_wr_data[23:16],bridge_wr_data[31:24]};
endmodule
