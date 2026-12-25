// MiSTer WIDE=1 NVRAM index 2, 448 bytes (128-byte legacy restore accepted). CPU-side EEPROM
// snapshot and restore are atomic; all bundled CDC payloads held until ACK.
// Coordinated cold resets required. Restore allowed ONLY during game reset.
// HPS upload rd is prefetch at address 0, then 2..448 after each host word.
module dg_b02_nvram_hps #(
 parameter [15:0] INDEX=16'd2, parameter ZERO_FILL_LEGACY=1, parameter SERIAL_SCORE=0
)(
 input wire clk,cold_reset,cpu_clk,cpu_cold_reset,cpu_game_reset,
 input wire ioctl_download,ioctl_upload,ioctl_wr,ioctl_rd,
 input wire [15:0] ioctl_index,ioctl_dout,input wire [26:0] ioctl_addr,
 input wire manual_save,
 output wire [15:0] ioctl_din,output reg ioctl_upload_req,
 output wire [7:0] ioctl_upload_index,output wire restore_busy,
 output reg load_ok,save_ok,protocol_fault,
 input wire [3583:0] ee_snapshot,input wire [31:0] ee_revision,input wire ee_dirty,ee_snapshot_busy,
 output wire [6:0] score_read_addr,input wire [31:0] score_read_word,
 input wire [6:0] score_restore_addr,output wire [31:0] score_restore_word,
 output wire score_restore_image_valid,
 output wire ee_restore_commit,output wire [3583:0] ee_restore_data,output wire ee_restore_has_scores,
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
 wire [3583:0] stage;
 reg stage_legacy;
 // All valid files overwrite every admitted word. Legacy files overwrite
 // the first 64 words; the immutable commit format masks the old tail.
 // No reset/clear mux is needed on the 3584-bit staging register bank.
 wire [3583:0] stage_payload={(ZERO_FILL_LEGACY&&stage_legacy)?2560'b0:stage[3583:1024],stage[1023:0]};
 assign ee_restore_has_scores=!stage_legacy;
 wire [15:0] upload_q;
 reg [7:0] cpu_word;
 reg cpu_busy,cpu_restore_wait;
 reg [31:0] capture_revision;
 (* ASYNC_REG="TRUE" *) reg [1:0] abort_sync;
 wire abort_capture;
  // Read the retained score RAM one halfword pair ahead. EEPROM words
  // 0..63 are unchanged; score RAM address is already 0 on cycle 63.
  assign score_read_addr=cpu_word>=64?7'((cpu_word-8'd63)>>1):7'd0;
  wire [15:0] capture_word = SERIAL_SCORE && cpu_word>=64 ?
   (cpu_word[0]?score_read_word[31:16]:score_read_word[15:0]) :
   ee_snapshot[cpu_word*16+:16];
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
 genvar word_index; generate for(word_index=0;word_index<224;word_index=word_index+1)begin:stage_words
  if(!SERIAL_SCORE||word_index<64)begin:parallel_stage
   reg [15:0] stage_word;
   always @(posedge clk) if(stage_write&&ioctl_addr[8:1]==word_index)stage_word<=ioctl_dout;
   assign stage[word_index*16+:16]=stage_word;
  end else begin:serial_stage
   assign stage[word_index*16+:16]=16'b0;
  end
 end endgenerate
 // Full downloads always overwrite all 160 score halfwords. Assemble
 // each pair into a 32-bit word in HPS clock and read it in CPU clock.
 // The pending restore handshake holds the staging RAM immutable.
 generate if(SERIAL_SCORE)begin:score_stage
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
 end else begin:parallel_score
  assign score_restore_word=32'b0;
  assign score_restore_image_valid=!stage_legacy;
 end endgenerate
 wire load_complete=!dsel&&dprev&&!load_bad&&(load_words==64||load_words==224)&&state==IDLE&&reset_sync[1]&&!sending&&!usel;

 assign ee_restore_commit=new_request&&!cpu_busy&&!cpu_restore_wait&&op==OP_RESTORE&&cpu_game_reset&&!cpu_cold_reset;
 assign ee_restore_data=stage_payload;
 assign ee_save_commit=new_request&&!cpu_busy&&op==OP_CLEAR&&!cpu_cold_reset;
 assign ee_saved_revision=save_revision;
 assign ioctl_upload_index=INDEX[7:0];
 assign restore_busy=loading||dsel||state==RESTORE;
 assign ioctl_din=(offered||sending)&&ioctl_addr<448&&!ioctl_addr[0]?(offer_is_staged?offered_stage_word:upload_q):16'hffff;
 always @(posedge cpu_clk)begin
 if(cpu_cold_reset)begin request_sync<=0;ack<=0;cpu_revision<=0;cpu_success<=0;cpu_busy<=0;cpu_restore_wait<=0;cpu_word<=0;capture_revision<=0;abort_sync<=0;end
 else begin
 request_sync<={request_sync[0],request};
 abort_sync<={abort_sync[0],abort_capture};
 if(cpu_restore_wait)begin
  // Preserve the HPS staging bank until the retained RAM is complete.
  // Invalid score signature does not assert busy: finish after one edge.
  if(!ee_snapshot_busy)begin cpu_restore_wait<=0;ack<=request_sync[1];end
 end else if(!cpu_busy&&new_request)begin
  if(op==OP_CAPTURE)begin
   cpu_busy<=1;cpu_word<=0;capture_revision<=ee_revision;
  end else if(op==OP_RESTORE)begin
   // EEPROM restore still occurs at the original edge. For a full
   // score image, defer ACK (not commit) until its retained RAM is copied.
   cpu_success<=cpu_game_reset;
   if(SERIAL_SCORE&&!stage_legacy&&cpu_game_reset)cpu_restore_wait<=1;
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
 IDLE:if(!offered&&!sending&&!reset_sync[1]&&!dsel&&!dprev&&!loading&&!ioctl_download&&!ioctl_upload&&(dirty_sync[1]||manual_pending||manual_save))begin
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


