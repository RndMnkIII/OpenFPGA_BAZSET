// Compact stereo linear resampler for the 44.1 -> 48 kHz APF sink.
// Retains guest SPU timing; one source sample of delay; no coefficient ROM.
// Phase is Q16/160 from the qualified occupancy-controlled rational rate servo.
`default_nettype none
module pr2_audio_linear #(parameter COEFFICIENT_FILE="", parameter SERIAL_INPUT=0, parameter BUFFERED_INPUT=0)(
 input wire clk,reset,append_valid,input wire [31:0] append_frame,
 input wire start,input wire [7:0] phase_coarse,input wire [15:0] phase_fine,
 output wire ready,output reg busy=0,output reg result_valid=0,output reg [31:0] result_frame=0
);
 reg [31:0] prev=0,next_sample=0;
 // BUFFERED_INPUT contract (serialized client only): append_frame is an
 // externally registered newest sample, advances ONLY on append_valid, and
 // contains the former sample on that edge. This permits reusing that
 // register instead of storing the newest sample a second time here.
 reg buffered_sample_valid=0;
 wire [31:0] next_effective = BUFFERED_INPUT ?
        (buffered_sample_valid ? append_frame : 32'd0) : next_sample;
 reg [8:0] frac=0;
 reg signed [16:0] dl=0,dr=0;
 reg signed [15:0] bl=0,br=0;
 reg [1:0] state=0;
 reg [15:0] left_mix=0;
 // Same two output cycles; shared multiply and mix, left result registered.
 // Serialized clients append no sample on the start edge. History remains
 // unchanged through both mix cycles. A single registered subtractor
 // computes left delta at the start edge and right delta at state 1.
 // Keep the general simultaneous append/start contract by default.
 reg signed [16:0] lane_delta=0;
 wire signed [16:0] lane_next = state==1 ? $signed({next_effective[31],next_effective[31:16]}) : $signed({next_effective[15],next_effective[15:0]});
 wire signed [16:0] lane_prev = state==1 ? $signed({prev[31],prev[31:16]}) : $signed({prev[15],prev[15:0]});
 always @(posedge clk) begin
   if(reset) lane_delta<=0;
   else if(SERIAL_INPUT && ((state==0&&start&&ready)||state==1)) lane_delta<=lane_next-lane_prev;
 end
 wire signed [16:0] mult_delta = SERIAL_INPUT ? lane_delta : (state==2 ? dr : dl);
 wire signed [25:0] mult_product = mult_delta * $signed(frac);
 
 // 205/128 approximation realizes 0..255/256 over 160 coarse phases.
 // Fine phase bit contribution is at most two Q8 steps.
 wire [9:0] phase_times3 = {2'b0,phase_coarse} + {1'b0,phase_coarse,1'b0};
 wire [11:0] phase_times13 = {4'b0,phase_coarse} + {phase_times3,2'b0};
 wire [15:0] scaled = {phase_times13,4'b0} - {6'b0,phase_times3};
 wire [9:0] fraction=(scaled>>7)+{9'b0,phase_fine[15]};
 assign ready=!reset&&!busy;
 // synthesis translate_off
 always @(posedge clk) if(BUFFERED_INPUT && !reset) begin
    if(!SERIAL_INPUT)$fatal(1,"buffered mode requires serialized client");
    if(append_valid&&(!ready||start))$fatal(1,"buffered mode pop contract violated");
 end
 // synthesis translate_on
 // Convex Q8 interpolation remains in signed 16-bit range; the
 // weighted sum fits signed 24 bits. Modulo low 24 gives exact bits.
 // The base is shifted by eight, so the low product bits cannot cause a carry.
 wire [15:0] mix_base = SERIAL_INPUT ? (state==2 ? prev[31:16] : prev[15:0]) : (state==2 ? br[15:0] : bl[15:0]);
 wire [15:0] mix = mult_product[23:8] + mix_base;
 always @(posedge clk)begin
  result_valid<=0;
  if(reset)begin prev<=0;next_sample<=0;buffered_sample_valid<=0;busy<=0;state<=0;result_frame<=0;frac<=0;
   dl<=0;dr<=0;bl<=0;br<=0;left_mix<=0;end
  else begin
   if(append_valid&&ready)begin
     if(BUFFERED_INPUT)begin
        prev<=buffered_sample_valid ? append_frame : 32'd0;
        buffered_sample_valid<=1;
     end else begin prev<=next_sample;next_sample<=append_frame;end
   end
   case(state)
    0:if(start&&ready)begin
     frac<=fraction>255?9'd255:fraction[8:0];
     if(!SERIAL_INPUT)begin
     bl<=$signed(prev[15:0]);br<=$signed(prev[31:16]);
     dl<=$signed({next_sample[15],next_sample[15:0]})-$signed({prev[15],prev[15:0]});
     dr<=$signed({next_sample[31],next_sample[31:16]})-$signed({prev[31],prev[31:16]});
     end
     busy<=1;state<=1;
    end
    1:begin left_mix<=mix;state<=2;end
    2:begin result_frame<={mix,left_mix};result_valid<=1;busy<=0;state<=0;end
    default:begin state<=0;busy<=0;end
   endcase
  end
 end
endmodule
`default_nettype wire
