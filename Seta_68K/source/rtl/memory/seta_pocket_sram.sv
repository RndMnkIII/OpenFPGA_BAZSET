// GPL-3.0. 96MHz conservative asynchronous SRAM sequencer.
// Registered control/drive/address pins; timing must be audited in actual STA.
// At 10.416 ns: 8 cycles read (83.3ns), 6 cycles WE (62.5ns),
// 3 cycles setup/hold, 3 cycles OE-to-drive recovery.
module seta_pocket_sram #(
 parameter integer READ_CYCLES=8, WRITE_CYCLES=6, SETUP_CYCLES=3,
 parameter integer HOLD_CYCLES=3, TURN_CYCLES=3,
 parameter integer CLEAR_ON_RESET=1,
 parameter [16:0] CLEAR_LAST=17'h1ffff
)(
 input wire clk,reset,req,we,
 input wire [16:0] addr,
 input wire [15:0] wdata,
 input wire uds,lds,
 output reg [15:0] rdata,
 output wire busy,ready,
 output wire initialized,
 output reg [16:0] sram_a,
 inout wire [15:0] sram_dq,
 output reg sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 localparam IDLE=0,SETUP=1,ACCESS=2,HOLD=3,TURN=4;
 reg [2:0] state=IDLE;
 reg writing=0, drive=0;
 reg [15:0] data=0;
 reg [7:0] remain=0;
 reg clearing=0;
 reg [16:0] clear_addr=0;
 assign initialized=!reset && !clearing;
 assign ready=state==IDLE && initialized;
 assign busy=!ready || req;
 assign sram_dq=drive?data:16'hzzzz;
 always @(posedge clk or posedge reset) begin
  if(reset) begin
   state<=IDLE;remain<=0;drive<=0;writing<=0;data<=0;rdata<=0;
   sram_a<=0;sram_oe_n<=1;sram_we_n<=1;sram_ub_n<=1;sram_lb_n<=1;
   clearing<=CLEAR_ON_RESET!=0;clear_addr<=0;
  end else case(state)
   IDLE: if(req || clearing) begin
    sram_a<=clearing?clear_addr:addr;
    data<=clearing?16'd0:wdata;
    writing<=clearing||we;
    sram_ub_n<=!(clearing||!we||uds);
    sram_lb_n<=!(clearing||!we||lds);
    drive<=clearing||we;
    sram_oe_n<=clearing||we;
    remain<=SETUP_CYCLES;state<=SETUP;
   end
   SETUP: if(remain==1) begin
     if(writing) sram_we_n<=0;
     remain<=writing?WRITE_CYCLES:READ_CYCLES;state<=ACCESS;
   end else remain<=remain-1'b1;
   ACCESS: if(remain==1) begin
     if(!writing) rdata<=sram_dq;
     // READ: retain OE low through the first HOLD interval after capture.
     // WRITE: OE is already high. Neither transaction cadence changes.
     sram_we_n<=1;remain<=HOLD_CYCLES;state<=HOLD;
   end else remain<=remain-1'b1;
   HOLD: begin
     // Release read output a full clock after capture, before TURN.
     // This consumes existing HOLD time without altering state/latency.
     sram_oe_n<=1;
     if(remain==1) begin
       drive<=0;sram_ub_n<=1;sram_lb_n<=1;remain<=TURN_CYCLES;state<=TURN;
     end else remain<=remain-1'b1;
   end
   TURN: if(remain==1) begin
     if(clearing) begin
       if(clear_addr==CLEAR_LAST) clearing<=0;
       else clear_addr<=clear_addr+1'b1;
     end
     state<=IDLE;
   end else remain<=remain-1'b1;
   default:begin state<=IDLE;drive<=0;sram_we_n<=1;sram_oe_n<=1;sram_ub_n<=1;sram_lb_n<=1;end
  endcase
 end
endmodule
