// BAZSET GP2 Pocket P012. APF write-only slot0 to board-neutral native stream.
// bridge_endian_little=0. On-disk first 8 bytes are descriptor BE; remaining
// MRA image is byte-exact and native ioctl_dout is LE. No APF write backpressure:
// overflow, discontinuity, unaligned/out-of-size write, or short completion
// latches failure until the physical loader epoch is reset.
// Only physical PLL/reset epoch controls reset, NOT APF Reset Enter/Exit.
module gp2_pocket_apf_loader #(
 parameter integer AW=10,
 parameter [31:0] BYTES0=32'h00e20000,
 parameter [31:0] BYTES1=32'h00e20000,
 parameter [31:0] BYTES2=32'h00e20000
)(
 input wire host_clk,sys_clk,reset,boot_ready,host_running,slot_request,
 input wire [15:0] slot_id,
 input wire [31:0] slot_size,bridge_addr,bridge_data,
 input wire bridge_wr,allcomplete,begin_ready,in_ready,transfer_complete,transfer_failed,
 output wire slot_ack,slot_ok,
 output reg admitted=0,
 output wire host_error,drained,begin_load,
 output wire [31:0] asset_bytes,
 output wire [25:0] accepted_bytes,
 output wire [31:0] admitted_bytes,
 output wire in_valid,in_last,abort_load,
 output wire [15:0] in_word
);
 // AW >= 2; default 4 KiB FIFO. Two independent clocks with Gray pointers.
 (* async_reg="true" *) reg [1:0] host_reset_pipe=2'b11,sys_reset_pipe=2'b11;
 always @(posedge host_clk or posedge reset)
  if(reset)host_reset_pipe<=2'b11;else host_reset_pipe<={host_reset_pipe[0],1'b0};
 always @(posedge sys_clk or posedge reset)
  if(reset)sys_reset_pipe<=2'b11;else sys_reset_pipe<={sys_reset_pipe[0],1'b0};
 wire hrst=host_reset_pipe[1], srst=sys_reset_pipe[1];
 localparam DEPTH=1<<AW;
 (* ramstyle="M10K, no_rw_check" *) reg [31:0] fifo[0:DEPTH-1];
 reg [AW:0] wp=0,rp=0,wg=0,rg=0;
 (* async_reg="true" *) reg [AW:0] r1=0,r2=0,w1=0,w2=0;
 wire [AW:0] wn=wp+1'b1,rn=rp+1'b1;
 wire [AW:0] wgn=(wn>>1)^wn,rgn=(rn>>1)^rn;
 // One free slot is deliberately retained; identical safe conservative
 // full detection to the Toki P024 APF bridge. No read/write same address.
 wire full=(wgn=={~r2[AW:AW-1],r2[AW-2:0]});
 wire empty=(rg==w2);
 reg [1:0] size_code=0;
 function automatic [31:0] bytes_of(input [1:0] code);
  case(code) 2'd0:bytes_of=BYTES0;2'd1:bytes_of=BYTES1;
   2'd2:bytes_of=BYTES2;default:bytes_of=0;endcase
 endfunction
 wire legal_size=slot_size==BYTES0;
 wire [31:0] host_size=bytes_of(size_code);
 reg protocol_error=0,finish=0;
 reg [25:0] next_addr=0;
 (* async_reg="true" *) reg [1:0] fail_h=0,drain_h=0;
 assign accepted_bytes=next_addr;
 assign admitted_bytes=admitted?host_size:32'd0;
 assign host_error=protocol_error||fail_h[1];
 assign drained=drain_h[1]&&!host_error&&!hrst;
 // APF publishes request/size and ID together; no premature ACK.
 assign slot_ack=slot_request&&!hrst;
 assign slot_ok=slot_ack&&boot_ready&&!host_running&&!host_error&&!finish
                         &&slot_id==16'd0&&legal_size
                         &&(!admitted||(next_addr==0&&slot_size==host_size));
 // APF low nibble address map reserved exclusively for ROM slot0.
 // Debug/options and F8 command registers are not interpreted as ROM writes.
 wire push=bridge_wr&&bridge_addr[31:28]==4'h0;
 wire good_push=push&&admitted&&!finish&&!host_error&&!full&&
             bridge_addr=={6'b0,next_addr}&&bridge_addr[1:0]==2'b0&&bridge_addr<host_size;
 wire full_length=(next_addr==host_size[25:0])||
                  (good_push&&(next_addr+26'd4==host_size[25:0]));
 wire sys_drained;
 always @(posedge host_clk) begin
  if(hrst)begin
   wp<=0;wg<=0;r1<=0;r2<=0;admitted<=0;size_code<=0;next_addr<=0;
   finish<=0;protocol_error<=0;fail_h<=0;drain_h<=0;
  end else begin
   r1<=rg;r2<=r1;fail_h<={fail_h[0],transfer_failed};drain_h<={drain_h[0],sys_drained};
   // Exact repeat before any payload is idempotent, never restarts an epoch.
   if(slot_ok&&!admitted)begin
    admitted<=1;size_code<=slot_size==BYTES0?2'd0:slot_size==BYTES1?2'd1:2'd2;
   end
   if(push)begin
    if(good_push)begin
     fifo[wp[AW-1:0]]<=bridge_data;wp<=wn;wg<=wgn;next_addr<=next_addr+26'd4;
    end else protocol_error<=1;
   end
   if(admitted&&allcomplete&&!finish)begin
    finish<=1;
    if(!full_length)protocol_error<=1;
   end
  end
 end
 // size_code held constant for the entire admission epoch. Synchronize code
 // then require a third stable admission stage before reading it/starting.
 (* async_reg="true" *) reg [1:0] size_s1=0,size_s2=0;
 (* async_reg="true" *) reg [2:0] admit_s=0;
 (* async_reg="true" *) reg [1:0] fin_s=0,err_s=0;
 reg started=0,have=0,lane=0,final_sent=0;
 reg [25:0] sent_bytes=0;
 reg [31:0] fifo_word;
 assign asset_bytes=bytes_of(size_s2);
 assign abort_load=!srst&&err_s[1];
 assign begin_load=!srst&&admit_s[2]&&!started&&!abort_load&&!transfer_failed&&begin_ready;
 wire pop=!srst&&started&&!have&&!empty&&!abort_load&&!transfer_failed&&!final_sent;
 wire last_beat=(sent_bytes+26'd2==asset_bytes[25:0]);
 wire header=1'b0; // Blood Warrior has no header; every word is little-endian
 wire [15:0] raw_half=lane?fifo_word[15:0]:fifo_word[31:16];
 assign in_word=header?raw_half:{raw_half[7:0],raw_half[15:8]};
 assign in_valid=!srst&&started&&have&&!abort_load&&!transfer_failed&&!final_sent&&
                 (!last_beat||fin_s[1]);
 assign in_last=in_valid&&last_beat;
 wire beat=in_valid&&in_ready;
 // Last beat cannot reach native until exact host transfer + command 008F.
 // Native complete is then observed after the stream closes, never guessed
 // merely from FIFO occupancy or the number of received host words.
 assign sys_drained=!srst&&fin_s[1]&&final_sent&&transfer_complete&&
                    !abort_load&&!transfer_failed;
 always @(posedge sys_clk)if(pop)fifo_word<=fifo[rp[AW-1:0]];
 always @(posedge sys_clk)begin
  if(srst)begin
   rp<=0;rg<=0;w1<=0;w2<=0;size_s1<=0;size_s2<=0;
   admit_s<=0;fin_s<=0;err_s<=0;started<=0;have<=0;lane<=0;
   final_sent<=0;sent_bytes<=0;
  end else begin
   w1<=wg;w2<=w1;size_s1<=size_code;size_s2<=size_s1;
   admit_s<={admit_s[1:0],admitted};
   fin_s<={fin_s[0],finish};err_s<={err_s[0],protocol_error};
   if(begin_load)started<=1;
   if(pop)begin rp<=rn;rg<=rgn;have<=1;lane<=0;end
   if(beat)begin
    sent_bytes<=sent_bytes+26'd2;
    if(lane)have<=0;else lane<=1;
    if(last_beat)final_sent<=1;
   end
   if(abort_load||transfer_failed)have<=0;
  end
 end
endmodule
