// T584 original 1989 TAD WORLD Toki MiSTer NVRAM file transport.
// Original MAME World hiscore.dat is 185 bytes in three disjoint ranges.
// HPS index2 is standard MiSTer MRA nvram; no file bytes embedded.
// This module does NOT implement CPU RAM bus grant, nor promise HPS
// file flush success; it only validates an exact complete 185-byte
// download, serves readback of bytes from T581 saved snapshot, and
// issues one request to HPS to upload that snapshot.
// A generated MRA must contain <nvram index="2" size="185" /> only
// AFTER actual core HPS/SDRAM CPU-stall handshake is integrated.
module toki_world_hiscore_hps_nvram_T920b #(parameter integer WAIT_CLOCKS=120000000, UNSENT_WAIT_CLOCKS=WAIT_CLOCKS*4) (
 input wire clk_sys,reset,japan,region_known,
 input wire ioctl_download,ioctl_wr,
 input wire [7:0] ioctl_index,
 input wire [24:0] ioctl_addr,
 input wire [7:0] ioctl_dout,
 input wire ioctl_upload,ioctl_rd,
 input wire [7:0] snapshot_byte,
 input wire snapshot_valid,
 input wire save_pulse,cheat_active,rom_ready,
 input wire [7:0] restore_read_index,
 output wire [7:0] restore_read_byte,
 output wire restore_file_valid,
 output wire [7:0] snapshot_read_index,
 output wire [7:0] ioctl_din,
 output reg ioctl_upload_req,
 output reg upload_requested,
 output reg upload_transport_completed,
 output reg malformed_file,
 output reg [7:0] accepted_file_bytes,
 output reg denied_save,
 output wire upload_pending,issued_waiting,
 output reg delayed_notice, failure_notice, bad_file_notice,
 output reg [15:0] invalid_file_events
);
 wire [7:0] nvram_read,staging_read,nvram_host_read,staging_host_read;
 reg [7:0] guard182,guard184;
 reg active_bank=0;
 reg old_selected=0,old_save=0,old_upload=0;
 reg loading=0,file_valid=0,file_japan=0,incoming_nonzero=0;
 // A file arriving before all region signature words retire is provisional.
 // The stored region is inferred from exact validated length, never defaulted.
 reg expected_upload=0;
 // A selected download after an upload request supersedes local cache commit,
 // but the frozen image must still be served to any delayed host read.
 reg upload_superseded=0;
 reg reset_superseded=0;
 // Own immutable copy of the clean score; game reset can clear source snapshot.
 wire [7:0] frozen_read;
 reg copying=0,prepared=0;reg [7:0] copy_index=0;
 reg committing=0;reg [7:0] commit_index=0;
 reg [$clog2(UNSENT_WAIT_CLOCKS+1)-1:0] wait_counter=0;
 reg warned=0;

 // HPS prefetch 0 plus 185 advancing reads; last read address is sentinel 185.
 // Region format is known before score-file download. An issued host
 // transaction retains its own length even across ROM/region changes.
 wire [7:0] file_length=japan?8'd184:8'd185;
 wire [7:0] load_limit=region_known?file_length:8'd185;
 wire incoming_japan=next_byte==8'd184;
 wire incoming_length_ok=(next_byte==8'd184||next_byte==8'd185)&&(!region_known||next_byte==file_length);
 wire region_mismatch=file_valid&&region_known&&(file_japan!=japan);
 reg [7:0] issued_length=8'd185;
 reg [7:0] upload_next=0;
 reg upload_bad=0;


 reg [7:0] next_byte=0;
 wire new_rom=ioctl_download && (ioctl_index==8'd0);
 wire selected=ioctl_download && (ioctl_index==8'd2);
 wire upload_selected=ioctl_upload && (ioctl_index==8'd2);
 wire selected_rise=selected && !old_selected;
 wire selected_fall=!selected && old_selected;
 wire save_edge=save_pulse && !old_save;
 assign upload_pending=copying||prepared||expected_upload||committing;
 // Only a fully frozen issued generation can coexist with a local restore.
 assign issued_waiting=expected_upload&&!copying&&!prepared&&!committing&&!upload_selected;
 assign restore_file_valid=file_valid&&region_known&&!region_mismatch&&!selected&&!loading&&!committing;
 assign restore_read_byte=(restore_file_valid && restore_read_index<file_length)?
      (active_bank?staging_read:nvram_read):8'h00;
 assign snapshot_read_index=copying?copy_index:ioctl_addr[7:0];
 // Main_MiSTer Save Settings may read index2 without any core request.
 // Serve the last validated file, not zeros or a partial CPU snapshot.
 // A just completed issued image is available even during cache commit.
 wire [1:0] fallback_now=(committing&&region_known&&issued_length==file_length)?2'd2:
                         (file_valid&&region_known&&!region_mismatch)?2'd1:2'd0;
 reg [1:0] fallback_kind=0;
 reg fallback_bank=0;
 reg [7:0] fallback_length=0;
 wire [1:0] host_kind=old_upload?fallback_kind:fallback_now;
 wire host_bank=old_upload?fallback_bank:active_bank;
 wire [7:0] host_length=old_upload?fallback_length:file_length;
 always @(posedge clk_sys)if(upload_selected&&!old_upload)begin
   fallback_kind<=fallback_now;
   fallback_bank<=active_bank;
   fallback_length<=file_length;
 end
 assign ioctl_din=!upload_selected?8'h00:
   expected_upload?(ioctl_addr<{17'd0,issued_length}?frozen_read:8'h00):
   (ioctl_addr<{17'd0,host_length}?
    (host_kind==2'd2 ? frozen_read:host_kind==2'd1 ? 
     (host_bank?staging_host_read:nvram_host_read):8'h00):8'h00);
 // Explicit one-write port per bank. Original load/commit priority and
 // async read contract retained; frozen read consumers are mutually exclusive.
 wire load_first=!reset&&selected_rise&&ioctl_wr&&ioctl_addr==25'd0;
 wire load_next=!reset&&!selected_rise&&selected&&ioctl_wr&&loading&&ioctl_addr=={17'd0,next_byte}&&next_byte<load_limit;
 wire commit_write=!reset&&committing&&!selected&&!upload_selected;
 wire bank_write=load_first||load_next||commit_write;
 wire [7:0] bank_addr=commit_write?commit_index:load_first?8'd0:next_byte;
 wire [7:0] bank_data=commit_write?frozen_read:ioctl_dout;
 wire freeze_write=!reset&&copying&&snapshot_valid&&rom_ready&&!selected&&!upload_selected;
 wire [7:0] freeze_addr=(committing&&!upload_selected)?commit_index:ioctl_addr[7:0];
 toki_score_byte_ram_T1142 live(.clk(clk_sys),.wr_en(bank_write&&active_bank),.wr_addr(bank_addr),.wr_data(bank_data),.rd_addr(restore_read_index),.rd_data(nvram_read),.rd2_addr(ioctl_addr[7:0]),.rd2_data(nvram_host_read));
 toki_score_byte_ram_T1142 stage(.clk(clk_sys),.wr_en(bank_write&&!active_bank),.wr_addr(bank_addr),.wr_data(bank_data),.rd_addr(restore_read_index),.rd_data(staging_read),.rd2_addr(ioctl_addr[7:0]),.rd2_data(staging_host_read));
 toki_score_byte_ram_T1142 frozen(.clk(clk_sys),.wr_en(freeze_write),.wr_addr(copy_index),.wr_data(snapshot_byte),.rd_addr(freeze_addr),.rd_data(frozen_read),.rd2_addr(8'd0),.rd2_data());
 always @(posedge clk_sys)if(load_next)begin
   if(next_byte==182)guard182<=ioctl_dout;
   if(next_byte==184)guard184<=ioctl_dout;
 end
 always @(posedge clk_sys) begin
  // Pinned HPS upload mailbox is not reset by loader_reset.
  // Preserve the immutable issued generation and track the transfer even
  // during loader reset. A reset supersedes any local cache commit.
  old_upload<=upload_selected;
  if(reset)begin
   old_selected<=0;old_save<=0;
   ioctl_upload_req<=0;upload_requested<=0;
   upload_transport_completed<=0;malformed_file<=0;
   accepted_file_bytes<=0;denied_save<=0;
   invalid_file_events<=0;if(expected_upload)begin upload_superseded<=1;reset_superseded<=1;end else begin upload_superseded<=0;reset_superseded<=0;end
   next_byte<=0;loading<=0;file_valid<=0;active_bank<=0;incoming_nonzero<=0;
   copying<=0;prepared<=0;copy_index<=0;wait_counter<=0;warned<=0;committing<=0;commit_index<=0;
   delayed_notice<=0;failure_notice<=0;bad_file_notice<=0;
  end else begin
   old_selected<=selected;old_save<=save_pulse;
   ioctl_upload_req<=0;delayed_notice<=0;failure_notice<=0;bad_file_notice<=0;
   // Reject a provisional file only after actual ROM identity becomes known.
   // Do not invalidate a simultaneous complete replacement of the right region.
   if(region_mismatch)begin file_valid<=0;if(!selected&&!selected_fall&&!loading)malformed_file<=1;bad_file_notice<=1;invalid_file_events<=invalid_file_events+1'b1;end
   if(selected_rise)begin
    if(expected_upload)upload_superseded<=1;
    loading<=1;next_byte<=0;incoming_nonzero<=load_first&&(ioctl_dout!=0);
    // Keep the last committed bank until a complete replacement validates.
    malformed_file<=0;accepted_file_bytes<=0;
    // HPS may assert the very first byte simultaneously with
    // the download-enable edge. Never drop that byte silently.
    if(ioctl_wr)begin
     if(ioctl_addr==25'd0)begin

      next_byte<=8'd1;
      accepted_file_bytes<=8'd1;
     end else begin
      malformed_file<=1;
      invalid_file_events<=invalid_file_events+1'b1;
     end
    end
   end else if(selected && ioctl_wr)begin
    if(!loading || ioctl_addr!= {17'd0,next_byte} ||
       next_byte>=load_limit)begin
      malformed_file<=1;
      invalid_file_events<=invalid_file_events+1'b1;
    end else begin

      next_byte<=next_byte+1'b1;incoming_nonzero<=incoming_nonzero||(ioctl_dout!=0);
      accepted_file_bytes<=accepted_file_bytes+1'b1;
    end
   end
   if(selected_fall)begin
    loading<=0;
    // Original MAME three table blocks encode CPU0x6000A twice:
    // file index182 (within guard4) and index184 (guard1).
    // Both MUST agree; otherwise restoring one byte twice corrupts
    // original game readiness detection or score display.
    // All-zero data is the no-snapshot sentinel, not an original initialized score table.
    if(!malformed_file && incoming_nonzero && incoming_length_ok &&
       (incoming_japan || guard182==guard184))begin
      active_bank<=~active_bank;file_valid<=1;file_japan<=incoming_japan;
    end
    else begin
      malformed_file<=1;
      bad_file_notice<=1;
      invalid_file_events<=invalid_file_events+1'b1;
    end
   end
   // Only allow an HPS upload request after full snapshot has
   // completed; cheat settings never affect score saving.
   // HPS controls the subsequent file write; this is NOT a
   // completed disk save acknowledgement.
   if(save_edge)begin
    upload_transport_completed<=0;
    if(snapshot_valid && rom_ready && region_known && !selected && !selected_fall && !upload_selected &&
       !expected_upload && !copying && !prepared && !committing)begin
      copying<=1;copy_index<=0;issued_length<=file_length;denied_save<=0;upload_requested<=0;
    end else begin
      denied_save<=1;failure_notice<=1;
    end
   end
   if(copying)begin
    if(!snapshot_valid || !rom_ready || selected || upload_selected)begin
     copying<=0;denied_save<=1;failure_notice<=1;
    end else begin

     if(copy_index==issued_length-1)begin
      copying<=0;wait_counter<=0;warned<=0;
      // Private copy is complete even if an unrelated host transfer is active.
      // Never issue a host request until the bus becomes idle.
      if(ioctl_download||ioctl_upload)prepared<=1;
      else begin
       expected_upload<=1;upload_superseded<=0;reset_superseded<=0;ioctl_upload_req<=1;upload_requested<=1;
       upload_next<=0;upload_bad<=0;warned<=0;
      end
     end else copy_index<=copy_index+1'b1;
    end
   end
   // Unlike an issued request, this local prepared image can safely time out.
   // A selected score download/upload takes precedence over a not-yet-issued save.
   if(prepared)begin
    if(!rom_ready||selected||upload_selected)begin
     prepared<=0;denied_save<=1;failure_notice<=1;
    end else if(!ioctl_download&&!ioctl_upload)begin
     prepared<=0;expected_upload<=1;upload_superseded<=0;reset_superseded<=0;
     ioctl_upload_req<=1;upload_requested<=1;upload_next<=0;upload_bad<=0;
     wait_counter<=0;warned<=0;
    end else if(wait_counter==UNSENT_WAIT_CLOCKS-1)begin
     prepared<=0;denied_save<=1;failure_notice<=1;
    end else begin
     if(!warned&&wait_counter==WAIT_CLOCKS-1)begin delayed_notice<=1;warned<=1;end
     wait_counter<=wait_counter+1'b1;
    end
   end
   // No request IDs/cancel ACK in HPS protocol. Never release a pending
   // generation just because time elapsed: a late host read must get that exact clean image.
   if(expected_upload&&!warned)begin
    if(wait_counter==WAIT_CLOCKS-1)begin delayed_notice<=1;warned<=1;end
    else wait_counter<=wait_counter+1'b1;
   end
   // After a complete host read, retain the latest clean scores for
   // subsequent GAME resets in this core session, rather than the boot file.
   // Do not advertise durable host storage; a full core reload uses the SD file.
   // A new host download wins and invalidates the cache as before.
   if(committing)begin
    if(selected)begin committing<=0;end
    else if(!upload_selected)begin

     if(commit_index==issued_length-1)begin
      committing<=0;active_bank<=~active_bank;file_valid<=1;file_japan<=(issued_length==8'd184);
     end else commit_index<=commit_index+1'b1;
    end
   end
   // HPS request finished is a transport event; no host-level
   // proof of durable SD card writing, do NOT show 'Saved OK'.
  end
  if(new_rom)begin
   file_valid<=0;loading<=0;copying<=0;prepared<=0;committing<=0;
   if(expected_upload)begin upload_superseded<=1;reset_superseded<=1;end
  end
  // Issued generation ownership belongs to the HPS transaction, not the
  // game/loader epoch. Never return zero bytes for a still-issued request.
  if(expected_upload && upload_selected && ioctl_rd)begin
    if(ioctl_index!=8'd2 ||
       ioctl_addr!={17'd0,upload_next} || upload_next>=issued_length+8'd1)
      upload_bad<=1;
    else upload_next<=upload_next+1'b1;
   end
   if(expected_upload && old_upload && !upload_selected)begin
    expected_upload<=0;
    upload_transport_completed<=!reset && !new_rom && !reset_superseded && !upload_bad && upload_next==issued_length+8'd1;
    if(!reset && !new_rom && !reset_superseded)begin
     if(upload_bad || upload_next!=issued_length+8'd1)begin denied_save<=1;failure_notice<=1;end
     else if(!selected && !upload_superseded && !selected_fall)begin committing<=1;commit_index<=0;end
    end
   end
 end
endmodule

module toki_score_byte_ram_T1142(input wire clk,wr_en,input wire [7:0] wr_addr,wr_data,rd_addr,output wire [7:0] rd_data,input wire [7:0] rd2_addr,output wire [7:0] rd2_data);
 (* ramstyle="MLAB" *) reg [7:0] mem[0:184];
 always @(posedge clk)if(wr_en)mem[wr_addr]<=wr_data;
 assign rd_data=mem[rd_addr];
 assign rd2_data=mem[rd2_addr];
endmodule
