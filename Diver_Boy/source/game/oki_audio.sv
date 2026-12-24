// Original generic four-voice MSM6295-compatible digital ADPCM hardware.
// Single time-multiplexed arithmetic lane; at most one asynchronous ROM byte request.
// No game program or sample data. ce_chip is input chip clock enable, pin 7 high/low selectable.
// Mapping below is the board's compact four-bank/fixed shared-window backing store.
module oki_audio #(parameter integer DIVISOR=132,parameter bit OUTPUT_HALF_GAIN=1'b0)(
 input wire clk,reset,ce_chip,input wire [1:0] bank,
 input wire command_write,input wire [7:0] command,
 output wire [7:0] status,output reg signed [15:0] pcm_sample,output reg pcm_valid,
 output wire mem_valid,output reg [21:0] mem_addr,input wire mem_ready,mem_reply,input wire [7:0] mem_rdata,
 output reg overrun
);
 localparam IDLE=4'd0,T_REQ=4'd1,T_WAIT=4'd2,V_PREP=4'd3,V_REQ=4'd4,V_WAIT=4'd5,V_DEC=4'd6,V_DONE=4'd7;
 reg [3:0] state,busy,low,job_mask,table_mask;
 reg [17:0] addr[0:3],end_addr[0:3];
 // Only the immediate high nibble is needed in V_DEC after a byte reply.
 // A busy voice in V_PREP has a reusable low nibble exactly when low=1.
 reg [3:0] low_cache[0:3];
 reg [3:0] reply_high;
 reg [1:0] cache_bank[0:3];
 reg signed [11:0] predictor[0:3];
 reg [5:0] step[0:3];
 reg [3:0] gain_index[0:3];
 reg [7:0] tick_div;
 reg tick_due,command_pending,job_pending;
 wire tick_running=state==V_PREP||state==V_REQ||state==V_WAIT||state==V_DEC||state==V_DONE;
 reg [6:0] sample_id,job_id;
 reg [3:0] job_volume,table_volume;
 reg [1:0] job_bank,fetch_bank;
 wire [2:0] table_byte=mem_addr[2:0];
 reg [17:0] table_start;reg [9:0] table_end;
 reg [1:0] voice;
 reg signed [13:0] accum;
 reg mix_valid;
 reg signed [11:0] mix_clip;
 reg [5:0] mix_gain;
 wire tick=ce_chip&&tick_div==8'(DIVISOR-1);
 wire [3:0] occupied=busy|(job_pending ? job_mask:4'b0)|table_mask;
 assign status={4'hf,occupied};
 wire [3:0] stop_mask=(command_write&&!command_pending&&!command[7]) ? command[6:3]:4'b0;
 assign mem_valid=(state==T_REQ||state==V_REQ);
 function automatic [21:0] sample_addr(input [17:0] a,input [1:0] b);
  sample_addr=a[17]  ?  (22'h248000+{5'b0,a[16:0]}) : (22'h1c8000+{3'b0,b,a[16:0]});
 endfunction
 function automatic [5:0] vol(input [3:0] v);
  case(v) 0:vol=32;1:vol=22;2:vol=16;3:vol=11;4:vol=8;5:vol=6;6:vol=4;7:vol=3;8:vol=2;default:vol=0;endcase
 endfunction
 function automatic [10:0] step_size(input [5:0] idx);
  case(idx)
   6'd0:step_size=11'd16;
   6'd1:step_size=11'd17;
   6'd2:step_size=11'd19;
   6'd3:step_size=11'd21;
   6'd4:step_size=11'd23;
   6'd5:step_size=11'd25;
   6'd6:step_size=11'd28;
   6'd7:step_size=11'd31;
   6'd8:step_size=11'd34;
   6'd9:step_size=11'd37;
   6'd10:step_size=11'd41;
   6'd11:step_size=11'd45;
   6'd12:step_size=11'd50;
   6'd13:step_size=11'd55;
   6'd14:step_size=11'd60;
   6'd15:step_size=11'd66;
   6'd16:step_size=11'd73;
   6'd17:step_size=11'd80;
   6'd18:step_size=11'd88;
   6'd19:step_size=11'd97;
   6'd20:step_size=11'd107;
   6'd21:step_size=11'd118;
   6'd22:step_size=11'd130;
   6'd23:step_size=11'd143;
   6'd24:step_size=11'd157;
   6'd25:step_size=11'd173;
   6'd26:step_size=11'd190;
   6'd27:step_size=11'd209;
   6'd28:step_size=11'd230;
   6'd29:step_size=11'd253;
   6'd30:step_size=11'd279;
   6'd31:step_size=11'd307;
   6'd32:step_size=11'd337;
   6'd33:step_size=11'd371;
   6'd34:step_size=11'd408;
   6'd35:step_size=11'd449;
   6'd36:step_size=11'd494;
   6'd37:step_size=11'd544;
   6'd38:step_size=11'd598;
   6'd39:step_size=11'd658;
   6'd40:step_size=11'd724;
   6'd41:step_size=11'd796;
   6'd42:step_size=11'd876;
   6'd43:step_size=11'd963;
   6'd44:step_size=11'd1060;
   6'd45:step_size=11'd1166;
   6'd46:step_size=11'd1282;
   6'd47:step_size=11'd1411;
   6'd48:step_size=11'd1552;
   default:step_size=11'd16;
  endcase
 endfunction
 wire [3:0] code=low[voice] ? low_cache[voice]:reply_high;
 wire [10:0] q=step_size(step[voice]);
 wire [11:0] delta={1'b0,q>>3}+(code[0] ? {1'b0,q>>2}:12'd0)+(code[1] ? {1'b0,q>>1}:12'd0)+(code[2] ? {1'b0,q}:12'd0);
 // Offset-binary predictor moves saturation to the carry/borrow bit.
 // For positive delta, bit 12 means >4095; for subtraction, it means <0.
 // The 13-bit modular result is exact for any 12-bit predictor/delta.
 wire [12:0] bias_pred={1'b0,~predictor[voice][11],predictor[voice][10:0]};
 wire [12:0] signed_delta={1'b0,delta}^{13{code[3]}};
 wire [12:0] bias_sum=bias_pred+signed_delta+{12'b0,code[3]};
 wire signed [11:0] clipped=bias_sum[12] ? (code[3] ? 12'sh800:12'sh7ff):{~bias_sum[11],bias_sum[10:0]};
 // Only a zero-step decrement underflows; otherwise unsigned 7-bit
 // addition accommodates even the six-bit out-of-range step values.
 wire [3:0] step_inc={1'b0,code[1:0],1'b0}+4'd2;
 wire [6:0] idx={1'b0,step[voice]}+(code[2] ? {3'b0,step_inc}:7'h7f);
 wire [5:0] next_index=(!code[2]&&idx[6]) ? 6'd0:idx>7'd48 ? 6'd48:idx[5:0];
 wire signed [16:0] scaled=$signed(mix_clip)*$signed({1'b0,mix_gain});
 wire signed [11:0] contribution=$signed(scaled[16:5])+$signed({11'b0,(scaled[16]&&(|scaled[4:0]))});
 wire signed [13:0] mixed_accum=accum+(mix_valid ? $signed({{2{contribution[11]}},contribution}) : 14'sd0);
 wire [1:0] current_bank=addr[voice][17] ? 2'd0:bank;
 integer i;
 task automatic receive_table;
  begin
   case(table_byte)
    0:table_start[17:16]<=mem_rdata[1:0];
    1:table_start[15:8]<=mem_rdata;
    2:table_start[7:0]<=mem_rdata;
    3:table_end[9:8]<=mem_rdata[1:0];
    4:table_end[7:0]<=mem_rdata;
    default:begin
     if(table_start<{table_end,mem_rdata})begin
      for(i=0;i<4;i=i+1)if(table_mask[i]&&!busy[i]&&!stop_mask[i])begin
       busy[i]<=1;addr[i]<=table_start;end_addr[i]<={table_end,mem_rdata};
       predictor[i]<=0;step[i]<=0;gain_index[i]<=table_volume;low[i]<=0;
      end
     end
     table_mask<=0;state<=IDLE;
    end
   endcase
   if(table_byte!=5)begin mem_addr[2:0]<=mem_addr[2:0]+3'd1;state<=T_REQ;end
  end
 endtask
 task automatic receive_voice;
  begin low_cache[voice]<=mem_rdata[3:0];reply_high<=mem_rdata[7:4];cache_bank[voice]<=fetch_bank;state<=V_DEC;end
 endtask
 task automatic next_voice;
  begin if(voice==3)state<=V_DONE;else begin voice<=voice+1'b1;state<=V_PREP;end end
 endtask
 always @(posedge clk)begin
  if(reset)begin
   state<=IDLE;busy<=0;low<=0;reply_high<=0;job_mask<=0;table_mask<=0;tick_div<=0;tick_due<=0;
   command_pending<=0;job_pending<=0;sample_id<=0;job_id<=0;job_volume<=0;table_volume<=0;
   job_bank<=0;fetch_bank<=0;table_start<=0;table_end<=0;voice<=0;accum<=0;mix_valid<=0;mix_clip<=0;mix_gain<=0;
   mem_addr<=0;pcm_sample<=0;pcm_valid<=0;overrun<=0;
   for(i=0;i<4;i=i+1)begin addr[i]<=0;end_addr[i]<=0;low_cache[i]<=0;cache_bank[i]<=0;predictor[i]<=0;step[i]<=0;gain_index[i]<=4'd9;end
  end else begin
   pcm_valid<=0;
   // A committed voice contributes exactly once in the following cycle.
   mix_valid<=0;
   if(mix_valid)accum<=mixed_accum;
   if(ce_chip)begin
    if(tick)begin tick_div<=0;tick_due<=1;if(tick_due||tick_running)overrun<=1;end
    else tick_div<=tick_div+1'b1;
   end
   case(state)
    IDLE:if(tick_due)begin tick_due<=tick;voice<=0;accum<=0;state<=V_PREP;end
      else if(job_pending)begin
       job_pending<=0;table_mask<=job_mask&~stop_mask;table_volume<=job_volume;
       table_start<=0;table_end<=0;mem_addr<=sample_addr({8'b0,job_id,3'b0},job_bank);state<=T_REQ;
      end
    T_REQ:if(mem_ready)begin if(mem_reply)receive_table();else state<=T_WAIT;end
    T_WAIT:if(mem_reply)receive_table();
    V_PREP:begin
     if(!busy[voice]||stop_mask[voice])next_voice();
     else if(low[voice]&&cache_bank[voice]==current_bank)state<=V_DEC;
     else begin mem_addr<=sample_addr(addr[voice],bank);fetch_bank<=current_bank;state<=V_REQ;end
    end
    V_REQ:if(mem_ready)begin if(mem_reply)receive_voice();else state<=V_WAIT;end
    V_WAIT:if(mem_reply)receive_voice();
    V_DEC:begin
     if(busy[voice]&&!stop_mask[voice])begin
      predictor[voice]<=clipped;step[voice]<=next_index;
      mix_clip<=clipped;mix_gain<=vol(gain_index[voice]);mix_valid<=1;
      low[voice]<=!low[voice];
      if(low[voice])begin addr[voice]<=addr[voice]+1'b1;if(addr[voice]==end_addr[voice])busy[voice]<=0;end
     end
     next_voice();
    end
    V_DONE:begin
     // Board 0.50 route must precede final PCM16 clipping: MAME 4-voice oracle
     // shows output above half-scale and full-scale clipping.
     if(OUTPUT_HALF_GAIN)
      pcm_sample<=mixed_accum>14'sd4095 ? 16'sh7fff:mixed_accum< -14'sd4096 ? 16'sh8000:{mixed_accum[12:0],3'b0};
     else
      pcm_sample<=mixed_accum>14'sd2047 ? 16'sh7fff:mixed_accum< -14'sd2048 ? 16'sh8000:{mixed_accum[11:0],4'b0};
     pcm_valid<=1;state<=IDLE;
    end
    default:state<=IDLE;
   endcase
   if(command_write)begin
    if(command_pending)begin
     command_pending<=0;
     if(|(command[7:4]&~occupied))begin
      if(job_pending)overrun<=1;
      else begin job_pending<=1;job_id<=sample_id;job_mask<=command[7:4]&~occupied;job_volume<=command[3:0];job_bank<=bank;end
     end
    end else if(command[7])begin command_pending<=1;sample_id<=command[6:0];end
   end
   // Stops override delayed start or sample completion. No stale sampled byte reused.
   for(i=0;i<4;i=i+1)if(stop_mask[i])begin busy[i]<=0;job_mask[i]<=0;table_mask[i]<=0;end
  end
 end
endmodule
