// GP2 R67 NEW PICTURE REARM candidate: MAME main new girl queue request cancels old pending task without waiting for pending to go low.
// M461 coverage-safe source-only based on M431 GP2 PISCES HLE deferred bitmap publication gate.
// NOT SELECTED IN FILES.QIP / QUARTUS; no native MCU firmware; source demonstrates backpressure
// and a strict no-fabricated-ack boundary; not recovered NEC uPD78324 firmware.
// MAME kaneko_pisces.cpp::vblank waits for bound decoder task word high
// bits C000, valid BG15 destination and exact scroll/dest half alignment.
// Caller must supply real CPU2 task/param and original framebuffer context.
// First write descriptor+2=0xE000, then descriptor=nonzero popcount ONLY
// after native M420 scanner issued all 1792 32-bit words into MAIN RAM.
module gp2_pisces_deferred_completion_gate_m461(
 input wire clk,reset,active,
 input wire pending_request,request_new_picture,coverage_safe,
 input wire[15:0] pending_descriptor_offset,
 input wire vblank_tick,
 input wire param_bound,task_bound,sub_task_complete,
 input wire[23:0] decoded_dest_byte,
 input wire[8:0] scrollx_reg,field_origin_x,
 output reg scanner_start=0,
 output wire scanner_cancel,
 input wire scanner_done,
 input wire[15:0] scanner_words_written,scanner_popcount,
 output wire reply_req,
 output wire[23:0]reply_byte_addr,
 output wire[15:0]reply_word_data,
 input wire reply_ack,
 input wire reply_inflight,
 output reg clear_pending_pulse=0,
 output reg complete_pulse=0,
 output reg[15:0]not_ready_vblank_count=0,
 output wire[2:0] diagnostic_state,
 output reg[15:0]invalid_scans=0
);
localparam[2:0]IDLE=0,WAIT_SCANNER=1,WRITE_OFFSET=2,
 ACK_DROP_OFFSET=3,WRITE_COUNT=4,ACK_DROP_COUNT=5,WAIT_PENDING_DROP=6;
reg[2:0]state=IDLE;
assign diagnostic_state=state;
reg prior_vblank=0;
reg[15:0]descriptor_held=0,count_held=0;
wire fresh_vblank=vblank_tick&&!prior_vblank;
wire dest_valid=decoded_dest_byte>=24'h400000 &&
                decoded_dest_byte<24'h500000;
wire[8:0]dest_col=decoded_dest_byte[9:1];
wire[8:0]scroll_col=scrollx_reg+9'd66+field_origin_x;
wire HLE_real_context_ready=active&&pending_request&&coverage_safe&&
       param_bound&&task_bound&&sub_task_complete&&dest_valid&&
       (scroll_col==dest_col);
assign scanner_cancel=(state==WAIT_SCANNER)&&(!pending_request||!active||!coverage_safe||request_new_picture);
// A granted count has crossed the irreversible physical write boundary.
// Before grant, a lost coverage epoch can cancel. After grant, keep the
// exact transaction stable until the physical owner acknowledges it.
wire count_granted=(state==WRITE_COUNT)&&reply_inflight;
assign reply_req=(state==WRITE_OFFSET||state==WRITE_COUNT)&&
                 pending_request&&active&&(coverage_safe||count_granted)&&!request_new_picture;
assign reply_byte_addr=(24'h100000+{8'd0,descriptor_held})+
                   ((state==WRITE_OFFSET)?24'd2:24'd0);
assign reply_word_data=(state==WRITE_OFFSET)?16'he000:count_held;
always @(posedge clk)begin
 scanner_start<=0;clear_pending_pulse<=0;complete_pulse<=0;
 prior_vblank<=vblank_tick;
 if(reset||!active||request_new_picture)begin
  state<=IDLE;prior_vblank<=0;
  descriptor_held<=0;count_held<=0;
  not_ready_vblank_count<=0;invalid_scans<=0;
 end else case(state)
  IDLE:if(pending_request&&fresh_vblank)begin
   if(HLE_real_context_ready)begin
    descriptor_held<=pending_descriptor_offset;
    scanner_start<=1;
    state<=WAIT_SCANNER;
   end else if(not_ready_vblank_count!=16'hffff)
    not_ready_vblank_count<=not_ready_vblank_count+1'b1;
  end
  WAIT_SCANNER:begin
   if(!pending_request)state<=IDLE;
   else if(!coverage_safe)state<=IDLE;
   else if(scanner_done)begin
    if(scanner_popcount!=0&&scanner_words_written==16'd1792)begin
     // M804: Current official MAME PISCES vblank() publishes both
     // descriptor+2=0xE000 and descriptor=nonzero bitmap popcount,
     // after full 1792 original 32bit bitmap words. Each physically
     // ACKed on native B25 port0; never publish an unacknowledged reply.
     count_held<=scanner_popcount;
     state<=WRITE_OFFSET;
    end else begin
     if(invalid_scans!=16'hffff)invalid_scans<=invalid_scans+1'b1;
     state<=IDLE; // retry only on a later native VBLANK
    end
   end
  end
  WRITE_OFFSET:begin
   if(!pending_request||!coverage_safe)state<=IDLE;
   else if(reply_ack)state<=ACK_DROP_OFFSET;
  end
  ACK_DROP_OFFSET:begin
   if(!pending_request||!coverage_safe)state<=IDLE;
   else if(!reply_ack)state<=WRITE_COUNT;
  end
  WRITE_COUNT:begin
   // An acknowledged count is already visible to MAIN. It must retire
   // even if an unrelated decoder write changes coverage readiness.
   if(reply_ack)state<=ACK_DROP_COUNT;
   else if(!pending_request||(!coverage_safe&&!reply_inflight))state<=IDLE;
  end
  ACK_DROP_COUNT:begin
   if(!reply_ack)begin
    clear_pending_pulse<=1;complete_pulse<=1;
    state<=WAIT_PENDING_DROP;
   end
  end
  WAIT_PENDING_DROP:if(!pending_request)state<=IDLE;
  default:state<=IDLE;
 endcase
end
endmodule
