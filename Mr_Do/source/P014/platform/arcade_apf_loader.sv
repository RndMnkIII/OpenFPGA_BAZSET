// Generic APF loader reused from BAZSET Chack_n_Pop Pocket platform glue; no game content.
module arcade_apf_loader #(parameter integer BYTES=77824, AW=10, BYTE_INTERVAL=1)(
 input wire host_clk, sys_clk, reset,
 input wire [31:0] addr, data, input wire wr, complete,
 input wire wait_byte,
 output reg download=0, output wire byte_wr,
 output wire [26:0] byte_addr, output wire [7:0] byte_data,
 output reg host_error=0, output wire drained
);
 // Async assertion reaches even a stopped clock; release needs two local edges.
 (* async_reg="true" *) reg [1:0] host_reset_pipe=2'b11,sys_reset_pipe=2'b11;
 always @(posedge host_clk or posedge reset)
  if(reset)host_reset_pipe<=2'b11;else host_reset_pipe<={host_reset_pipe[0],1'b0};
 always @(posedge sys_clk or posedge reset)
  if(reset)sys_reset_pipe<=2'b11;else sys_reset_pipe<={sys_reset_pipe[0],1'b0};
 localparam DEPTH=1<<AW;
 reg [31:0] fifo[0:DEPTH-1];
 reg [AW:0] wp=0,rp=0,wg=0,rg=0;
 (* async_reg="true" *) reg [AW:0] r1=0,r2=0,w1=0,w2=0;
 wire [AW:0] wn=wp+1'b1,rn=rp+1'b1;
 wire [AW:0] wgn=(wn>>1)^wn,rgn=(rn>>1)^rn;
 wire full=(wgn=={~r2[AW:AW-1],r2[AW-2:0]});
 wire empty=(rg==w2);
 // P021: bounded counters, exact zero-extended host address check.
 localparam integer BCW=$clog2(BYTES+4);
 localparam integer TRANSPORT_BYTES=((BYTES+3)/4)*4;
 reg [BCW-1:0] next_addr=0,byte_count=0;
 assign byte_addr={{(27-BCW){1'b0}},byte_count};
 reg finish=0;
 wire push=wr && addr<32'h01000000;
 always @(posedge host_clk) begin
  if(host_reset_pipe[1]) begin wp<=0;wg<=0;r1<=0;r2<=0;next_addr<=0;finish<=0;host_error<=0;end
  else begin
   r1<=rg;r2<=r1;
   if(push) begin
    if(full||finish||addr!={{(32-BCW){1'b0}},next_addr}||addr>=BYTES||addr[1:0]!=0)host_error<=1;
    else begin fifo[wp[AW-1:0]]<=data;wp<=wn;wg<=wgn;next_addr<=next_addr+BCW'(4);end
   end
   if(complete) begin finish<=1;if(next_addr!=BCW'(TRANSPORT_BYTES))host_error<=1;end
  end
 end
 (* async_reg="true" *) reg fin1=0,fin2=0,err1=0,err2=0;
 reg [31:0] word_data=0;
 reg have=0, closed=0;
 reg [1:0] lane=0;
 assign byte_data=word_data[31:24];
 // Pocket CRC consumes one bit per system cycle. Only the APF instance
 // uses interval=8; keep the generic transport usable at interval=1.
 localparam integer CIW=(BYTE_INTERVAL<=1)?1:$clog2(BYTE_INTERVAL);
 reg [CIW-1:0] cooldown=0;
 assign byte_wr=download&&have&&!wait_byte&&cooldown==0&&!err2&&!sys_reset_pipe[1];
 always @(posedge sys_clk)
  if(sys_reset_pipe[1])cooldown<=0;
  else if(byte_wr)cooldown<=CIW'(BYTE_INTERVAL-1);
  else if(cooldown!=0)cooldown<=cooldown-1'b1;
 assign drained=closed&&!err2&&!sys_reset_pipe[1];
 always @(posedge sys_clk) begin
  if(sys_reset_pipe[1]) begin
   rp<=0;rg<=0;w1<=0;w2<=0;fin1<=0;fin2<=0;err1<=0;err2<=0;
   byte_count<=0;word_data<=0;have<=0;closed<=0;lane<=0;download<=0;
  end else begin
   w1<=wg;w2<=w1;fin1<=finish;fin2<=fin1;err1<=host_error;err2<=err1;
   if(err2) begin download<=0;have<=0;closed<=1;end
   else if(!closed)begin
    if(!empty&&!have)begin
     word_data<=fifo[rp[AW-1:0]];rp<=rn;rg<=rgn;have<=1;lane<=0;download<=1;
    end
    if(byte_wr)begin
     word_data<=word_data<<8;byte_count<=byte_count+1'b1;lane<=lane+1'b1;
     if(lane==3 || byte_count==BCW'(BYTES-1))have<=0;
    end
    if(fin2&&empty&&!have&&byte_count==BCW'(BYTES))begin download<=0;closed<=1;end
   end
  end
 end
endmodule
