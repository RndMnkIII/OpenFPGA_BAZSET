`timescale 1ns/1ps
// Independent AS1C8M16PL async-mode candidate, one 16MiB package.
module p031_async_array_split #(
 parameter integer INIT_CYCLES=12000, ACCESS_CYCLES=6, RECOVERY_CYCLES=2
)(
 input logic clk,rst,req,wr,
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
 typedef enum logic[3:0] {POWER, IDLE, START, ADDR0, ADDR1, HOLD_A, TURN, ACCESS, W_END, RECOVERY, COMPLETE} state_t;
 state_t state;
 logic [31:0] timer;
 logic seen,wr_l;
 logic [22:0] word_l;
 logic [3:0] words_l,beat;
 logic [127:0] din_l;
 logic [15:0] dsn_l;
 logic [15:0] topword[0:1];
 wire [22:0] word_now=word_l+23'(beat);
 wire die=word_now[22];
 wire special_word=&word_now[21:0];
 wire [27:0] endbyte={1'b0,byte_addr}+28'(nbytes);
 wire legal= !byte_addr[0] && (nbytes==2||nbytes==4||nbytes==8||nbytes==16) && endbyte<=28'h1000000;
 assign cram_clk=1'b0; assign cram_cre=1'b0;
 // WAIT is intentionally unused: datasheet states not valid for async transfer.
 wire [15:0] beat_data=din_l[16*beat+:16];
 wire [1:0] beat_mask=dsn_l[2*beat+:2];
 always_comb begin
   cram_a=word_now[21:16];
   cram_adv_n=1;cram_ce0_n=1;cram_ce1_n=1;cram_oe_n=1;cram_we_n=1;
   cram_ub_n=1;cram_lb_n=1;dq_oe=0;dq_out=0;
   if(state==ADDR0||state==ADDR1||state==HOLD_A||state==TURN||state==ACCESS||state==W_END) begin
      cram_ce0_n=die;cram_ce1_n=!die;
      {cram_ub_n,cram_lb_n}=wr_l?beat_mask:2'b00;
      if(state==ADDR0||state==ADDR1||state==HOLD_A) begin
         dq_oe=1;dq_out=word_now[15:0];
         cram_adv_n=(state==HOLD_A);
      end
      if(wr_l&&(state==ADDR1||state==HOLD_A||state==TURN||state==ACCESS)) cram_we_n=0;
      if(wr_l&&(state==TURN||state==ACCESS||state==W_END)) begin dq_oe=1;dq_out=beat_data;end
      if(!wr_l&&state==ACCESS) cram_oe_n=0;
   end
 end
 always_ff @(posedge clk) begin
    if(rst)begin
      state<=POWER;timer<=32'(INIT_CYCLES);ready<=0;done<=0;error<=0;seen<=0;
      wr_l<=0;word_l<=0;words_l<=0;beat<=0;din_l<=0;dsn_l<='1;dout<=0;
      topword[0]<=0;topword[1]<=0;
    end else begin
      done<=0;error<=0;
      if(!req)seen<=0;
      case(state)
       POWER: if(timer==0)begin state<=IDLE;ready<=1;end else timer<=timer-1;
       IDLE: if(req&&!seen)begin
          seen<=1;
          if(!legal)begin done<=1;error<=1;end
          else begin wr_l<=wr;word_l<=byte_addr[23:1];words_l<=nbytes[4:1];
              din_l<=din;dsn_l<=dsn;beat<=0;dout<=0;ready<=0;state<=START;end
       end
       START: begin
          if(special_word)begin
             // Avoid all accesses to per-die highest word (configuration software-access sequence).
             if(wr_l)begin
                if(!beat_mask[0])topword[die][7:0]<=beat_data[7:0];
                if(!beat_mask[1])topword[die][15:8]<=beat_data[15:8];
             end else dout[16*beat+:16]<=topword[die];
             timer<=32'(RECOVERY_CYCLES-1);state<=RECOVERY;
          end else begin state<=ADDR0;end
       end
       ADDR0: state<=ADDR1;
       ADDR1: state<=HOLD_A;
       HOLD_A: state<=TURN;
       TURN: begin timer<=32'(ACCESS_CYCLES-1);state<=ACCESS;end
       ACCESS: if(timer==0)begin
          if(wr_l)state<=W_END;
          else begin dout[16*beat+:16]<=dq_in;timer<=32'(RECOVERY_CYCLES-1);state<=RECOVERY;end
       end else timer<=timer-1;
       W_END: begin timer<=32'(RECOVERY_CYCLES-1);state<=RECOVERY;end
       RECOVERY: if(timer==0)begin
          if(beat+4'd1==words_l)state<=COMPLETE;
          else begin beat<=beat+1;state<=START;end
       end else timer<=timer-1;
       COMPLETE: begin done<=1;ready<=1;state<=IDLE;end
       default: state<=POWER;
      endcase
    end
 end
endmodule
