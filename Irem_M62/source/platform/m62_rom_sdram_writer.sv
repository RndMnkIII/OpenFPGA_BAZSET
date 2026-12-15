// P002: pair bytes in board domain, then issue full words from memory domain.
// Read pointer advances only after physical controller ack: idle means drained.
module m62_rom_sdram_writer #(parameter AB=4)(
 input wire clk,mem_clk,reset,valid,cpuw,gfxw,
 input wire [19:0] addr,input wire [7:0] data,
 input wire ack1,ack2,
 output reg req1=0,req2=0,
 output wire byte_ack,idle,
 output reg [22:0] word_addr=0,output reg [15:0] word_data=0
);
 reg [39:0] queue[0:(1<<AB)-1];
 reg [AB:0] wp=0,wg=0,rp=0,rg=0;
 (* async_reg="true" *) reg [AB:0] rg1=0,rg2=0,wg1=0,wg2=0;
 wire [AB:0] wp_next=wp+1'b1;
 wire [AB:0] wg_next=(wp_next>>1)^wp_next;
 wire [AB:0] rp_next=rp+1'b1;
 wire full=wg_next=={~rg2[AB:AB-1],rg2[AB-2:0]};
 wire empty=rg==wg2;
 reg low_pending=0,bank_gfx=0;
 reg [7:0] lo=0;
 reg [22:0] pair_addr=0;
 wire external=valid&&(cpuw||gfxw);
 wire take_low=external&&!low_pending&&!addr[0];
 wire take_high=external&&low_pending&&addr[0]&&!full;
 assign byte_ack=take_low||take_high;
 assign idle=!low_pending&&(wg==rg2);
 always @(posedge clk)begin
  if(reset)begin wp<=0;wg<=0;rg1<=0;rg2<=0;low_pending<=0;bank_gfx<=0;lo<=0;pair_addr<=0;end
  else begin
   rg1<=rg;rg2<=rg1;
   if(take_low)begin
    low_pending<=1;lo<=data;bank_gfx<=gfxw;
    pair_addr<=gfxw?(({3'b0,addr}-23'h30000)>>1):({3'b0,addr}>>1);
   end else if(take_high)begin
    queue[wp[AB-1:0]]<={bank_gfx,pair_addr,data,lo};
    wp<=wp_next;wg<=wg_next;low_pending<=0;
   end
  end
 end
 reg busy=0,active_gfx=0;
 wire [39:0] front=queue[rp[AB-1:0]];
 wire done=busy&&(active_gfx?(req2==ack2):(req1==ack1));
 always @(posedge mem_clk)begin
  if(reset)begin req1<=0;req2<=0;rp<=0;rg<=0;wg1<=0;wg2<=0;busy<=0;active_gfx<=0;word_addr<=0;word_data<=0;end
  else begin
   wg1<=wg;wg2<=wg1;
   if(done)begin busy<=0;rp<=rp_next;rg<=(rp_next>>1)^rp_next;end
   else if(!busy&&!empty)begin
    {active_gfx,word_addr,word_data}<=front;
    busy<=1;
    if(front[39])req2<=~req2;else req1<=~req1;
   end
  end
 end
endmodule
