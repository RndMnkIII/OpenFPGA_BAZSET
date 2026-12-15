// M493 UNSELECTED GP2 PISCES original SUB FX68K A6 task context probe.
// Source semantics: MAME kaneko_pisces.cpp track_bg15_coverage()/vblank().
// This module makes seven *real* SUB RAM 16-bit big-endian reads and checks
// A6+8 task->param, param+4 destination, param+8/10 dimension-minus-one,
// and A6 task word C000 completion bits. NO synthetic protection reply.
// Each RAM request stays asserted until physical ACK; release before next.
// A6 from proposed M489 actual FX68K address register (not selected yet).
module gp2_pisces_native_A6_task_probe_m493(
 input wire clk,reset,active,pending_girl,begin_probe,
 input wire[23:0]sub_cpu_a6,expected_param,
 output wire sub_ram_rd_req,
 output wire[23:0] sub_ram_rd_byte_addr,
 input wire sub_ram_rd_ack,
 input wire[15:0] sub_ram_rd_word,
 output reg done=0,valid_task_param=0,task_complete=0,rejected=0,
 output reg[23:0] bound_task=0,bound_param=0,decoded_dest=0,
 output reg[15:0] width_minus_one=0,height_minus_one=0,
 output reg[15:0] verified_read_count=0
);
localparam[1:0]IDLE=0,RD=1,ACK_DROP=2,EVAL=3;
reg[1:0]state=IDLE;
reg[2:0]which=0;
reg[15:0]words[0:6];
wire a6_in_range=sub_cpu_a6>=24'h100000&&sub_cpu_a6<=24'h13fff0&& !sub_cpu_a6[0];
wire param_in_range=expected_param>=24'h100000&&expected_param<=24'h13fff0&&!expected_param[0];
wire still_context=active&&pending_girl&&sub_cpu_a6==bound_task&&expected_param==bound_param;
assign sub_ram_rd_req=(state==RD)&&still_context;
assign sub_ram_rd_byte_addr=
 (which==0)?bound_task+24'd8:
 (which==1)?bound_task+24'd10:
 (which==2)?bound_param+24'd4:
 (which==3)?bound_param+24'd6:
 (which==4)?bound_param+24'd8:
 (which==5)?bound_param+24'd10:bound_task;
wire[31:0]param_read={words[0],words[1]};
wire[31:0]dest_read={words[2],words[3]};
wire context_valid=
  param_read=={8'h00,bound_param} &&
  dest_read>=32'h00400000&&dest_read<32'h00500000&& !dest_read[0]&&
  words[4]==16'h00ff&&words[5]==16'h00ff;
always @(posedge clk)begin
 done<=0;
 if(reset||!active)begin
  state<=IDLE;which<=0;
  done<=0;valid_task_param<=0;task_complete<=0;rejected<=0;
  bound_task<=0;bound_param<=0;decoded_dest<=0;
  width_minus_one<=0;height_minus_one<=0;verified_read_count<=0;
 end else if(state!=IDLE&&!still_context)begin
  state<=IDLE;done<=0;valid_task_param<=0;task_complete<=0;
  rejected<=1;which<=0;
 end else case(state)
 IDLE:if(begin_probe&&pending_girl)begin
  done<=0;valid_task_param<=0;task_complete<=0;
  rejected<=0;verified_read_count<=0;
  if(a6_in_range&&param_in_range)begin
   bound_task<=sub_cpu_a6;bound_param<=expected_param;
   which<=0;state<=RD;
  end else begin
   rejected<=1;done<=1;
  end
 end
 RD:if(sub_ram_rd_ack)begin
   words[which]<=sub_ram_rd_word;
   if(verified_read_count!=16'hffff)verified_read_count<=verified_read_count+1'b1;
   state<=ACK_DROP;
 end
 ACK_DROP:if(!sub_ram_rd_ack)begin
  if(which==3'd6)state<=EVAL;
  else begin which<=which+1'b1;state<=RD;end
 end
 EVAL:begin
  decoded_dest<=dest_read[23:0];
  height_minus_one<=words[4];width_minus_one<=words[5];
  valid_task_param<=context_valid;
  task_complete<=context_valid&&((words[6]&16'hc000)==16'hc000);
  rejected<=!context_valid;
  done<=1;state<=IDLE;
 end
 endcase
end
endmodule
