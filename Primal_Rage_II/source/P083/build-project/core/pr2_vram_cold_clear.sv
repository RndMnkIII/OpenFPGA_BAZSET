// BAZSET cold VRAM initialization master for the direct PSRAM controller port.
// The source cold reset clears lower 1 MiB VRAM. Initialize upper 1 MiB plus
// the 2 KiB linear read-overfetch tail once, before the guest may access VRAM.
// Write accepts are POSTED; c_busy only reports command acceptance, not pin
// commit. Write distinct canaries at both endpoints before checking either, then restore both.
// This verifies nonzero posted-write/read transport before handoff; zero-only
// readback cannot detect stuck-zero or read-lane permutation faults.
`default_nettype none
module pr2_vram_cold_clear #(
 parameter integer CLEAR_BYTES=1050624,
 // Maximum consecutive no-progress clocks. Default 2^20 (~10.32 ms at 101.6 MHz).
 // This is intentionally far longer than PSRAM's 150 us initialization wait.
 parameter integer WATCHDOG_BITS=20
)(
 input wire clk,reset,
 input wire c_busy,c_ready,input wire [63:0] c_dout,
 output wire clear_owns,output wire graphics_ready,output wire fault,
 output wire c_rd,c_we,output wire [24:0] c_addr,
 output wire [7:0] c_count,c_be,output wire [63:0] c_din
);
 localparam WAIT_CLEAR=0,WRITE=1,FENCE_REQ=2,FENCE_ACK=3,DRAIN=4,RUN=5,FAIL=6,FENCE_WRITE=3'd7;
 localparam [63:0] CANARY=64'hA619C35E8072B4DF;
 localparam integer CLEAR_WORDS=CLEAR_BYTES/8;
 localparam [17:0] LAST_INDEX=18'(CLEAR_WORDS-1);
 localparam VALID=CLEAR_BYTES>0 && CLEAR_BYTES<=1050624 && CLEAR_BYTES%8==0;
 reg [2:0] state=WAIT_CLEAR;
 // 1MiB/8=0x20000; last valid address for full clear is 0x400ff.
 reg [17:0] index=0;
 reg [1:0] settle=0;
 // 0/1 write first/last, 2/3 verify, 4/5 restore, 6/7 verify zero.
 reg [2:0] probe=0;
 wire [63:0] expected=probe[2]?64'b0:(probe[0]?~CANARY:CANARY);

 // The watchdog counts time since actual forward progress. In DRAIN the
 // complete four-idle-clock fence, not an isolated idle clock, is progress.
 // Split the counter to avoid adding a 20-bit increment chain to clk3 timing.
 localparam integer WD_LO_BITS=(WATCHDOG_BITS+1)/2;
 localparam integer WD_HI_BITS=WATCHDOG_BITS-WD_LO_BITS;
 reg [WD_LO_BITS-1:0] wd_lo=0;
 reg [WD_HI_BITS-1:0] wd_hi=0;
 wire progress=((state==WAIT_CLEAR||state==WRITE||state==FENCE_WRITE||state==FENCE_REQ)&&!c_busy)
             || (state==FENCE_ACK&&c_ready)
             || (state==DRAIN&&!c_busy&&settle==3);
 wire watch=(state<=DRAIN||state==FENCE_WRITE)&&!progress;
 wire expired=(&wd_lo)&&(&wd_hi);
 assign clear_owns=state!=RUN;
 assign graphics_ready=!reset&&state==RUN;
 assign fault=!reset&&state==FAIL;
 assign c_addr=25'h0020000+{7'b0,index};
 assign c_count=1;
 assign c_be=8'hff;
 assign c_din=state==FENCE_WRITE?expected:64'b0;
 assign c_we=!reset&&(state==WRITE||state==FENCE_WRITE)&&!c_busy;
 assign c_rd=!reset&&state==FENCE_REQ&&!c_busy;
 always @(posedge clk) begin
  if(reset||!watch)begin wd_lo<=0;wd_hi<=0;end
  else if(!expired)begin
   wd_lo<=wd_lo+1'b1;
   if(&wd_lo)wd_hi<=wd_hi+1'b1;
  end
 end
 always @(posedge clk) begin
  if(reset)begin state<=VALID?WAIT_CLEAR:FAIL;index<=0;settle<=0;probe<=0;end
  else if(watch&&expired)state<=FAIL;
  else case(state)
   WAIT_CLEAR: if(!VALID)state<=FAIL;else if(!c_busy)state<=WRITE;
   WRITE: if(!c_busy)begin
     // Equivalent constant test; no carry-result dependency in terminal branch.
     if(index==LAST_INDEX)begin index<=0;probe<=0;state<=FENCE_WRITE;end
     else index<=index+1'b1;
   end
   FENCE_WRITE: if(!c_busy)begin
     // Complete both writes before any read; aliases cannot satisfy both patterns.
     if(!probe[0] && CLEAR_WORDS>1)begin index<=LAST_INDEX;probe<=probe+1'b1;end
     else begin index<=0;probe<={probe[2],2'b10};state<=FENCE_REQ;end
   end
   FENCE_REQ: if(!c_busy)state<=FENCE_ACK;
   FENCE_ACK: if(c_ready)begin
     if(c_dout==expected)begin
       if(!probe[0]&&CLEAR_WORDS>1)begin
         index<=LAST_INDEX;probe<=probe+1'b1;state<=FENCE_REQ;
       end else if(!probe[2])begin
         index<=0;probe<=3'd4;state<=FENCE_WRITE;
       end else begin settle<=0;state<=DRAIN;end
     end else state<=FAIL;
   end
   DRAIN: if(c_busy)settle<=0;else if(settle==3)state<=RUN;else settle<=settle+1'b1;
   RUN,FAIL: ;
   default: state<=FAIL;
  endcase
 end
endmodule
`default_nettype wire
