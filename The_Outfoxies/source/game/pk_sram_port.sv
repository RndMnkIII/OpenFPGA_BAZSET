// Analogue Pocket 128K x 16 asynchronous SRAM (AS6C2016-55), two clients, 96.768 MHz.
// Client C (68020 bus): request held until c_take; reads answer with c_done. Writes are posted at c_take.
// Client V (ROZ renderer): request and address held until v_ack, which carries the data. A request withdrawn or
// changed while its access runs is simply not answered.
// Seven clocks per access: address registered at T0; read data sampled at T0+7 (72.3 ns, 55 ns part);
// WE low T0+1..T0+6 (51.7 ns), write data driven T0+2..T0+7 so the read driver has turned off.
module pk_sram_port(
 input wire clk,reset,
 input wire c_req,c_we,input wire [16:0] c_addr,input wire [15:0] c_wdata,input wire [1:0] c_be,
 output wire c_take,output reg c_done,output wire [15:0] c_rdata,
 input wire v_req,input wire [16:0] v_addr,output reg v_ack,output wire [15:0] v_rdata,
 output reg [16:0] sram_a,inout wire [15:0] sram_dq,output reg sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 reg busy,own_v,is_we,last_v,done_rd,done_v;reg [2:0] cnt;
 reg [15:0] dout,din;reg doe;
 assign sram_dq=doe?dout:16'hzzzz;reg [15:0] rq;assign c_rdata=rq;assign v_rdata=rq;
 wire slot=!busy||cnt==3'd6;
 // the V request being answered right now must not be taken twice
 wire v_ok=v_req&&!v_ack&&!(done_rd&&done_v)&&!(busy&&own_v);
 wire pick_v=v_ok&&(!c_req||!last_v);
 wire pick_c=c_req&&!pick_v;
 assign c_take=slot&&pick_c&&!reset;
 always @(posedge clk)begin
  din<=sram_dq;c_done<=0;v_ack<=0;done_rd<=0;
  if(reset)begin busy<=0;own_v<=0;is_we<=0;last_v<=0;cnt<=0;doe<=0;done_v<=0;
   sram_oe_n<=1;sram_we_n<=1;sram_ub_n<=1;sram_lb_n<=1;end
  else begin
   if(busy)begin
    cnt<=cnt+3'd1;
    case(cnt)
     3'd0:begin if(is_we)sram_we_n<=0;else sram_oe_n<=0;end
     3'd1:if(is_we)doe<=1;
     3'd5:sram_we_n<=1;
     3'd6:begin busy<=0;doe<=0;sram_oe_n<=1;done_rd<=!is_we;done_v<=own_v;end
     default:;
    endcase
   end
   // din holds the data sampled at T0+7; answer one clock later
   if(done_rd)rq<=din;
   if(done_rd)begin if(done_v)v_ack<=v_req&&!v_ack&&v_addr==ans_a;else c_done<=1;end
   if(slot&&(pick_v||pick_c))begin
    busy<=1;cnt<=0;own_v<=pick_v;last_v<=pick_v;is_we<=pick_c&&c_we;
    sram_a<=pick_v?v_addr:c_addr;dout<=c_wdata;
    {sram_ub_n,sram_lb_n}<=(pick_c&&c_we)?~c_be:2'b00;
    doe<=0;
   end
  end
 end
 // address of the access being answered
 reg [16:0] ans_a;always @(posedge clk)if(busy&&cnt==3'd6)ans_a<=sram_a;
endmodule
