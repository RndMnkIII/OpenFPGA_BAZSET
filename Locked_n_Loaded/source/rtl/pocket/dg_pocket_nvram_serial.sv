// Pocket narrow save-data bridge, derived from the project's tested B02 word-stream bridge.
// External host protocol and 128-byte legacy/448-byte full payload remain identical.
// New native Pocket transport may translate to this word-stream interface.
// No HPS-specific physical I/O, wide EEPROM snapshot or parallel restore storage.
// CPU raw reset is checked for admission; CPU game logic must OR cpu_restore_hold
// into its effective reset while leaving this module connected to raw reset.
//
// The existing dg_b02_upload_m10k helper is shared unchanged and must be compiled.
module dg_pocket_nvram_serial #(
 parameter [15:0] INDEX=16'd2, parameter integer APF_ON_DEMAND=0
)(
 input wire clk,cold_reset,cpu_clk,cpu_cold_reset,cpu_game_reset,
 input wire ioctl_download,ioctl_upload,ioctl_wr,ioctl_rd,
 input wire [15:0] ioctl_index,ioctl_dout,input wire [26:0] ioctl_addr,
 input wire manual_save,
 output wire [15:0] ioctl_din,output reg ioctl_upload_req,
 output wire [7:0] ioctl_upload_index,output wire restore_busy,
 output reg load_ok,save_ok,protocol_fault,
 output wire [5:0] ee_snapshot_addr,input wire [15:0] ee_snapshot_word,input wire [31:0] ee_revision,input wire ee_dirty,ee_snapshot_busy,
 output wire [6:0] score_read_addr,input wire [31:0] score_read_word,
 input wire [6:0] score_restore_addr,output wire [31:0] score_restore_word,
 output wire score_restore_image_valid,
 output wire ee_restore_commit,output wire ee_restore_has_scores,output wire ee_stage_begin,ee_stage_we,output wire [5:0] ee_stage_addr,output wire [15:0] ee_stage_word,input wire ee_restore_ready,output wire cpu_restore_hold,
 output wire ee_save_commit,output wire [31:0] ee_saved_revision
);
 localparam IDLE=0,CAPTURE=1,CLEAR=4,RESTORE=5;
 localparam OP_CAPTURE=0,OP_RESTORE=1,OP_CLEAR=2;
 reg [2:0] state;
 reg [1:0] op;
 reg request,ack;
 (* ASYNC_REG="TRUE" *) reg [1:0] request_sync,ack_sync,dirty_sync,reset_sync;
 // Upload is serialized into a dual-clock 224x16 block RAM. No wide
 // CPU capture or HPS save-image register banks. Restore remains atomic
 // and immediate at the original CPU handshake.
 reg stage_legacy;
 assign ee_restore_has_scores=!stage_legacy;
 wire [15:0] upload_q;
 reg [7:0] cpu_word;
 reg cpu_busy;
 localparam RP_IDLE=0,RP_BEGIN=1,RP_COPY=2,RP_COMMIT=3,RP_SCORE_WAIT=4;
 reg [2:0] restore_phase;
 reg [5:0] restore_ix;
 reg [31:0] capture_revision;
 (* ASYNC_REG="TRUE" *) reg [1:0] abort_sync;
 wire abort_capture;
 // Both EEPROM and retained score ports are synchronous. Prefetch word
 // zero before admitting capture, then one word ahead while capturing.
 assign ee_snapshot_addr=cpu_busy&&cpu_word<63 ? cpu_word[5:0]+6'd1 : 6'd0;
 assign score_read_addr=cpu_word>=64?7'((cpu_word-8'd63)>>1):7'd0;
 wire [15:0] capture_word = cpu_word>=64 ?
    (cpu_word[0]?score_read_word[31:16]:score_read_word[15:0]) :
    ee_snapshot_word;
 // A restored file can supersede an outstanding offer. Mirror downloads
 // into alternating small RAM banks so partial later downloads never
 // overwrite an offered image. This avoids two 224-way read muxes.
 (* ramstyle = "M10K" *) reg [15:0] restore_bank0[0:223],restore_bank1[0:223];
 reg [15:0] stage_q0,stage_q1;
 reg download_bank,offer_stage_bank,offer_is_staged,offer_legacy;
 wire stage_write,stage_bank_sel;
 always @(posedge clk) begin
  if(stage_write&&!stage_bank_sel)restore_bank0[ioctl_addr[8:1]]<=ioctl_dout;
  if(stage_write&&stage_bank_sel)restore_bank1[ioctl_addr[8:1]]<=ioctl_dout;
  if(ioctl_addr[8:1]<224)begin
   stage_q0<=restore_bank0[ioctl_addr[8:1]];
   stage_q1<=restore_bank1[ioctl_addr[8:1]];
  end
 end
 wire [15:0] offered_stage_word=offer_legacy&&ioctl_addr[8:1]>=64 ? 16'b0 : offer_stage_bank?stage_q1:stage_q0;
 // Explicit vendor RAM prevents Quartus 17 from lowering this
 // dual-clock buffer into registers (observed 276007 in parent map).
 // The read address is registered at the HPS edge; output is immediately
 // available after that edge. Out-of-range words are already blocked by
 // the ioctl_din address gate. Mixed-clock collisions are irrelevant:
 // the HPS publishes/reads a completed, acknowledged capture only.
 wire upload_we=cpu_busy&&op==OP_CAPTURE&&!abort_sync[1]&&!ee_snapshot_busy;
 dg_b02_upload_m10k upload_buffer(.wr_clk(cpu_clk),.rd_clk(clk),
   .we(upload_we),.wa(cpu_word),.wd(capture_word),
   .ra(ioctl_addr[8:1]),.q(upload_q));
 reg [31:0] cpu_revision,save_revision;
 reg cpu_success;
 reg dprev,uprev,loading,load_bad,manual_pending;
 reg offered,sending,clear_eligible;
 reg [7:0] load_words,read_words;
 wire dsel=ioctl_download&&ioctl_index==INDEX;
 wire usel=ioctl_upload&&ioctl_index==INDEX;
 wire new_request=request_sync[1]!=ack; assign abort_capture=dsel||dprev||loading;
 // A sticky HPS upload offer is not a CDC transaction. Keep it independent
 // so an unpolled save cannot obstruct a subsequent reset-time restore.
 wire load_admit=(state==IDLE||state==CAPTURE)&&!sending&&!usel;
 assign stage_bank_sel=dprev?download_bank:!offer_stage_bank;
 assign stage_write=dsel&&ioctl_wr&&(!dprev?load_admit:loading&&!load_bad&&!usel)&&ioctl_addr==(!dprev?27'd0:{18'b0,load_words,1'b0})&&(!dprev||load_words<224);
 // Accepted EEPROM bytes cross in immutable staging RAM. CPU reads
 // this image only during admitted restore and owns it until ACK.
 wire [5:0] ee_stage_rd_addr=restore_phase==RP_COPY?restore_ix+6'd1:6'd0;
 dg_b02_upload_m10k #(.AW(6),.DW(16)) ee_stage_ram(
   .wr_clk(clk),.rd_clk(cpu_clk),.we(stage_write&&ioctl_addr[8:1]<64),
   .wa(ioctl_addr[6:1]),.wd(ioctl_dout),.ra(ee_stage_rd_addr),.q(ee_stage_word));
 assign ee_stage_begin=restore_phase==RP_BEGIN&&!cpu_cold_reset;
 assign ee_stage_we=restore_phase==RP_COPY&&!cpu_cold_reset;
 assign ee_stage_addr=restore_ix;
 assign cpu_restore_hold=restore_phase!=RP_IDLE&&!cpu_cold_reset;
 // Full downloads always overwrite all 160 score halfwords. Assemble
 // each pair into a 32-bit word in HPS clock and read it in CPU clock.
 // The pending restore handshake holds the staging RAM immutable.
 generate if(1)begin:score_stage
  reg [15:0] low_half;
  reg first_valid,last_low_valid,last_high_valid;
  always @(posedge clk)begin
   if(cold_reset)begin first_valid<=0;last_low_valid<=0;last_high_valid<=0;end
   else if(stage_write)begin
    if(ioctl_addr[8:1]>=64&&!ioctl_addr[1])low_half<=ioctl_dout;
    case(ioctl_addr[8:1])
     8'd64:first_valid<=ioctl_dout[7:0]==8'h20;
     8'd222:last_low_valid<=ioctl_dout==16'h531b;
     8'd223:last_high_valid<=ioctl_dout==16'h4447;
     default:;
    endcase
   end
  end
  wire write_word=stage_write&&ioctl_addr[8:1]>=65&&ioctl_addr[1];
  wire [6:0] write_addr=ioctl_addr[8:2]-7'd32;
  dg_b02_upload_m10k #(.AW(7),.DW(32)) ram(
   .wr_clk(clk),.rd_clk(cpu_clk),.we(write_word),.wa(write_addr),
   .wd({ioctl_dout,low_half}),.ra(score_restore_addr),.q(score_restore_word));
  assign score_restore_image_valid=!stage_legacy&&first_valid&&last_low_valid&&last_high_valid;
 end endgenerate
 wire load_complete=!dsel&&dprev&&!load_bad&&(load_words==64||load_words==224)&&state==IDLE&&reset_sync[1]&&!sending&&!usel;

 assign ee_restore_commit=restore_phase==RP_COMMIT&&ee_restore_ready&&!cpu_cold_reset;
 assign ee_save_commit=new_request&&!cpu_busy&&restore_phase==RP_IDLE&&op==OP_CLEAR&&!cpu_cold_reset;
 assign ee_saved_revision=save_revision;
 assign ioctl_upload_index=INDEX[7:0];
 assign restore_busy=loading||dsel||state==RESTORE;
 assign ioctl_din=(offered||sending)&&ioctl_addr<448&&!ioctl_addr[0]?(offer_is_staged?offered_stage_word:upload_q):16'hffff;
 always @(posedge cpu_clk)begin
 if(cpu_cold_reset)begin request_sync<=0;ack<=0;cpu_revision<=0;cpu_success<=0;cpu_busy<=0;restore_phase<=RP_IDLE;restore_ix<=0;cpu_word<=0;capture_revision<=0;abort_sync<=0;end
 else begin
 request_sync<={request_sync[0],request};
 abort_sync<={abort_sync[0],abort_capture};
 if(restore_phase!=RP_IDLE)begin
  case(restore_phase)
   RP_BEGIN:begin restore_phase<=RP_COPY;restore_ix<=0;end
   RP_COPY:begin
     if(restore_ix==63)restore_phase<=RP_COMMIT;
     else restore_ix<=restore_ix+1'b1;
   end
   RP_COMMIT:begin
     cpu_success<=ee_restore_ready;
     if(ee_restore_ready&&!stage_legacy)restore_phase<=RP_SCORE_WAIT;
     else begin restore_phase<=RP_IDLE;ack<=request_sync[1];end
   end
   RP_SCORE_WAIT:if(!ee_snapshot_busy)begin restore_phase<=RP_IDLE;ack<=request_sync[1];end
   default:begin restore_phase<=RP_IDLE;cpu_success<=0;ack<=request_sync[1];end
  endcase
 end else if(!cpu_busy&&new_request)begin
  if(op==OP_CAPTURE)begin
   cpu_busy<=1;cpu_word<=0;capture_revision<=ee_revision;
  end else if(op==OP_RESTORE)begin
   // Admit only during raw CPU reset, then hold reset through staged image
   // copy+atomic bank swap and score restore. No host overwrite before ACK.
   cpu_success<=0;
   if(cpu_game_reset)restore_phase<=RP_BEGIN;
   else ack<=request_sync[1];
  end else begin cpu_success<=ee_revision==save_revision;ack<=request_sync[1];end
 end else if(cpu_busy)begin
  if(op==OP_CAPTURE&&(abort_sync[1]||ee_snapshot_busy||ee_revision!=capture_revision))begin
   // An interrupted or changing snapshot must never be published.
   cpu_busy<=0;cpu_success<=0;ack<=request_sync[1];
  end else if(cpu_word==223)begin
   if(op==OP_CAPTURE)begin cpu_revision<=capture_revision;cpu_success<=1;end
   cpu_busy<=0;ack<=request_sync[1];
  end else cpu_word<=cpu_word+1'b1;
 end
 end end
 always @(posedge clk)begin
 ioctl_upload_req<=0;load_ok<=0;save_ok<=0;
 if(cold_reset)begin state<=IDLE;op<=0;request<=0;ack_sync<=0;dirty_sync<=0;reset_sync<=2'b11;offered<=0;sending<=0;clear_eligible<=0;stage_legacy<=0;download_bank<=0;offer_stage_bank<=0;offer_is_staged<=0;offer_legacy<=0;save_revision<=0;dprev<=0;uprev<=0;loading<=0;load_bad<=0;manual_pending<=0;load_words<=0;read_words<=0;protocol_fault<=0;end
 else begin
 ack_sync<={ack_sync[0],ack};dirty_sync<={dirty_sync[0],ee_dirty};reset_sync<={reset_sync[0],cpu_game_reset};
 dprev<=dsel;uprev<=usel;
 if(manual_save)manual_pending<=1;
 if(dsel&&!dprev)begin
 loading<=1;load_bad<=!load_admit;load_words<=0;if(load_admit)download_bank<=!offer_stage_bank;
 if(!load_admit)protocol_fault<=1;
 end
 if(dsel&&ioctl_wr)begin
 if(stage_write)begin
 load_words<=!dprev?8'd1:load_words+1'b1;
 end else begin load_bad<=1;protocol_fault<=1;end
 end
 if(!dsel&&dprev)begin
 loading<=0;
 if(load_complete)begin
  stage_legacy<=load_words==64;op<=OP_RESTORE;request<=~request;state<=RESTORE;
  // HPS may already have polled the old request. Supply the just-received
  // complete file on that response, not stale pre-restore EEPROM bytes.
  // Never clear a new revision using this superseded snapshot.
  if(offered)begin offer_is_staged<=1;offer_stage_bank<=download_bank;offer_legacy<=load_words==64;clear_eligible<=0;end
 end
 else protocol_fault<=1;
 end
 // Upload and CDC operation have separate ownership. The standard host
 // serializes upload/download. Reject overlaps; never clear on malformed IO.
 if(usel&&!uprev)begin
  if(offered&&!dsel&&!dprev&&!loading)begin
   offered<=0;sending<=1;read_words<=0;
   if(ioctl_rd)begin if(ioctl_addr==0)read_words<=1;else begin protocol_fault<=1;read_words<=255;end end
  end else begin protocol_fault<=1;read_words<=255;end
 end else if(sending&&usel&&ioctl_rd)begin
  if(!dsel&&read_words<225&&ioctl_addr=={18'b0,read_words,1'b0})read_words<=read_words+1'b1;
  else begin protocol_fault<=1;read_words<=255;end
 end
 if(sending&&dsel)begin protocol_fault<=1;read_words<=255;end
 if(sending&&!usel)begin
  sending<=0;
  if(read_words==225&&!dsel)begin
   if(clear_eligible&&state==IDLE)begin op<=OP_CLEAR;request<=~request;state<=CLEAR;end
   else if(!clear_eligible)save_ok<=1;
   else begin protocol_fault<=1;manual_pending<=1;end
  end else begin protocol_fault<=1;manual_pending<=1;end
  clear_eligible<=0;
 end
 case(state)
 IDLE:if(!offered&&!sending&&(!reset_sync[1]||APF_ON_DEMAND)&&!dsel&&!dprev&&!loading&&!ioctl_download&&!ioctl_upload&&(manual_pending||manual_save||(!APF_ON_DEMAND&&dirty_sync[1])))begin
  op<=OP_CAPTURE;request<=~request;state<=CAPTURE;manual_pending<=0;
 end
 CAPTURE:if(ack_sync[1]==request)begin
  state<=IDLE;
  if(cpu_success)begin offer_is_staged<=0;save_revision<=cpu_revision;offered<=1;clear_eligible<=1;ioctl_upload_req<=1;read_words<=0;end
  else manual_pending<=1;
 end
 CLEAR:if(ack_sync[1]==request)begin save_ok<=1;state<=IDLE;end
 RESTORE:if(ack_sync[1]==request)begin if(cpu_success)load_ok<=1;else protocol_fault<=1;state<=IDLE;end
 default:state<=IDLE;
 endcase
 end end
endmodule
