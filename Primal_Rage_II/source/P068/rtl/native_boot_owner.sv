// BAZSET independent native boot owner for a 32-bit ch3 SDRAM port.
// Normalized paced host commands; NOT a raw APF write interface.
// ch3 ACK is permitted before final pin commit. Launch requires physical idle.
`default_nettype none
module native_boot_owner #(
 parameter integer BIOS_BYTES=524288, FIXED_BYTES=2097152,
 parameter integer CLEAR_UPPER_BYTES=0
)(
 input wire clk,rst,backend_idle,storage_ready,
 input wire cmd_valid, output wire cmd_ready,
 input wire [1:0] cmd_op, input wire [15:0] cmd_slot,
 input wire [31:0] cmd_offset,cmd_data,
 output wire core_release,boot_failed, output reg [1:0] slots_loaded,
 input wire run_req,run_rnw, input wire [26:0] run_addr,
 input wire [31:0] run_din, input wire [3:0] run_be,
 output wire run_ack, output wire [31:0] run_dout,
 output wire ch3_req,ch3_rnw,output wire [26:0] ch3_addr,
 output wire [31:0] ch3_din,output wire [3:0] ch3_be,
 input wire ch3_ack, input wire [31:0] ch3_dout
);
 localparam [1:0] BEGIN_SLOT=0,WORD=1,END_SLOT=2,LAUNCH=3;
 localparam [3:0] CONTROL=0,COLLECT=1,ISSUE=2,ACK=3,DRAIN=4,RUN=5,FAIL=6,
                  CLEAR_WAIT=7,CLEAR_ISSUE=8,CLEAR_ACK=9,CLEAR_DRAIN=10;
 // PR2 retains the source reset clear of the lower 2 MiB. Clear the remainder
 // once on FPGA cold reset, before accepting any BIOS/fixed-ROM data.
 localparam integer CLEAR_WORDS=CLEAR_UPPER_BYTES/4;
 localparam [20:0] CLEAR_LAST_WORD=CLEAR_WORDS-1; // compare acknowledged index, not increment output
 localparam CLEAR_VALID=CLEAR_UPPER_BYTES>=0 && CLEAR_UPPER_BYTES<=6291456 && (CLEAR_UPPER_BYTES%4)==0;
 localparam [19:0] BIOS_WORDS=BIOS_BYTES/4,FIXED_WORDS=FIXED_BYTES/4;
 reg [3:0] state;
 reg slot;
 reg [20:0] words_acked;
 reg [31:0] pending_data;
 reg [1:0] quiet_cycles;
 // 1x/3x are PLL-related. Synchronize idle indication because it is a
 // potentially short supervisory level; release only after settled drain.
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg idle_meta,idle_sync;
 reg initialized;
 wire [19:0] slot_words=slot?FIXED_WORDS:BIOS_WORDS;
 wire [15:0] slot_id=slot?16'd2:16'd0;
 wire clearing=state==CLEAR_WAIT || state==CLEAR_ISSUE || state==CLEAR_ACK || state==CLEAR_DRAIN;
 // All three boot/clear bases have 19 low zero bits. Preserve the low
 // 17 word-address bits directly and share one 6-bit page addition.
 // The maximum possible page is 17 + 15 = 32 (even with an invalid count).
 wire [5:0] owner_page={2'b00,words_acked[20:17]} +
                         (clearing?6'd4:(slot?6'd17:6'd16));
 wire [26:0] owner_addr={2'b00,owner_page,words_acked[16:0],2'b00};
 wire launch_wait=state==CONTROL && cmd_op==LAUNCH && slots_loaded==2'b11 &&
                   (!storage_ready || !idle_sync);
 assign core_release=!rst && state==RUN;
 assign boot_failed=!rst && state==FAIL;
 assign cmd_ready=!rst && initialized && (state==CONTROL || state==COLLECT) && !launch_wait;
 assign ch3_req=!rst && (core_release?run_req:(state==ISSUE || state==CLEAR_ISSUE));
 assign ch3_addr=core_release?run_addr:owner_addr;
 assign ch3_rnw=core_release?run_rnw:1'b0;
 assign ch3_din=core_release?run_din:(clearing?32'b0:pending_data);
 assign ch3_be=core_release?run_be:4'hf;
 assign run_ack=core_release && ch3_ack;
 assign run_dout=ch3_dout;
 always @(posedge clk) begin
  if(rst) begin
   idle_meta<=0; idle_sync<=0; initialized<=0;
   state<=!CLEAR_VALID?FAIL:(CLEAR_WORDS!=0?CLEAR_WAIT:CONTROL);slot<=0;slots_loaded<=0;words_acked<=0;pending_data<=0;quiet_cycles<=0;
  end else begin
   idle_meta<=backend_idle;idle_sync<=idle_meta;
   if(idle_sync) initialized<=1;
   case(state)
    CLEAR_WAIT: if(initialized) state<=CLEAR_ISSUE;
    CLEAR_ISSUE: state<=CLEAR_ACK;
    CLEAR_ACK: if(ch3_ack) begin
      words_acked<=words_acked+1'b1;
      if(words_acked==CLEAR_LAST_WORD) begin quiet_cycles<=0;state<=CLEAR_DRAIN;end
      else state<=CLEAR_ISSUE;
    end
    CLEAR_DRAIN: if(quiet_cycles!=3) quiet_cycles<=quiet_cycles+1'b1;
                 else if(idle_sync) begin words_acked<=0;state<=CONTROL;end
    CONTROL: if(cmd_valid && cmd_ready) begin
     if(cmd_op==BEGIN_SLOT &&
         ((cmd_slot==0 && cmd_data==BIOS_BYTES && !slots_loaded[0]) ||
          (cmd_slot==2 && cmd_data==FIXED_BYTES && !slots_loaded[1]))) begin
      slot<=cmd_slot==2;words_acked<=0;state<=COLLECT;
     end else if(cmd_op==LAUNCH && slots_loaded==2'b11 && storage_ready && idle_sync) state<=RUN;
     else state<=FAIL;
    end
    COLLECT: if(cmd_valid && cmd_ready) begin
     if(cmd_op==WORD && cmd_slot==slot_id && words_acked<slot_words &&
          cmd_offset=={9'b0,words_acked,2'b0}) begin
      pending_data<=cmd_data;state<=ISSUE;
     end else if(cmd_op==END_SLOT && cmd_slot==slot_id && words_acked==slot_words) begin
      quiet_cycles<=0;state<=DRAIN;
     end else state<=FAIL;
    end
    ISSUE: state<=ACK;
    ACK: if(ch3_ack) begin words_acked<=words_acked+1'b1;state<=COLLECT;end
    DRAIN: if(quiet_cycles!=3) quiet_cycles<=quiet_cycles+1'b1;
           else if(idle_sync) begin slots_loaded[slot]<=1;state<=CONTROL;end
    RUN,FAIL: ;
    default: state<=FAIL;
   endcase
  end
 end
endmodule
`default_nettype wire
