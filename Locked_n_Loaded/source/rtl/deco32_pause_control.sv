// Pause orchestration (CPU domain). This is separate from reload/reset and
// does not stop raster, SDRAM, renderer or host clocks.
// Enter at vblank; retire the admitted ARM transaction and dependent clients
// before HOLD. Resume on a frame boundary. Reload has priority.
module deco32_pause_control(
 input wire clk,reset,game_ready,reload_quiesce,pause_button,frame_boundary,
 input wire bus_idle,peripheral_idle,pb_idle,dvi_idle,audio_ready,
 output wire arm_pause,dependent_pause,paused,block_events,
 output reg requested
);
 localparam RUN=0,ARM_DRAIN=1,DEP_DRAIN=2,HOLD=3;
 reg [1:0] state;
 reg button_q;
 wire rising=pause_button&&!button_q;
 wire want=rising?!requested:requested;
 wire permitted=game_ready&&!reload_quiesce&&!reset;
 assign arm_pause=permitted&&state!=RUN;
 assign dependent_pause=permitted&&(state==DEP_DRAIN||state==HOLD);
 assign paused=permitted&&state==HOLD;
 assign block_events=arm_pause;
 always @(posedge clk)begin
 button_q<=pause_button;
 if(!permitted)begin requested<=0;state<=RUN;end
 else begin
 requested<=want;
 case(state)
 RUN:if(want&&frame_boundary)state<=ARM_DRAIN;
 ARM_DRAIN:if(bus_idle&&peripheral_idle)state<=DEP_DRAIN;
 DEP_DRAIN:if(pb_idle&&dvi_idle&&audio_ready)state<=HOLD;
 HOLD:if(!want&&frame_boundary)state<=RUN;
 default:state<=RUN;
 endcase
 end end
endmodule
