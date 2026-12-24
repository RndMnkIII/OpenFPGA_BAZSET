// D009 runtime-only reset. Drain granted SDRAM requests; keep boot, ROM and clocks alive.
module game_reset_controller #(
 parameter integer HOLD_CYCLES=256,
 parameter integer CW=$clog2(HOLD_CYCLES+1)
)(input wire clk,cold_reset,boot_running,request,mux_idle,
 output wire quiesce,game_reset);
 localparam READY=2'd0,DRAIN=2'd1,HOLD=2'd2;
 reg [1:0] state;
 reg armed;
 // Terminal count is HOLD_CYCLES-1, not HOLD_CYCLES.
 // Keep legacy width for nonpositive settings or explicit narrow overrides.
 localparam integer NEED_CW=(HOLD_CYCLES>1)?$clog2(HOLD_CYCLES):1;
 localparam integer HELD_W=(HOLD_CYCLES>0 && CW>NEED_CW)?NEED_CW:CW;
 reg [HELD_W-1:0] held;
 assign quiesce=state!=READY || (boot_running && armed && request);
 assign game_reset=state==HOLD;
 
 always @(posedge clk) begin
  if(cold_reset || !boot_running)begin state<=READY;armed<=0;held<=0;end
  else begin
   if(!request)armed<=1;
   else armed<=0;
   case(state)
    READY:if(armed&&request) state<=DRAIN;
    DRAIN:if(mux_idle)begin state<=HOLD;held<=0;end
    HOLD:if(held==HOLD_CYCLES-1)begin state<=READY;held<=0;end
         else held<=held+1'b1;
    default:state<=READY;
   endcase
  end
 end
endmodule

