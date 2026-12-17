// Runtime ownership only. All host signals synchronous to sys clk.
module dg_pocket_run_control(
 input wire clk,cold_reset,start_safe,soft_reset,load_request,
 input wire drained,stage_ready,stage_busy,stage_fault,warm_clear_ready,
 output wire quiesce,game_reset,game_ready,runtime_enable,load_enable,
 output reg warm_clear
);
 localparam HOLD=0,RUN=1,DRAIN=2,CLEAR_WAIT=3,WAIT_RASTER=4;
 reg [2:0] state;
 reg saw_unready;
 assign quiesce=state!=RUN;
 assign runtime_enable=state==RUN||state==DRAIN;
 assign game_reset=!runtime_enable;
 assign game_ready=state==RUN;
 assign load_enable=state==HOLD&&drained&&load_request;
 always @(posedge clk) begin
   warm_clear<=0;
   if(cold_reset) begin state<=HOLD;saw_unready<=1;end
   else case(state)
    RUN: if(load_request||soft_reset||stage_fault) begin state<=DRAIN;saw_unready<=0;end
    DRAIN: if(drained) begin state<=HOLD;saw_unready<=!stage_ready;end
    HOLD: begin
      if(!stage_ready) saw_unready<=1;
      if(drained&&!load_request&&!soft_reset&&stage_ready&&!stage_busy&&!stage_fault) begin
       if(saw_unready) state<=WAIT_RASTER;
       else if(warm_clear_ready) begin warm_clear<=1;state<=CLEAR_WAIT;end
      end
    end
    CLEAR_WAIT: if(!stage_ready) begin saw_unready<=1;state<=HOLD;end
    WAIT_RASTER: if(load_request||soft_reset||!stage_ready||stage_fault) state<=HOLD;
                 else if(drained&&start_safe) state<=RUN;
    default: begin state<=HOLD;saw_unready<=1;end
   endcase
 end
endmodule
