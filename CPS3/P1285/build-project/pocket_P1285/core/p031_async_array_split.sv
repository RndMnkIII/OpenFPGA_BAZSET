`timescale 1ns/1ps
// Independent AS1C8M16PL async-mode candidate, one 16MiB package.
module p031_async_array_split #(
 parameter integer INIT_CYCLES=12000, ACCESS_CYCLES=6, RECOVERY_CYCLES=2
)(
 input logic clk,rst,req,wr,
 input logic fast_rd, // P1244 RE-only fast read timing (P1243 SI-proven)
 input wire package_select,
 input logic [26:0] byte_addr,
 input logic [4:0] nbytes,
 input logic [127:0] din,
 input logic [15:0] dsn,
 output logic ready,done,error,
 output logic [127:0] dout,
 output logic [21:16] cram_a,
 input wire [15:0] dq_in, output logic dq_oe, output logic [15:0] dq_out,
 input logic cram_wait,
 output wire cram_clk,cram_cre,
 output logic cram_adv_n,cram_ce0_n,cram_ce1_n,cram_oe_n,cram_we_n,cram_ub_n,cram_lb_n
);
 typedef enum logic[3:0] {POWER, IDLE, START, ADDR0, ADDR1, HOLD_A, TURN, TURN_EXTRA, ACCESS, W_END, RECOVERY, COMPLETE} state_t;
 state_t state;
 // Counter width follows configured maximum; all countdowns guard zero.
 localparam integer MAX_WAIT=(INIT_CYCLES>ACCESS_CYCLES)?((INIT_CYCLES>RECOVERY_CYCLES)?INIT_CYCLES:RECOVERY_CYCLES):((ACCESS_CYCLES>RECOVERY_CYCLES)?ACCESS_CYCLES:RECOVERY_CYCLES);
 localparam integer TIMER_W=(MAX_WAIT<2)?1:$clog2(MAX_WAIT+1);
 logic [TIMER_W-1:0] timer;
 logic seen,wr_l;
 logic [22:0] word_l;
 logic [3:0] words_l,beat;
 logic [127:0] din_l;
 logic [15:0] dsn_l;
 logic [15:0] topword[0:3];
 logic package_l;
 wire [22:0] word_now=word_l+23'(beat);
 wire die=word_now[22];
 wire special_word=&word_now[21:0];
 // A valid 2/4/8/16-byte transfer can cross the package limit only
 // within its final 16-byte line. Decode the legal offsets directly,
 // instead of a package-wide variable addition and limit comparator.
 wire last16=&byte_addr[23:4];
 wire legal= !byte_addr[0] && !(|byte_addr[26:24]) &&
   ((nbytes==5'd2) ||
    (nbytes==5'd4 && !(last16 && (&byte_addr[3:1]))) ||
    (nbytes==5'd8 && !(last16 && byte_addr[3] && (|byte_addr[2:1]))) ||
    (nbytes==5'd16 && !(last16 && (|byte_addr[3:1]))));
 assign cram_clk=1'b0; assign cram_cre=1'b0;
 // WAIT is intentionally unused: datasheet states not valid for async transfer.
 wire [15:0] beat_data=din_l[16*beat+:16];
 wire [1:0] beat_mask=dsn_l[2*beat+:2];
 always_comb begin
   cram_a=word_now[21:16];
   cram_adv_n=1;cram_ce0_n=1;cram_ce1_n=1;cram_oe_n=1;cram_we_n=1;
   cram_ub_n=1;cram_lb_n=1;dq_oe=0;dq_out=0;
   if(state==ADDR0||state==ADDR1||state==HOLD_A||state==TURN||state==TURN_EXTRA||state==ACCESS||state==W_END) begin
      cram_ce0_n=die;cram_ce1_n=!die;
      {cram_ub_n,cram_lb_n}=wr_l?beat_mask:2'b00;
      if(state==ADDR0||state==ADDR1||state==HOLD_A) begin
         dq_oe=1;dq_out=word_now[15:0];
         cram_adv_n=(state==HOLD_A);
      end
      if(wr_l&&(state==ADDR1||state==HOLD_A||state==TURN||state==TURN_EXTRA||state==ACCESS)) cram_we_n=0;
      if(wr_l&&(state==TURN||state==TURN_EXTRA||state==ACCESS||state==W_END)) begin dq_oe=1;dq_out=beat_data;end
      if(!wr_l&&state==ACCESS) cram_oe_n=0;
   end
 end
 always_ff @(posedge clk) begin
    if(rst)begin
      state<=POWER;timer<=TIMER_W'(INIT_CYCLES);ready<=0;done<=0;error<=0;seen<=0;
      wr_l<=0;word_l<=0;words_l<=0;beat<=0;din_l<=0;dsn_l<='1;dout<=0;
      topword[0]<=0;topword[1]<=0;topword[2]<=0;topword[3]<=0;package_l<=0;
    end else begin
      done<=0;error<=0;
      if(!req)seen<=0;
      case(state)
       POWER: if(timer==0)begin state<=IDLE;ready<=1;end else timer<=timer-1'b1;
       IDLE: if(req&&!seen)begin
          seen<=1;
          if(!legal)begin done<=1;error<=1;end
          else begin package_l<=package_select;wr_l<=wr;word_l<=byte_addr[23:1];words_l<=nbytes[4:1];
              din_l<=din;dsn_l<=dsn;beat<=0;dout<=0;ready<=0;state<=START;end
       end
       START: begin
          if(special_word)begin
             // Avoid all accesses to per-die highest word (configuration software-access sequence).
             if(wr_l)begin
                if(!beat_mask[0])topword[{package_l,die}][7:0]<=beat_data[7:0];
                if(!beat_mask[1])topword[{package_l,die}][15:8]<=beat_data[15:8];
             end else dout[16*beat+:16]<=topword[{package_l,die}];
             timer<=TIMER_W'(RECOVERY_CYCLES-1);state<=RECOVERY;
          end else begin state<=ADDR0;end
       end
       ADDR0: state<=ADDR1;
       ADDR1: state<=HOLD_A;
       HOLD_A: state<=TURN;
       TURN: state<=TURN_EXTRA;
       TURN_EXTRA: begin timer<=(fast_rd&&!wr_l)?TIMER_W'(3):TIMER_W'(ACCESS_CYCLES-1);state<=ACCESS;end
       ACCESS: if(timer==0)begin
          if(wr_l)state<=W_END;
          else begin dout[16*beat+:16]<=dq_in;timer<=fast_rd?TIMER_W'(1):TIMER_W'(RECOVERY_CYCLES-1);state<=RECOVERY;end
       end else timer<=timer-1'b1;
       W_END: begin timer<=TIMER_W'(RECOVERY_CYCLES-1);state<=RECOVERY;end
       RECOVERY: if(timer==0)begin
          if(beat+4'd1==words_l)state<=COMPLETE;
          else begin beat<=beat+1;state<=START;end
       end else timer<=timer-1'b1;
       COMPLETE: begin done<=1;ready<=1;state<=IDLE;end
       default: state<=POWER;
      endcase
    end
 end
endmodule

