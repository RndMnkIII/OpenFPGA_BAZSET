// P002 generic asynchronous 32-bit transport to byte-wide consumer.
// Host must observe word_ready; unaccepted writes fail closed. Not APF-qualified.
// FIFO data has a stable lifetime from synchronized write pointer until read.
// Both domains share asynchronous transaction reset; a stopped clock can reset.
// The final host completion may coincide with its final accepted word.
module pocket_word_ingress #(
 parameter integer BYTES=524296,
 parameter integer FIFO_AW=9
)(
 input wire host_clk, sys_clk, reset,
 input wire word_wr, host_complete,
 input wire [31:0] word_addr, word_data,
 output wire word_ready,
 output reg host_fault,
 input wire byte_ready,
 output wire byte_wr,
 output wire [26:0] byte_addr,
 output wire [7:0] byte_data,
 output wire drained, sys_fault
);
 localparam integer CW=$clog2(BYTES+1);
 localparam integer DEPTH=1<<FIFO_AW;
 initial begin
   if(BYTES<4 || BYTES%4!=0 || BYTES>=134217728 || FIFO_AW<2)
     $fatal(1,"Invalid word transport parameters");
 end
 (* async_reg="true" *) reg [1:0] hr=2'b11,sr=2'b11;
 always @(posedge host_clk or posedge reset)if(reset)hr<=2'b11;else hr<={hr[0],1'b0};
 always @(posedge sys_clk or posedge reset)if(reset)sr<=2'b11;else sr<={sr[0],1'b0};
 wire hreset=hr[1],sreset=sr[1];
 (* ramstyle="M10K" *) reg [31:0] fifo[0:DEPTH-1];
 reg [FIFO_AW:0] wp,wg,rp,rg;
 (* async_reg="true" *) reg [FIFO_AW:0] rg1,rg2,wg1,wg2;
 wire [FIFO_AW:0] wpnext=wp+1'b1, rpnext=rp+1'b1;
 wire [FIFO_AW:0] wgnext=(wpnext>>1)^wpnext, rgnext=(rpnext>>1)^rpnext;
 wire full=wg=={~rg2[FIFO_AW:FIFO_AW-1],rg2[FIFO_AW-2:0]};
 wire empty=rg==wg2;
 reg [CW-1:0] hcount;
 reg hfinished,hsuccess;
 assign word_ready=!reset&&!hreset&&!host_fault&&!hfinished&&!full&&hcount<BYTES;
 wire accept=word_wr&&word_ready&&word_addr==hcount&&word_addr[1:0]==0;
 wire [CW:0] hnext={1'b0,hcount}+(accept?4:0);
 always @(posedge host_clk or posedge hreset)begin
   if(hreset)begin wp<=0;wg<=0;rg1<=0;rg2<=0;hcount<=0;hfinished<=0;hsuccess<=0;host_fault<=0;end
   else begin
     rg1<=rg;rg2<=rg1;
     if(word_wr&&!accept)host_fault<=1;
     if(accept)begin wp<=wpnext;wg<=wgnext;hcount<=hnext[CW-1:0];end
     if(host_complete&&!hfinished)begin
       hfinished<=1;
       if(host_fault||hnext!=BYTES||(word_wr&&!accept))host_fault<=1; else hsuccess<=1;
     end
   end
 end
 always @(posedge host_clk)if(accept)fifo[wp[FIFO_AW-1:0]]<=word_data;
 (* async_reg="true" *) reg done1,done2,fault1,fault2;
 reg [CW-1:0] scount;
 // Pure synchronous RAM read register; no shifts, reset, or alternate D input.
 reg [31:0] fifo_word;
 reg [1:0] lane;
 reg have,closed;
 assign sys_fault=fault2;
 assign byte_addr={{(27-CW){1'b0}},scount};
 // Lane mux replaces the former shift register, no read latency added.
 // byte_data is consumed only with byte_wr. Do not depend on idle data.
 assign byte_data=lane==0?fifo_word[31:24]:lane==1?fifo_word[23:16]:lane==2?fifo_word[15:8]:fifo_word[7:0];
 assign byte_wr=!sreset&&!fault2&&!closed&&have&&byte_ready;
 assign drained=!sreset&&!fault2&&closed;
 wire take_word=!sreset&&!fault2&&!closed&&!have&&!empty;
 always @(posedge sys_clk)if(take_word)fifo_word<=fifo[rp[FIFO_AW-1:0]];
 always @(posedge sys_clk or posedge sreset)begin
   if(sreset)begin rp<=0;rg<=0;wg1<=0;wg2<=0;done1<=0;done2<=0;fault1<=0;fault2<=0;scount<=0;have<=0;lane<=0;closed<=0;end
   else begin
     wg1<=wg;wg2<=wg1;done1<=hsuccess;done2<=done1;fault1<=host_fault;fault2<=fault1;
     if(fault2)begin have<=0;closed<=0;end
     else if(!closed)begin
       if(take_word)begin rp<=rpnext;rg<=rgnext;have<=1;lane<=0;end
       if(byte_wr)begin scount<=scount+1'b1;lane<=lane+1'b1;if(lane==3)have<=0;end
       if(done2&&empty&&!have&&scount==BYTES)closed<=1;
     end
   end
 end
endmodule

