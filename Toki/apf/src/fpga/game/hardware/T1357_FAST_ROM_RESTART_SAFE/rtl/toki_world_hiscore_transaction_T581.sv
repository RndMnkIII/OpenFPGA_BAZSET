// T581 Original 1989 TAD World Toki high-score RAM transaction engine.
//
// Verified original official MAME hiscore.dat indices (T580):
// 0..179  -> CPU 0x066B5E..0x066C11, 180 score table bytes
// 180..183-> CPU 0x060008..0x06000B, 4 initialization guard bytes
// 184     -> CPU 0x06000A, 1 overlapping guard byte
// Phys SDRAM word = 0x40000 + (CPU byte address - 0x60000)/2 (T140).
//
// This module uses an ABSTRACT one-request/one-response typed bus.
// A future owner-approved glue must arbitrate the actual MiSTer SDRAM
// donor (port1 otherwise owned by HPS 15-ROM download), quiesce writes,
// and connect real MiSTer ioctl save/load completion. The RAM byte
// mapping and 185-byte snapshot/restore can be verified independently.
// NO 64KiB RAM shadow and no performance change to the game until
// this gets genuinely integrated into the MiSTer emu.sv.
// NEVER advertise highscore saved unless HPS confirms file write.
module toki_world_hiscore_transaction_T581 #(
 parameter integer TIMEOUT_CLOCKS=2048
)(
 input wire clk_sys,reset,japan,
 input wire rom_ready,game_at_safe_point,cheat_active,
 input wire start_save,start_restore,abort,
 output wire request_valid,request_write,
 output wire [19:0] request_phys_word,
 output wire [15:0] request_write_data,
 output wire [1:0] request_write_mask,
 input wire request_accept,
 input wire read_response_valid,
 input wire [15:0] read_response_word,
 input wire write_response_done,
 output wire [7:0] record_index,
 input wire [7:0] restore_record_byte,
 input wire restore_source_valid,
 output reg restore_preflight_retry,
 input wire [7:0] upload_read_index,
 output wire [7:0] upload_read_byte,
 output reg upload_snapshot_valid,
 output reg busy,
 output reg done_save,
 output reg done_restore,
 output reg blocked,
 output reg timeout_error,
 output reg restore_partial_failure=0,
 output reg [7:0] completed_bytes
);
 localparam [2:0] S_IDLE=3'd0,S_OFFER=3'd1,S_WAIT=3'd2,S_FINISH=3'd3,S_PREP=3'd4;
 reg [2:0] state=S_IDLE;
 reg restore_mode=0;
 reg [7:0] idx=0;
 reg [15:0] wait_clocks=0;
 wire [7:0] snap_read;
 wire [23:0] cpu_byte_addr;
 wire selected_hi;
 wire region_valid;
 wire [1:0] region_id;
 wire [7:0] selected_response_byte;
 toki_world_hiscore_layout_T580 map185(
.japan(japan), .byte_index(idx),.cpu_byte_address(cpu_byte_addr),
 .physical_word_address(request_phys_word),
 .byte_is_upper(selected_hi),.range_id(region_id),
 .valid(region_valid),
 .physical_word_data(read_response_word),
 .candidate_byte_from_big_endian_68000_word(selected_response_byte)
 );
 wire [7:0] last_index=japan?8'd183:8'd184;
 assign record_index=idx;
 // Do not offer a write on the same edge as a terminal timeout/abort.
 assign request_valid=(state==S_OFFER) && region_valid && safe && !abort && wait_clocks<TIMEOUT_CLOCKS;
 assign request_write=restore_mode;
 assign request_write_data=selected_hi ?
          {snap_read,8'h00}:{8'h00,snap_read};
 assign request_write_mask=selected_hi?2'b10:2'b01;
 assign upload_read_byte=(upload_snapshot_valid && upload_read_index<=last_index) ?
                          snap_read:8'h00;
 wire safe=rom_ready && game_at_safe_point;
 // Restore and published upload are mutually exclusive. Share the byte
 // read mux and write port; preserve the asynchronous consumer contract.
 wire write_prep=!reset&&!abort&&(!busy||safe)&&state==S_PREP&&restore_source_valid;
 wire write_save=!reset&&!abort&&(!busy||safe)&&state==S_WAIT&&!restore_mode&&read_response_valid;
 wire [7:0] snap_addr=(restore_mode&&busy)?idx:upload_read_index;
 toki_score_snapshot_ram_T1150 snapshot(.clk(clk_sys),.wr_en(write_prep||write_save),
  .wr_addr(idx),.wr_data(write_prep?restore_record_byte:selected_response_byte),
  .rd_addr(snap_addr),.rd_data(snap_read));
 always @(posedge clk_sys)begin
  if(reset)begin
   state<=S_IDLE;restore_mode<=0;idx<=0;wait_clocks<=0;
   upload_snapshot_valid<=0;busy<=0;done_save<=0;
   done_restore<=0;blocked<=0;timeout_error<=0;restore_preflight_retry<=0;restore_partial_failure<=0;
   completed_bytes<=0;
  end else begin
   done_save<=0;done_restore<=0;restore_partial_failure<=0;
   if(abort || (busy && !safe))begin
    if(busy)begin
     blocked<=1;
     if(restore_mode&&(completed_bytes!=0||state==S_WAIT||(state==S_OFFER&&request_accept)))
      restore_partial_failure<=1;
    end
    state<=S_IDLE;busy<=0;wait_clocks<=0;
    // Save snapshot becomes invalid on abort; never upload partial data.
    upload_snapshot_valid<=0;
   end else case(state)
    S_IDLE:begin
     wait_clocks<=0;
     if(start_save && !start_restore && safe)begin
      busy<=1;restore_mode<=0;idx<=0;completed_bytes<=0;
      blocked<=0;timeout_error<=0;upload_snapshot_valid<=0;restore_preflight_retry<=0;
      state<=S_OFFER;
     end else if(start_restore && !start_save && safe && restore_source_valid)begin
      busy<=1;restore_mode<=1;idx<=0;completed_bytes<=0;
      blocked<=0;timeout_error<=0;upload_snapshot_valid<=0;restore_preflight_retry<=0;
      state<=S_PREP;
     end else if(start_save||start_restore)begin
      blocked<=1;restore_preflight_retry<=start_restore&&!start_save&&!restore_source_valid;
     end
    end
    // Freeze all 185 validated bytes before the first physical write.
    // A competing host download may invalidate the source during PREP,
    // but can never change the image once a restore has started writing.
    // The existing snapshot RAM is mutually exclusive between save and
    // restore; HPS upload owns its own immutable frozen image.
    S_PREP:begin
     if(!restore_source_valid)begin
      busy<=0;state<=S_IDLE;blocked<=1;idx<=0;restore_preflight_retry<=1;
     end else begin

      if(idx==last_index)begin idx<=0;state<=S_OFFER;end
      else idx<=idx+1'b1;
     end
    end
    S_OFFER:begin
     if(request_accept)begin
      wait_clocks<=0;state<=S_WAIT;
     end else if(wait_clocks>=TIMEOUT_CLOCKS)begin
      busy<=0;state<=S_IDLE;timeout_error<=1;
      upload_snapshot_valid<=0;
      if(restore_mode&&completed_bytes!=0)restore_partial_failure<=1;
     end else wait_clocks<=wait_clocks+16'd1;
    end
    S_WAIT:begin
     if(restore_mode ? write_response_done:read_response_valid)begin

      completed_bytes<=completed_bytes+8'd1;
      wait_clocks<=0;
      if(idx==last_index)state<=S_FINISH;
      else begin idx<=idx+8'd1;state<=S_OFFER;end
     end else if(wait_clocks>=TIMEOUT_CLOCKS)begin
      busy<=0;state<=S_IDLE;timeout_error<=1;
      upload_snapshot_valid<=0;
      if(restore_mode)restore_partial_failure<=1;
     end else wait_clocks<=wait_clocks+16'd1;
    end
    S_FINISH:begin
     busy<=0;state<=S_IDLE;
     if(restore_mode)done_restore<=1;
     else begin upload_snapshot_valid<=1;done_save<=1;end
    end
   endcase
  end
 end
endmodule

module toki_score_snapshot_ram_T1150(input wire clk,wr_en,input wire [7:0] wr_addr,wr_data,rd_addr,output wire [7:0] rd_data);
 (* ramstyle="MLAB, no_rw_check" *) reg [7:0] mem[0:184];
 always @(posedge clk)if(wr_en)mem[wr_addr]<=wr_data;
 assign rd_data=mem[rd_addr];
endmodule
