// Registered-pin Pocket Blood Warrior SRAM backend, same bus contract.
// READ_HOLD retains address, OE and both byte enables for a full game cycle
// after sampling q. RQUIET then releases the device one cycle before ACK.
// Write data/address settle one cycle before WE assertion, hold one cycle
// after its deassertion. No combinational state-decoder drives any control.
// Physical cold_reset asynchronously idles all external control outputs;
// warm game reset must NOT reset this controller.
`timescale 1ns/1ps
`default_nettype none
module rally2_pocket_cpu_sram(
 input wire clk,cold_reset,req,write,
 input wire [16:0] addr,input wire [15:0] din,input wire [1:0] be,
 output wire busy,output reg ack=0,output reg [15:0] q=0,
 output reg [16:0] sram_a=0,inout wire [15:0] sram_dq,
 output reg sram_oe_n=1,output reg sram_we_n=1,output reg sram_ub_n=1,output reg sram_lb_n=1
);
 localparam IDLE=0,READ=1,RHOLD=2,RQUIET=3,WSET=4,WRITE=5,WHOLD=6;
 reg [2:0] st=IDLE;
 reg [1:0] count=0;
 reg [15:0] held_data=0;
 reg drive=0;
 assign busy=st!=IDLE;
 assign sram_dq=drive?held_data:16'bz;
 // Keep address and data stable on physical reset; terminating an active WE
 // upon clock loss invalidates any interrupted write, but no address/data
 // change is launched together with its asynchronous WE termination.
 always @(posedge clk) begin
  if(!cold_reset&&st==IDLE&&req) begin
   sram_a<=addr;
   held_data<=din;
  end
 end
 always @(posedge clk or posedge cold_reset) begin
  if(cold_reset) begin
   ack<=0;
   st<=IDLE;count<=0;q<=0;
   sram_oe_n<=1;sram_we_n<=1;sram_ub_n<=1;sram_lb_n<=1;drive<=0;
  end else begin
   ack<=0;
   case(st)
   IDLE:if(req)begin
    count<=0;
    if(write) begin
     sram_ub_n<=!be[1];sram_lb_n<=!be[0];drive<=1;st<=WSET;
    end else begin
     sram_oe_n<=0;sram_ub_n<=0;sram_lb_n<=0;st<=READ;
    end
   end
   READ:if(count==3)begin q<=sram_dq;st<=RHOLD;end else count<=count+1'b1;
   RHOLD:begin sram_oe_n<=1;sram_ub_n<=1;sram_lb_n<=1;st<=RQUIET;end
   RQUIET:begin ack<=1;st<=IDLE;end
   WSET:begin count<=0;sram_we_n<=0;st<=WRITE;end
   WRITE:if(count==3)begin sram_we_n<=1;st<=WHOLD;end else count<=count+1'b1;
   WHOLD:begin drive<=0;sram_ub_n<=1;sram_lb_n<=1;ack<=1;st<=IDLE;end
   default:begin
    st<=IDLE;sram_oe_n<=1;sram_we_n<=1;sram_ub_n<=1;sram_lb_n<=1;drive<=0;
   end
   endcase
  end
 end
endmodule
`default_nettype wire
