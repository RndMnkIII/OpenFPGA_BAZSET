// 32MiB x16 SDR SDRAM controller candidate, 125.833333MHz candidate, CL3, BL1 page commands.
// Reference Micron MT48LC16M16A2 -75: tRCD/tRP >=20ns, tRAS>=44ns,
// tRC/tRFC>=66ns, tWR>=1clk+7.5ns. Conservative delays, open rows.
// D007 isolated candidate: output registers launch on the controller rising edge.
// The phase-shifted external clock samples these stable pins half a cycle later.
// MiSTer DQM shared with A[12:11]; valid high row bits only on ACT.
// Cold reset only; do not reset live contents on game reset.
// 8192 refreshes per 64ms (commercial/industrial), refresh every 820 cycles.
module sdram_word_controller #(
 parameter integer INIT_CYCLES=25166,REFRESH_CYCLES=820,
 parameter bit SINGLE_WORD=0,
 // Opt-in only: upstream owner holds write payload from acceptance through done.
 parameter bit DIRECT_WRITE_PAYLOAD=0
)(
 input wire clk,reset,req,write,
 input wire burst4, // aligned 4-word read; only with SINGLE_WORD=1
 input wire [23:0] addr,input wire [2:0] words,
 input wire [63:0] wdata,input wire [7:0] mask,
 output wire done,output wire [63:0] data,output reg ready,output wire fault,
 output reg [12:0] sdram_a,output reg [1:0] sdram_ba,
 output reg [1:0] sdram_dqm,output wire sdram_cke,sdram_cs_n,
 output wire sdram_ras_n,sdram_cas_n,sdram_we_n,
 inout wire [15:0] sdram_dq
);
 localparam NOP=3'b111,ACT=3'b011,PRE=3'b010,REF=3'b001,MRS=3'b000,RD=3'b101,WR=3'b100;
 localparam INIT=0,INIT_PRE=1,INIT_REF=2,INIT_MODE=3,IDLE=4,PRE_BANK=5,ACT_BANK=6,
 READ_CMD=7,READ_DRAIN=8,WRITE_CMD=9,WRITE_WAIT=10,REF_PRE=11,REF_CMD=12,RESP=13,WAIT=14,INIT_EMR=15;
 reg [3:0] state,next_after_wait;
 // INIT_CYCLES previously truncated into the 16-bit wait counter.
 localparam [15:0] INIT_COUNT=INIT_CYCLES;
 localparam integer WAIT_BITS=(INIT_COUNT>8)?$clog2({1'b0,INIT_COUNT}+17'd1):4;
 // Age is observed only as due. Saturate at an equal-or-higher threshold;
 // retain original 11-bit behavior for thresholds outside 1..2047.
 localparam integer AGE_BITS=(REFRESH_CYCLES>0&&REFRESH_CYCLES<=2047)?$clog2(REFRESH_CYCLES+1):11;
 reg [WAIT_BITS-1:0] wait_count;
 reg [AGE_BITS-1:0] refresh_age;
 reg [2:0] init_refresh;
 reg [3:0] row_valid;
 reg [12:0] rows[0:3];
 // During a request the selected row table entry is the held pending row.
 // The old row is inspected on the acceptance edge, before this overwrite.
 reg [10:0] saved_addr; // bank and column only
 reg [2:0] count,issued,received;
 wire [63:0] saved_wdata;
 wire [7:0] saved_mask;
 reg saved_write,saved_burst,beat_valid;
 reg [2:0] read_pipe;
 reg [2:0] cmd_next;
 // Physical outputs are scalar registered pins with no state feedback.
 // Internal delayed events are separate FFs, so Quartus cannot encode
 // the 3-bit physical SDR command bus as a state-machine output.
 reg pin_ras_n,pin_cas_n,pin_we_n;
 reg command_is_rd,command_is_ref,command_is_mrs;
 reg [12:0] a_next;
 reg [1:0] ba_next;
 reg dq_oe_next;
 reg [15:0] dq_out_next;
 reg dq_oe;reg [15:0] dq_out;
 reg done_p,fault_p;
 reg [63:0] data_p;
 reg [15:0] dq_capture;
 // SINGLE_WORD: keep the physical I/O capture unchanged. Capture result
 // at the NEXT falling edge, allowing a FULL cycle I/O->fabric instead
 // of the previous half cycle. Align response/fault to this edge too.
 // The synchronous adapter/CDC samples at the same following rising
 // edge as the generic path; data is valid before that sampling edge.
 generate if(SINGLE_WORD)begin: one_word
  reg done_n,fault_n,single_n;
  // Shift one captured word per falling edge: full I/O->fabric cycle for every beat.
  reg [63:0] result_n;
  always @(negedge clk)begin
   if(reset)begin done_n<=0;fault_n<=0;single_n<=1;result_n<=0;end
   else begin
    done_n<=done_p;fault_n<=fault_p;
    if(done_p)single_n<=!saved_burst;
    if(beat_valid)result_n<={dq_capture,result_n[63:16]};
   end
  end
  assign done=done_n;assign fault=fault_n;assign data=single_n?{48'd0,result_n[63:48]}:result_n;
 end else begin: multiple_words
  assign done=done_p;assign fault=fault_p;assign data=data_p;
 end endgenerate
 always @(negedge clk) dq_capture<=sdram_dq;
 wire [1:0] bank=saved_addr[10:9];
 wire [12:0] row=rows[bank];
 wire [8:0] col=SINGLE_WORD?{saved_addr[8:2],saved_addr[1:0]|(saved_burst?issued[1:0]:2'd0)}:saved_addr[8:0]+issued;
 wire refresh_due=refresh_age>=REFRESH_CYCLES;
 wire invalid=SINGLE_WORD?(words!=3'd1):(words==0||words>4||({1'b0,addr[8:0]}+words>512));
 // In the single-word bundled-held backend, WRITE_CMD is the sole data/mask
 // consumer and occurs before done. These wires originate in fast-domain FFs.
 // General/multiword callers retain the original acceptance-edge copy.
 generate if(SINGLE_WORD&&DIRECT_WRITE_PAYLOAD)begin: held_write_payload
  assign saved_wdata=wdata;
  assign saved_mask=mask;
 end else begin: captured_write_payload
  reg [63:0] data_q;
  reg [7:0] mask_q;
  assign saved_wdata=data_q;
  assign saved_mask=mask_q;
  always @(posedge clk)begin
   if(reset)begin data_q<=0;mask_q<=0;end
   else if(state==IDLE&&!refresh_due&&req&&!invalid)begin data_q<=wdata;mask_q<=mask;end
  end
 end endgenerate
 assign sdram_ras_n=pin_ras_n;
 assign sdram_cas_n=pin_cas_n;
 assign sdram_we_n=pin_we_n;
 // DQM is a second registered mirror of A[12:11] for separate physical output pins.
 assign sdram_cke=1'b1;assign sdram_cs_n=1'b0;
 assign sdram_dq=dq_oe?dq_out:16'hzzzz;
 // State changes on rising controller edge, external chip samples falling
 // controller edge in the testbench. Read data_p captured one full chip
 // cycle after its CL3 output launches; testbench models tAC delay.
 always @*begin
  cmd_next=NOP;a_next=0;ba_next=bank;dq_oe_next=0;dq_out_next=0;
  case(state)
   INIT_PRE,REF_PRE:begin cmd_next=PRE;a_next[10]=1;end
   INIT_REF,REF_CMD:cmd_next=REF;
   INIT_MODE:begin cmd_next=MRS;a_next=13'h230;ba_next=0;end
   // Pocket mobile SDRAM: extended mode register, full array, full drive.
   INIT_EMR:begin cmd_next=MRS;a_next=13'h000;ba_next=2'b10;end
   PRE_BANK:cmd_next=PRE;
   ACT_BANK:begin cmd_next=ACT;a_next=row;end
   READ_CMD:begin cmd_next=RD;a_next[8:0]=col;end
   WRITE_CMD:begin cmd_next=WR;a_next[8:0]=col;a_next[12:11]=~(SINGLE_WORD?saved_mask[1:0]:saved_mask[issued*2+:2]);dq_oe_next=1;dq_out_next=SINGLE_WORD?saved_wdata[15:0]:saved_wdata[issued*16+:16];end
   default:;
  endcase
 end
 // A single physical command/data_p pipeline keeps all chip command spacing unchanged.
 // The read pipeline now tracks the issued command register, not its source state.
 always @(posedge clk) begin
  if(reset)begin pin_ras_n<=1;pin_cas_n<=1;pin_we_n<=1;
   command_is_rd<=0;command_is_ref<=0;command_is_mrs<=0;sdram_a<=0;sdram_ba<=0;sdram_dqm<=0;dq_oe<=0;dq_out<=0;end
  else begin
   pin_ras_n<=cmd_next[2];pin_cas_n<=cmd_next[1];pin_we_n<=cmd_next[0];
   command_is_rd<=cmd_next==RD;command_is_ref<=cmd_next==REF;command_is_mrs<=cmd_next==MRS;
   sdram_a<=a_next;sdram_ba<=ba_next;sdram_dqm<=a_next[12:11];dq_oe<=dq_oe_next;dq_out<=dq_out_next;end
 end
 task delay_to(input [15:0] n,input [3:0] s);
 begin wait_count<=n-1;next_after_wait<=s;state<=WAIT;end
 endtask
 always @(posedge clk)begin
  done_p<=0;fault_p<=0;
  if(reset)begin
   state<=INIT;wait_count<=INIT_CYCLES;next_after_wait<=IDLE;init_refresh<=0;ready<=0;refresh_age<=0;
   row_valid<=0;saved_addr<=0;count<=0;issued<=0;received<=0;read_pipe<=0;saved_write<=0;saved_burst<=0;beat_valid<=0;data_p<=0;
  end else begin
   beat_valid<=read_pipe[2];
   if(SINGLE_WORD&&read_pipe[2])received<=received+1'b1;
   if(ready&&!(&refresh_age))refresh_age<=refresh_age+1'b1;
   // Reset refresh timer only after the physical command has reached the chip.
   if(command_is_ref||command_is_mrs)refresh_age<=0;
   if(command_is_mrs)ready<=1;
   read_pipe<={read_pipe[1:0],command_is_rd};
   if(!SINGLE_WORD&&read_pipe[2])begin data_p[received*16+:16]<=dq_capture;received<=received+1'b1;end
   case(state)
   INIT:if(wait_count==0)state<=INIT_PRE;else wait_count<=wait_count-1'b1;
   INIT_PRE:delay_to(1,INIT_REF);
   INIT_REF:begin init_refresh<=init_refresh+1'b1;delay_to(8,init_refresh==7?INIT_MODE:INIT_REF);end
   INIT_MODE:delay_to(2,INIT_EMR);
   INIT_EMR:delay_to(2,IDLE);
   IDLE:if(refresh_due)state<=REF_PRE;
    else if(req)begin
     if(invalid)begin data_p<=0;fault_p<=1;done_p<=1;state<=RESP;end
     else begin
      saved_addr<={addr[23:22],addr[8:0]};rows[addr[23:22]]<=addr[21:9];count<=words;issued<=0;received<=0;saved_write<=write;saved_burst<=burst4&&!write;data_p<=0;
      if(row_valid[addr[23:22]]&&rows[addr[23:22]]==addr[21:9])state<=write?WRITE_CMD:READ_CMD;
      else if(row_valid[addr[23:22]])state<=PRE_BANK;else state<=ACT_BANK;
     end
    end
   PRE_BANK:begin row_valid[bank]<=0;delay_to(1,ACT_BANK);end
   ACT_BANK:begin row_valid[bank]<=1;delay_to(1,saved_write?WRITE_CMD:READ_CMD);end
   READ_CMD:begin issued<=issued+1'b1;if(SINGLE_WORD?(!saved_burst||issued==3'd3):(issued+1==count))state<=READ_DRAIN;end
   READ_DRAIN:if(read_pipe[2]&&(SINGLE_WORD?(!saved_burst||received==3'd3):(received+1==count)))begin done_p<=1;state<=RESP;end
   WRITE_CMD:begin issued<=issued+1'b1;if(SINGLE_WORD||issued+1==count)delay_to(2,WRITE_WAIT);end
   WRITE_WAIT:begin done_p<=1;state<=RESP;end
   REF_PRE:begin row_valid<=0;delay_to(1,REF_CMD);end
   REF_CMD:delay_to(8,IDLE);
   RESP:state<=IDLE;
   WAIT:if(wait_count==0)state<=next_after_wait;else wait_count<=wait_count-1'b1;
   default:state<=INIT;
   endcase
  end
 end
endmodule

