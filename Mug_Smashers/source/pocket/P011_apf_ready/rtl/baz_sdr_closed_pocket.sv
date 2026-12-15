// Pocket mobile SDRAM candidate, source-level command tests only; no physical timing qualification.
// B172 controlled earlier DQ aperture experiment, preserves total recovery.
// Physical READ-to-PRE, refresh admission and ACK cadence unchanged.
// T_RTP is positive (validated at elaboration); only READ countdown moves.
// Independent SDR SDRAM closed-page backend. 16-bit data, BL4 reads,
// single masked writes. Timing parameters are cycles, NOT qualified defaults.
// External PLL/clock phase and I/O cells are required for physical operation.
module baz_sdr_closed_pocket #(
 parameter integer ROW_BITS=12,COL_BITS=9,
 parameter integer POWERUP=24000,CL=3,T_RCD=3,T_RAS=6,T_RP=3,T_RC=9,
 parameter integer T_WR=3,T_RTP=2,T_RFC=10,T_MRD=2,REFRESH_MAX=900,
 parameter bit SHORT_PRE=0, REGISTERED_LAUNCH=0, AUTO_APERTURE=0, EARLY_ACK=0
)(
 input logic clk,capture_clk,read_clk,rst,
 input wire capture_early,
 input logic b_req,b_write,
 input logic [22:0] b_word_addr,
 input logic [1:0] b_we,
 input logic [15:0] b_wdata,
 output logic b_ready,b_ack,
 output logic [63:0] b_rdata,
 output logic operational,idle,fault,
 output logic sd_cke,sd_ncs,sd_nras,sd_ncas,sd_nwe,
 output logic [12:0] sd_a,
 output logic [1:0] sd_ba,sd_dqm,
 output logic [15:0] dq_out,
 output logic dq_oe,
 input logic [15:0] dq_in
);
 localparam integer AB=ROW_BITS+COL_BITS+2;
 localparam integer MARGIN=T_RCD+CL+4+T_WR+T_RTP+T_RAS+T_RP+T_RC+T_RFC+20;
 // ACT-to-PRE is already at least tRAS. Optional shorter wait still
 // guarantees both tRP and remaining tRC, without changing memory contents.
 localparam integer RC_REMAIN=SHORT_PRE?T_RC-T_RAS:T_RC;
 localparam integer PRE_WAIT=RC_REMAIN>T_RP?RC_REMAIN:T_RP;
 localparam integer MAX_WAIT=POWERUP+T_RCD+T_RAS+T_RP+T_RC+T_WR+T_RTP+T_RFC+T_MRD+CL+1;
 localparam integer WW=$clog2(MAX_WAIT+1),RW=$clog2(REFRESH_MAX+1),AW=$clog2(T_RAS+2);
 typedef enum logic [4:0] {POWER,INIT_PRE,INIT_REF1,INIT_REF2,INIT_MRS,INIT_EMRS,DELAY,IDLE,
  ACT,COLUMN,RDATA,RECOVER,PRE,COMPLETE,REFRESH,POST_ACK_GAP} state_t;
 state_t state,next_state;
 logic [WW-1:0] counter;
 logic [RW-1:0] age;
 logic [AW-1:0] active_age;
 logic initialized,active,write_latched;
 logic [22:0] address;
 logic [1:0] mask,lane;
 logic [15:0] data;
 // Accepted write data is held through ACT, tRCD and COLUMN. Launch the
 // stable data half a forwarded SDR clock cycle before the SDRAM samples.
 // No command/OE, read aperture, or controller transaction-cycle changes.
 logic [15:0] data_out_q;
 always_ff @(negedge capture_clk) data_out_q<=data;
 // Pin-aperture capture is unchanged; a separate fabric response is published
 // on the existing PRE edge before the unchanged ACK. Never expose partial
 // in-flight lane data as a completed response.
 logic [63:0] raw_rdata;
 logic [15:0] dq_capture;
 logic read_sample_pending;
 // Separate PLL output: nominal capture 795 ps before the next forwarded edge.
 // Still a full related-clock transfer into the following sys rising edge.
 always_ff @(posedge read_clk) dq_capture<=dq_in;
 wire due=age>=RW'(REFRESH_MAX-MARGIN);
 assign operational=initialized&&!fault;
 assign idle=state==IDLE&&!b_ack;
 assign b_ready=operational&&idle&&!due;
 // Address geometry: low columns, then rows, then bank. All supported
 // geometries fit in the supplied 23-bit word-address interface.
 // Project the exact entering command onto dedicated registers. No added
 // SDR cycle: these registers update on the same edge as the state.
 logic [2:0] cmd_q;
 logic [12:0] addr_q;
 logic [1:0] ba_q,dqm_q;
 logic oe_q,cke_q;
 // Drive the DQ bus before the WRITE command edge, and release on the
 // forwarded falling edge after the WRITE is sampled. No read can be
 // active here: the state machine is exclusively in the pending write.
 // This gives output enable the same half-clock aperture as write data.
 always_ff @(negedge capture_clk or posedge rst)
  if(rst)oe_q<=0;
  else oe_q<=state==DELAY&&counter==0&&next_state==COLUMN&&write_latched;
 // Registered pad signals, no post-register gates. Dedicated IO registers
 // are requested by QSF. Async assertion, synchronized local release.
 always_comb begin
  sd_cke=cke_q;sd_ncs=!cke_q;
  {sd_nras,sd_ncas,sd_nwe}=cmd_q;
  sd_a=addr_q;sd_ba=ba_q;sd_dqm=dqm_q;
  dq_out=data_out_q;dq_oe=oe_q;
 end
 always_ff @(posedge clk or posedge rst) begin
  if(rst)begin cmd_q<=3'b111;addr_q<=0;ba_q<=0;dqm_q<=3;cke_q<=0;end
  else begin
  cmd_q<=3'b111;addr_q<=0;ba_q<=0;dqm_q<=initialized?2'b00:2'b11;cke_q<=1;
  case(state)
   POWER:if(counter==0)begin cmd_q<=3'b010;addr_q[10]<=1;end
   DELAY:if(counter==0)case(next_state)
    INIT_REF1,INIT_REF2:cmd_q<=3'b001;
    INIT_MRS:begin cmd_q<=3'b000;addr_q<=13'(512+16*CL+2);end
    INIT_EMRS:begin cmd_q<=3'b000;addr_q<=0;ba_q<=2'b10;end
    COLUMN:begin
     cmd_q<=write_latched?3'b100:3'b101;
     addr_q[COL_BITS-1:0]<=address[COL_BITS-1:0];ba_q<=address[AB-1-:2];
     if(write_latched)dqm_q<=~mask;
    end
    default:;
   endcase
   IDLE:if(due)cmd_q<=3'b001;
    else if(b_req&&b_ready&& !((!b_write&&b_word_addr[1:0]!=0)||(b_write&&b_we==0)||(b_word_addr>>AB)!=0))begin
     cmd_q<=3'b011;addr_q[ROW_BITS-1:0]<=b_word_addr[COL_BITS+:ROW_BITS];ba_q<=b_word_addr[AB-1-:2];
    end
   RECOVER:if(counter==0&&active_age>=AW'(T_RAS))begin cmd_q<=3'b010;ba_q<=address[AB-1-:2];end
   POST_ACK_GAP:if(due)cmd_q<=3'b001;
   default:;
  endcase
  end
 end
 task automatic wait_to(input logic [WW-1:0] cycles,input state_t dest);
  begin counter<=cycles;next_state<=dest;state<=DELAY;end
 endtask
 always_ff @(posedge clk)begin
  if(rst)begin
   state<=POWER;next_state<=POWER;counter<=WW'(POWERUP);age<=0;active_age<=0;
   initialized<=0;active<=0;fault<=0;b_ack<=0;b_rdata<=0;raw_rdata<=0;read_sample_pending<=0;
   address<=0;data<=0;mask<=0;lane<=0;write_latched<=0;
  end else begin
   b_ack<=0;
   read_sample_pending<=state==RDATA&&counter<=1;
   if(read_sample_pending)raw_rdata<={dq_capture,raw_rdata[63:16]};
   // Preload data during IDLE independently of request/tag comparison.
   // Accepted transaction still captures its data on IDLE->ACT; hold
   // through driven WRITE COLUMN. Undriven DQ is not an external pin.
   if(state==IDLE)data<=b_wdata;
   if(initialized&&age<RW'(REFRESH_MAX))age<=age+1'b1;
   if(active&&active_age<AW'(T_RAS))active_age<=active_age+1'b1;
   if(b_req&&!b_ready)fault<=1;
   case(state)
    POWER:if(counter==0)state<=INIT_PRE;else counter<=counter-1'b1;
    INIT_PRE:wait_to(WW'(T_RP),INIT_REF1);
    INIT_REF1:wait_to(WW'(T_RFC),INIT_REF2);
    INIT_REF2:wait_to(WW'(T_RFC),INIT_MRS);
    INIT_MRS:wait_to(WW'(T_MRD),INIT_EMRS);
    INIT_EMRS:wait_to(WW'(T_MRD),IDLE);
    DELAY:if(counter==0)begin state<=next_state;if(next_state==IDLE&&!initialized)begin initialized<=1;age<=0;end end
          else counter<=counter-1'b1;
    IDLE:if(due)state<=REFRESH;
         else if(b_req&&b_ready)begin
          if((!b_write&&b_word_addr[1:0]!=0)||(b_write&&b_we==0)||(b_word_addr>>AB)!=0)fault<=1;
          else begin address<=b_word_addr;write_latched<=b_write;mask<=b_we;state<=ACT;end
         end
    ACT:begin active<=1;active_age<=0;wait_to(WW'(T_RCD),COLUMN);end
    COLUMN:if(write_latched)begin counter<=WW'(T_WR);state<=RECOVER;end
           else begin counter<=WW'(CL+int'(REGISTERED_LAUNCH)-1-int'(AUTO_APERTURE&&capture_early));lane<=0;state<=RDATA;end
    RDATA:if(counter>1)counter<=counter-1'b1;
          else begin
           if(lane==3)begin counter<=WW'(T_RTP+1+int'(AUTO_APERTURE&&capture_early));state<=RECOVER;end
           else begin lane<=lane+1'b1;counter<=1;end
          end
    RECOVER:if(counter!=0)counter<=counter-1'b1;
            else if(active_age>=AW'(T_RAS))state<=PRE;
    PRE:begin
     if(!write_latched)b_rdata<=raw_rdata;
     // Data/write result complete; precharge recovery still controls admission.
     if(EARLY_ACK)b_ack<=1;
     active<=0;wait_to(WW'(PRE_WAIT),COMPLETE);
    end
    COMPLETE:begin
     if(EARLY_ACK)state<=POST_ACK_GAP;
     else begin b_ack<=1;state<=IDLE;end
    end
    // Preserve the old post-COMPLETE blocked-admission cycle exactly.
    POST_ACK_GAP:if(due)state<=REFRESH;else state<=IDLE;
    REFRESH:begin age<=0;wait_to(WW'(T_RFC),IDLE);end
    default:begin fault<=1;state<=POWER;end
   endcase
  end
 end
 initial begin
  if(ROW_BITS<1||ROW_BITS>13||COL_BITS<2||COL_BITS>10||AB>23||
    POWERUP<1||CL<2||CL>3||T_RCD<1||T_RAS<1||T_RP<1||T_RC<1||
    T_WR<1||T_RTP<1||T_RFC<1||T_MRD<1||REFRESH_MAX<=MARGIN)
    $fatal(1,"invalid SDRAM geometry/timing");
 end
endmodule

 // Generic SDR pad launch. Controller outputs stable for half a cycle before
 // registration. SDRAM clocks on the FOLLOWING rising edge, not the state entry.
 module baz_sdr_pin_launch_pocket(
 input wire clk,rst,
 input wire cs,cke,
 input wire [2:0] cmd,
 input wire [12:0] addr,
 input wire [1:0] ba,dqm,
 input wire [15:0] data,
 input wire oe,
 output reg pin_cs,pin_cke,
 output reg [2:0] pin_cmd,
 output reg [12:0] pin_addr,
 output reg [1:0] pin_ba,pin_dqm,
 output reg [15:0] pin_data,
 output reg pin_oe
 );
 always @(negedge clk or posedge rst) begin
   if(rst) begin pin_cs<=1;pin_cke<=0;pin_cmd<=7;pin_addr<=0;pin_ba<=0;pin_dqm<=2'b11;pin_data<=0;pin_oe<=0;end
   else begin pin_cs<=cs;pin_cke<=cke;pin_cmd<=cmd;pin_addr<=addr;pin_ba<=ba;pin_dqm<=dqm;pin_data<=data;pin_oe<=oe;end
 end
 endmodule
