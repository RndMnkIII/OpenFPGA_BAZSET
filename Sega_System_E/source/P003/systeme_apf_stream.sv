// Single-image APF staging FIFO. The bridge cannot be stalled; overflow is
// latched as a hard load failure. Hardware host throughput remains a gate.
module systeme_apf_stream #(parameter WORDS=164425, AB=8)(
 input wire host_clk,board_clk,reset_n,host_reset_n,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output reg slot_ack,slot_ok,
 input wire allcomplete,bridge_wr,input wire [31:0] bridge_addr,bridge_data,
 output reg begin_image,end_image,
 output wire byte_valid, input wire byte_ready,output wire [7:0] byte_data,
 input wire image_complete,image_error,sink_idle,
 output wire setup_done,output wire running,output wire error
);
 localparam [31:0] BASE=32'h10000000;
 reg [31:0] storage[0:(1<<AB)-1];
 reg [AB:0] wp=0,rp=0, wg=0,rg=0;
 (* async_reg="true" *) reg [AB:0] rg1=0,rg2=0,wg1=0,wg2=0;
 wire [AB:0] wp_next=wp+1'b1,wp_gray=(wp_next>>1)^wp_next;
 wire full=wp_gray=={~rg2[AB:AB-1],rg2[AB-2:0]};
 wire empty=rg==wg2;
 reg seen=0,active=0,committed=0,failed=0,epoch=0;
 reg [31:0] received=0;
 (* async_reg="true" *) reg [1:0] done_h=0,err_h=0;
 always @(posedge host_clk or negedge reset_n)begin
  if(!reset_n)begin wp<=0;wg<=0;rg1<=0;rg2<=0;seen<=0;active<=0;committed<=0;failed<=0;
   epoch<=0;received<=0;slot_ack<=0;slot_ok<=0;done_h<=0;err_h<=0;end
  else begin
   rg1<=rg;rg2<=rg1;done_h<={done_h[0],image_complete};err_h<={err_h[0],image_error};
   if(!slot_req)begin seen<=0;slot_ack<=0;slot_ok<=0;end
   else if(!seen)begin
    seen<=1;slot_ack<=1;slot_ok<=slot_id==16 && slot_size==WORDS*4 && !host_reset_n && !active && wp==0 && !committed;
    if(slot_id==16 && slot_size==WORDS*4 && !host_reset_n && !active && wp==0 && !committed)begin
      active<=1;epoch<=1;received<=0;failed<=0;
    end
   end
   if(active&&bridge_wr&&bridge_addr[31:24]==BASE[31:24])begin
     if(full||bridge_addr!=BASE+received*4||received>=WORDS)failed<=1;
     else begin storage[wp[AB-1:0]]<={bridge_data[7:0],bridge_data[15:8],bridge_data[23:16],bridge_data[31:24]};
      wp<=wp_next;wg<=wp_gray;received<=received+1;end
   end
   if(active&&allcomplete)begin active<=0;committed<=received==WORDS&&!failed;
     if(received!=WORDS)failed<=1;end
  end
 end
 // A core reload creates a fresh FPGA epoch. Soft reset after a successful
 // image is allowed without clearing external memory.
 (* async_reg="true" *) reg [1:0] epoch_s=0,commit_s=0,fail_s=0;
 reg started=0,ended=0,holding=0;
 reg [31:0] hold=0;
 reg [1:0] lane=0;
 reg [31:0] sent=0;
 wire [AB:0] rp_next=rp+1'b1;
 assign byte_valid=holding&&!fail_s[1];
 assign byte_data=hold>>(lane*8);
 (* async_reg="true" *) reg [1:0] board_reset_pipe=0;
 always @(posedge board_clk or negedge reset_n)
  if(!reset_n)board_reset_pipe<=0;else board_reset_pipe<={board_reset_pipe[0],1'b1};
 wire board_reset_n=board_reset_pipe[1];
 always @(posedge board_clk or negedge board_reset_n)begin
  if(!board_reset_n)begin rp<=0;rg<=0;wg1<=0;wg2<=0;epoch_s<=0;commit_s<=0;fail_s<=0;
   started<=0;ended<=0;holding<=0;lane<=0;hold<=0;sent<=0;begin_image<=0;end_image<=0;end
  else begin
   wg1<=wg;wg2<=wg1;
   epoch_s<={epoch_s[0],epoch};commit_s<={commit_s[0],committed};fail_s<={fail_s[0],failed};
   begin_image<=0;end_image<=0;
   if(epoch_s[1]&&!started)begin started<=1;begin_image<=1;end
   else if(started&&!holding&&!empty&&!fail_s[1])begin
    hold<=storage[rp[AB-1:0]];holding<=1;lane<=0;rp<=rp_next;rg<=(rp_next>>1)^rp_next;
   end else if(byte_valid&&byte_ready)begin
    sent<=sent+1;if(lane==3)holding<=0;else lane<=lane+1'b1;
   end
   // byte_ready becomes high again only after the router has drained
   // the current write. For the final byte the router holds ready low;
   // leave an additional fixed drain interval to be handled by its sink.
   if(started&&!ended&&commit_s[1]&&sent==WORDS*4&&!holding&&empty&&sink_idle)begin
     ended<=1;end_image<=1;
   end
  end
 end
 assign setup_done=done_h[1]&&committed&&!failed&&!err_h[1];
 assign running=setup_done&&host_reset_n;
 assign error=failed||err_h[1];
endmodule

