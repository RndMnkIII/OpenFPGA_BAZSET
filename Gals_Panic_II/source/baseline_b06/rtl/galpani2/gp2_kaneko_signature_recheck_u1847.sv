// U1847 M248: opt-in, read-only CPU1 observed KANEKO signature retry.
// MAME 0.289 PISCES process_sub_queue() calls write_kaneko() repeatedly.
// MAIN ROM PC0x8188 CMP.L #"KANE", RAM0x100000 and 0x8194
// CMP.W #"KO",RAM0x100004; do not spoof comparison/read/DTACK.
// Trigger the existing RAM-pattern-guarded physical P0 KANEKO writer
// only on an ACKNOWLEDGED mismatch, after original CPU code fetches poll.
// Default OFF; resets on other game/reset/download. Bounded + cooldown.
module gp2_kaneko_signature_recheck_u1847 #(
 parameter integer COOLDOWN_BITS=18,
 parameter integer MAX_TRIES=32
)(
 input wire clk,reset,active,enable,
 input wire main_as_n,main_dtack_n,main_rw_n,
 input wire [2:0] main_fc,
 input wire [23:1] main_word_addr,
 input wire [15:0] main_rdata,
 input wire can_launch,
 output reg retry_launch,
 output reg [7:0] retry_count,
 output reg [7:0] mismatch_count,
 output reg pending
);
 reg accepted;
 reg polling;
 reg [COOLDOWN_BITS-1:0] cooldown;
 wire accepted_cycle=active&&enable&&!main_as_n&&!main_dtack_n&&!accepted;
 wire program_fetch=main_rw_n&&(main_fc==3'b110||main_fc==3'b010);
 wire data_read=main_rw_n&&(main_fc==3'b101||main_fc==3'b001);
 wire [23:0] byte_addr={main_word_addr,1'b0};
 wire start_poll=(byte_addr==24'h008188||byte_addr==24'h008192||
                  byte_addr==24'h008194||byte_addr==24'h00819e);
 wire end_poll=(byte_addr==24'h0081b6||byte_addr==24'h0081a6);
 wire signature_word=(byte_addr==24'h100000||byte_addr==24'h100002||
                      byte_addr==24'h100004);
 wire mismatch=(byte_addr==24'h100000&&main_rdata!=16'h4b41)||
               (byte_addr==24'h100002&&main_rdata!=16'h4e45)||
               (byte_addr==24'h100004&&main_rdata!=16'h4b4f);
 always @(posedge clk) begin
  if(reset||!active||!enable)begin
   accepted<=0;polling<=0;cooldown<=0;
   retry_launch<=0;retry_count<=0;mismatch_count<=0;pending<=0;
  end else begin
   retry_launch<=0;
   if(main_as_n)accepted<=0;
   else if(accepted_cycle)begin
    accepted<=1;
    if(program_fetch&&start_poll)polling<=1;
    if(program_fetch&&end_poll)begin polling<=0;pending<=0;end
    if(polling&&data_read&&signature_word&&mismatch)begin
     pending<=1;
     if(mismatch_count!=8'hff)mismatch_count<=mismatch_count+1'b1;
    end
   end
   if(cooldown!=0)cooldown<=cooldown-1'b1;
   if(pending&&polling&&can_launch&&cooldown==0&&retry_count<MAX_TRIES)begin
    retry_launch<=1;
    pending<=0;
    retry_count<=retry_count+1'b1;
    cooldown<={COOLDOWN_BITS{1'b1}};
   end
  end
 end
endmodule
