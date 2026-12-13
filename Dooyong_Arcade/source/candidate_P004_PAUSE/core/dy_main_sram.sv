// Pocket AS6C2016-55BIN main-program ROM mirror, 128K words.
// 96 MHz, 7-cycle stable address read and 7-cycle write pulse.
// Experimental; PCB/STA I/O constraints and full game boot parity required.
module dy_main_sram (
 input wire clk,reset_n,loading,
 input wire load_we,input wire [17:0] load_addr,input wire [7:0] load_data,
 output wire load_busy,load_idle,
 input wire [16:0] read_addr,output reg [15:0] read_data=0,output wire read_valid,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
localparam IDLE=0,GAP=1,SETUP=2,WRITE=3,HOLD=4;
reg [2:0] state=IDLE;
reg [3:0] timer=0;
reg [16:0] write_addr=0,even_addr=0,tag=0;
reg [15:0] write_data=0;
reg [7:0] even_data=0;
reg even_pending=0,valid=0;
reg [3:0] read_timer=7;
assign load_busy=state!=IDLE;
assign load_idle=state==IDLE&&!even_pending;
assign sram_a=state==IDLE?read_addr:write_addr;
assign sram_oe_n=!reset_n||loading||state!=IDLE;
assign sram_we_n=!reset_n||state!=WRITE;
assign sram_ub_n=!reset_n||((state==IDLE)&&loading);
assign sram_lb_n=sram_ub_n;
assign sram_dq=reset_n&&(state==SETUP||state==WRITE||state==HOLD)?write_data:16'hzzzz;
assign read_valid=reset_n&&!loading&&state==IDLE&&valid&&tag==read_addr;
always @(posedge clk)begin
 if(!reset_n)begin state<=IDLE;timer<=0;even_pending<=0;valid<=0;read_timer<=7;tag<=0;end
 else begin
  case(state)
   IDLE:if(load_we)begin
    if(!load_addr[0])begin even_data<=load_data;even_addr<=load_addr[17:1];even_pending<=1;end
    else if(even_pending&&even_addr==load_addr[17:1])begin
     write_addr<=load_addr[17:1];write_data<={even_data,load_data};even_pending<=0;state<=GAP;
    end
   end
   GAP:state<=SETUP;
   SETUP:begin state<=WRITE;timer<=6;end
   WRITE:if(timer==0)state<=HOLD;else timer<=timer-1'b1;
   HOLD:state<=IDLE;
   default:state<=IDLE;
  endcase
  if(loading||state!=IDLE)begin valid<=0;read_timer<=7;tag<=read_addr;end
  else if(tag!=read_addr)begin tag<=read_addr;valid<=0;read_timer<=7;end
  else if(!valid)begin
   if(read_timer==1)begin read_data<=sram_dq;valid<=1;end
   else if(read_timer!=0)read_timer<=read_timer-1'b1;
  end
 end
end
endmodule
