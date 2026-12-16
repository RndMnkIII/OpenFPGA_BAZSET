// Q012 OPTIONAL: collapse accumulator into response (rdata only qualified by done).
// Same-clock held-input mode: wdata/mask MUST remain stable from req until done.
// Production rowtail router and immutable bank owner meet this contract.
// Normal request_hold CDC capture remains selected; only idle native payload is unspecified.
// Q012: exact terminal-window predicates and sequential address counter.
// DGP005: prevent accidental entry to PSRAM die configuration register.
// 16MiB PSRAM contains two 4M x 16 dies. Last word of each die is
// implemented as byte-enabled shadow registers, never touched on pins.
// Ordinary burst1/2/4 preserved; exceptional burst split into word accesses.
// Use cold_reset only, together with the physical controller.
module dg_pocket_psram_guard #(parameter bit FAST_ORDINARY=0) (
 input wire clk, cold_reset,
 input wire req, write,
 input wire [24:0] addr,
 input wire [2:0] words,
 input wire [63:0] wdata,
 input wire [7:0] mask,
 output wire ready,
 output reg done, fault,
 output reg [63:0] rdata,
 output wire native_req,
 output wire native_write,
 output wire [22:0] native_addr,
 output wire [2:0] native_words,
 output wire [63:0] native_wdata,
 output wire [7:0] native_mask,
 input wire native_done,native_fault,
 input wire [63:0] native_rdata
);
 localparam IDLE=3'd0, ISSUE=3'd1, BACK=3'd2, BACK_DROP=3'd3,
            ADVANCE=3'd4, WAIT_DROP=3'd5;
 reg [2:0] state;
 reg [15:0] shadow0,shadow1;
 reg [22:0] current;
 reg [2:0] size;
 reg [1:0] lane;
 reg saved_write,split;
 
 
 wire size_ok=(words==1||words==2||words==4);
 // Top physical word is a shadow; legal burst may include it but must not
 // run past physical capacity. Crossing either die terminal needs splitting.
 wire bank_overrun=((words==2)&&(&addr[22:0]))||
                   ((words==4)&&(&addr[22:2])&&(|addr[1:0]));
 wire valid_request=size_ok&&(addr[24:23]==0)&&!bank_overrun;
 wire special_burst=(&addr[21:0])||((words==2)&&(&addr[21:1]))||
                    ((words==4)&&(&addr[21:2]));
 wire special_word=&current[21:0];
 wire [15:0] lane_wdata=wdata[lane*16 +: 16];
 wire [1:0] lane_mask=mask[lane*2 +: 2];
 assign ready=(state==IDLE)&&!cold_reset;
 assign native_req=(state==BACK)&&!cold_reset;
 assign native_write=saved_write;
 assign native_addr=current;
 assign native_words=split?3'd1:size;
 assign native_wdata=split?{48'b0,lane_wdata}:wdata;
 assign native_mask=split?{6'b0,lane_mask}:mask;
 always @(posedge clk) begin
  if(cold_reset) begin
   state<=IDLE; shadow0<=0; shadow1<=0; current<=0; size<=0; lane<=0;
   saved_write<=0; split<=0;
   done<=0; fault<=0; rdata<=0;
  end else begin
   done<=0; fault<=0;
   case(state)
    IDLE: if(req) begin
     if(!valid_request) begin
      done<=1; fault<=1; rdata<=0; state<=WAIT_DROP;
     end else begin
      current<=addr[22:0]; size<=words; lane<=0; saved_write<=write;
      split<=special_burst;
      // Nonterminal requests have no local work in ISSUE; preserve generic default.
      rdata<=0; state<=(FAST_ORDINARY&&!special_burst&&!native_done)?BACK:ISSUE;
     end
    end
    ISSUE: begin
     if(split&&special_word) begin
      if(saved_write) begin
       if(current[22]) begin
        if(lane_mask[0]) shadow1[7:0]<=lane_wdata[7:0];
        if(lane_mask[1]) shadow1[15:8]<=lane_wdata[15:8];
       end else begin
        if(lane_mask[0]) shadow0[7:0]<=lane_wdata[7:0];
        if(lane_mask[1]) shadow0[15:8]<=lane_wdata[15:8];
       end
      end else rdata[lane*16 +: 16]<=current[22]?shadow1:shadow0;
      state<=ADVANCE;
     end else state<=BACK;
    end
    BACK: if(native_done) begin
     if(native_fault) begin
      done<=1; fault<=1; rdata<=0; state<=WAIT_DROP;
     end else if(!split) begin
      done<=1;
      if(saved_write) rdata<=0;
      else case(size)
       1:rdata<={48'b0,native_rdata[15:0]};
       2:rdata<={32'b0,native_rdata[31:0]};
       default:rdata<=native_rdata;
      endcase
      state<=WAIT_DROP;
     end else begin
      if(!saved_write) rdata[lane*16 +: 16]<=native_rdata[15:0];
      state<=BACK_DROP;
     end
    end
    BACK_DROP: if(!native_done) state<=ADVANCE;
    ADVANCE: begin
     if(({1'b0,lane}+3'd1)==size) begin
      done<=1; state<=WAIT_DROP;
     end else begin lane<=lane+1'b1; current<=current+1'b1; state<=ISSUE; end
    end
    WAIT_DROP: if(!req&&!native_done) state<=IDLE;
    default: state<=IDLE;
   endcase
  end
 end
endmodule
