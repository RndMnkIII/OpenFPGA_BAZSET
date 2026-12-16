// Q012: reduce address arithmetic using exact terminal-window predicates and sequential address.
// Conservative Pocket asynchronous 16-bit physical bank engine.
// Exact 1/2/4 word transfers, no speculative bus activity. PSRAM uses
// multiplexed address/data, SRAM uses direct address. Default timing
// budgets are conservative @96MHz; do not exceed 96MHz without re-audit.
// Pin timing / real device initialization must be qualified on hardware.
module dg_pocket_async_bank #(
 parameter bit PSRAM=1,
 parameter integer POWERUP_CYCLES=20000,
 parameter integer ADDR_CYCLES=3,
 parameter integer ADDR_HOLD_CYCLES=1,
 parameter integer TURN_CYCLES=2,
 parameter integer READ_CYCLES=(PSRAM?8:7),
 parameter integer WRITE_SETUP_CYCLES=2,
 parameter integer WRITE_LOW_CYCLES=(PSRAM?8:6),
 parameter integer WRITE_HOLD_CYCLES=2,
 parameter bit FAST_TERMINAL=0,
 parameter bit SHARED_POWERUP_TIMER=0,
 parameter bit READ32_ONLY=0
)(
 input wire clk,cold_reset,req,write,request_prevalid,
 input wire [24:0] addr,
 input wire [2:0] words,
 input wire [63:0] wdata,
 input wire [7:0] mask,
 input wire shared_powerup_ready,
 output reg done,fault,
 output reg [63:0] rdata,
 output wire initialized,
 output wire [22:0] pin_addr,
 inout wire [15:0] pin_dq,
 output wire pin_clk,pin_cre,pin_adv_n,
 output wire [1:0] pin_ce_n,
 output wire pin_oe_n,pin_we_n,pin_ub_n,pin_lb_n
);
 localparam POWERUP=4'd0,IDLE=4'd1,PREP=4'd2,ADDR=4'd3,
            ADDR_HOLD=4'd4,TURN=4'd5,READ=4'd6,WSET=4'd7,
            WLOW=4'd8,WHOLD=4'd9,ADVANCE=4'd10,WAIT_DROP=4'd11;
 reg [3:0] state;
 // Keep legacy 16-bit reload semantics for all parameter values. In
 // shared-startup mode the phase counter only needs to represent the
 // maximum of the seven actual (16-bit truncated) phase reloads.
 function automatic [15:0] max_reload(input [15:0] a,b);
  max_reload=(a>b)?a:b;
 endfunction
 localparam [15:0] PHASE_MAX=max_reload(
   max_reload(max_reload(16'(ADDR_CYCLES-1),16'(ADDR_HOLD_CYCLES-1)),
              max_reload(16'(TURN_CYCLES-1),16'(READ_CYCLES-1))),
   max_reload(max_reload(16'(WRITE_SETUP_CYCLES-1),16'(WRITE_LOW_CYCLES-1)),
              16'(WRITE_HOLD_CYCLES-1)));
 localparam integer TIMER_W=SHARED_POWERUP_TIMER?((PHASE_MAX==0)?1:$clog2({1'b0,PHASE_MAX}+17'd1)):16;
 reg [TIMER_W-1:0] timer;
 reg [22:0] current;
 reg [2:0] size;
 reg [1:0] lane;
 reg saved_write;
 reg [63:0] saved_data;
 reg [7:0] saved_mask;
 // Only specialized connection from bank CDC D4 validity register.
 // Request metadata was checked on the same source launch as held bundle.
 // Production narrow-read banks have only 1/2-word read clients;
 // still accept four-word WRITE/clear/loader transfers in full. Reject an
 // unexpected wider read rather than silently returning truncated data.
 wire valid_request=request_prevalid&&(!READ32_ONLY||write||words==3'd1||words==3'd2);
 wire terminal_lane=({1'b0,lane}+3'd1)==size;
 wire [15:0] wd=saved_data[lane*16 +: 16];
 wire [1:0] wm=saved_mask[lane*2 +: 2];
 wire wrphase=(state==WSET||state==WLOW||state==WHOLD);
 wire addrphase=PSRAM&&(state==ADDR||state==ADDR_HOLD);
 wire active=(addrphase||state==TURN||state==READ||wrphase)&&!cold_reset;
 assign initialized=state!=POWERUP&&!cold_reset;
 assign pin_addr=current;
 assign pin_clk=1'b0;assign pin_cre=1'b0;
 assign pin_adv_n=!(PSRAM&&state==ADDR&&!cold_reset);
 assign pin_ce_n=(PSRAM&&active)?(current[22]?2'b01:2'b10):2'b11;
 assign pin_oe_n=!(state==READ&&!cold_reset);
 assign pin_we_n=!(state==WLOW&&!cold_reset);
 assign pin_ub_n= !(state==READ&&!cold_reset) && !(wrphase&&wm[1]&&!cold_reset);
 assign pin_lb_n= !(state==READ&&!cold_reset) && !(wrphase&&wm[0]&&!cold_reset);
 assign pin_dq=(!cold_reset&&addrphase)?current[15:0]:
               (!cold_reset&&wrphase)?wd:16'hzzzz;
 always @(posedge clk) begin
  if(cold_reset) begin
   state<=POWERUP;timer<=SHARED_POWERUP_TIMER?'0:TIMER_W'(POWERUP_CYCLES-1);current<=0;size<=0;lane<=0;
   saved_write<=0;saved_data<=0;saved_mask<=0;done<=0;fault<=0;rdata<=0;
  end else case(state)
   POWERUP: if(SHARED_POWERUP_TIMER)begin
    if(shared_powerup_ready)state<=IDLE;
   end else if(timer==0)state<=IDLE;else timer<=timer-1'b1;
   IDLE: if(req) begin
    if(!valid_request) begin done<=1;fault<=1;rdata<=0;state<=WAIT_DROP;end
    else begin
     current<=addr[22:0];size<=words;lane<=0;saved_write<=write;
     saved_data<=wdata;saved_mask<=mask;rdata<=0;fault<=0;state<=PREP;
    end
   end
   PREP: begin
    if(saved_write&&wm==0) state<=ADVANCE;
    else if(PSRAM)begin state<=ADDR;timer<=TIMER_W'(ADDR_CYCLES-1);end
    else if(saved_write)begin state<=WSET;timer<=TIMER_W'(WRITE_SETUP_CYCLES-1);end
    else begin state<=READ;timer<=TIMER_W'(READ_CYCLES-1);end
   end
   ADDR: if(timer==0)begin state<=ADDR_HOLD;timer<=TIMER_W'(ADDR_HOLD_CYCLES-1);end
         else timer<=timer-1'b1;
   ADDR_HOLD: if(timer==0)begin state<=TURN;timer<=TIMER_W'(TURN_CYCLES-1);end
              else timer<=timer-1'b1;
   TURN: if(timer==0)begin
     if(saved_write)begin state<=WSET;timer<=TIMER_W'(WRITE_SETUP_CYCLES-1);end
     else begin state<=READ;timer<=TIMER_W'(READ_CYCLES-1);end
    end else timer<=timer-1'b1;
   READ: if(timer==0)begin
    if(READ32_ONLY)begin
     // Reachable lanes are 0/1. Constant upper half prunes the native and
     // existing CDC response_hold storage without moving low data owners.
     if(lane[0])rdata[31:16]<=pin_dq;
     else rdata[15:0]<=pin_dq;
    end else rdata[lane*16+:16]<=pin_dq;
    if(FAST_TERMINAL&&terminal_lane)begin done<=1;state<=WAIT_DROP;end
    else state<=ADVANCE;
   end
         else timer<=timer-1'b1;
   WSET: if(timer==0)begin state<=WLOW;timer<=TIMER_W'(WRITE_LOW_CYCLES-1);end
         else timer<=timer-1'b1;
   WLOW: if(timer==0)begin state<=WHOLD;timer<=TIMER_W'(WRITE_HOLD_CYCLES-1);end
         else timer<=timer-1'b1;
   WHOLD: if(timer==0)begin
    if(FAST_TERMINAL&&terminal_lane)begin done<=1;state<=WAIT_DROP;end
    else state<=ADVANCE;
   end else timer<=timer-1'b1;
   ADVANCE: begin
    if(({1'b0,lane}+3'd1)==size)begin done<=1;state<=WAIT_DROP;end
    else begin lane<=lane+1'b1;current<=current+1'b1;state<=PREP;end
   end
   WAIT_DROP: if(!req)begin done<=0;fault<=0;state<=IDLE;end
   default:state<=IDLE;
  endcase
 end
endmodule