// One 256x16 physical M10K; no asynchronous read or output override.
// The SIMULATION branch is the equivalent synchronous read contract.
module dg_b02_upload_m10k #(parameter AW=8,DW=16) (
 input wire wr_clk,rd_clk,we,input wire [AW-1:0] wa,ra,input wire [DW-1:0] wd,
 output wire [DW-1:0] q
);
 `ifdef SIMULATION
 reg [DW-1:0] mem[0:(1<<AW)-1];
 reg [DW-1:0] q_reg;
 always @(posedge wr_clk)if(we)mem[wa]<=wd;
 always @(posedge rd_clk)q_reg<=mem[ra];
 assign q=q_reg;
 `else
 altsyncram #(
  .operation_mode("BIDIR_DUAL_PORT"),.width_a(DW),.widthad_a(AW),.numwords_a(1<<AW),
  .width_b(DW),.widthad_b(AW),.numwords_b(1<<AW),
  .width_byteena_a(1),.width_byteena_b(1),
  .address_reg_b("CLOCK1"),.rdcontrol_reg_b("CLOCK1"),.indata_reg_b("CLOCK1"),.wrcontrol_wraddress_reg_b("CLOCK1"),
  .outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),
  .clock_enable_input_a("NORMAL"),.clock_enable_input_b("NORMAL"),
  .clock_enable_output_a("NORMAL"),.clock_enable_output_b("NORMAL"),
  .read_during_write_mode_port_a("DONT_CARE"),.read_during_write_mode_port_b("DONT_CARE"),
  .read_during_write_mode_mixed_ports("DONT_CARE"),
  .intended_device_family("Cyclone V"),.ram_block_type("M10K"),.power_up_uninitialized("FALSE")
 ) ram(.clock0(wr_clk),.clock1(rd_clk),.clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),
  .address_a(wa),.data_a(wd),.wren_a(we),.rden_a(1'b0),.q_a(),
  .address_b(ra),.data_b({DW{1'b0}}),.wren_b(1'b0),.rden_b(1'b1),.q_b(q),
  .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif
endmodule


