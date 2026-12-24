// One host-clock 256x32 native-save journal; eight 128-byte captures.
// Same native nonvolatile APF slot protocol (103) used by P380/P472.
// Preserve old validated records; append logical record; no target commands or file I/O during play.
module p1145_native_journal(
 input wire clk,rst,table_write,input wire [7:0] table_word,input wire [31:0] table_data,
 input wire upload_begin,input wire [47:0] upload_size,
 input wire upload_write,input wire [11:0] upload_offset,input wire [31:0] upload_data,
 input wire boot_complete,append_start,clear_journal,recover_fault_request,
 output wire [4:0] capture_word,input wire [31:0] capture_data,sd_witness,
 input wire [8:0] read_word,output wire [31:0] read_data,
 output wire ready,full,read_ready,publish,existing,output wire [7:0] publish_word,
 output wire [31:0] publish_size,output reg fault,output reg bad_existing,output reg [4:0] used,output wire recoverable_fault,recover_committed
);
 (* ramstyle="M10K" *) reg [31:0] mem[0:255];
 reg [4:0] slot_index;
 reg known,seen,expected_old,expected_extended,boot_done,host_write_d;
 reg upload_extended,prefix_loaded,guard_q;
 reg [2:0] bad_reason;
 localparam [1:0] RK_NONE=0,RK_MISSING=1,RK_LIVE_SIZE=2;
 reg [1:0] recover_kind;
 reg hard_fault,recovery_meta_ok;
 localparam [31:0] PAD_MAGIC=32'h425a5044;
 reg loading,loaded,empty_tail,blank_record,valid_header;
 reg [8:0] upload_count;
 reg [31:0] xor_sum;
 reg appending,committed,dirty,published,cleared;
 reg [4:0] write_word_idx;
 reg [3:0] settle_cycles;
 // Held source payload enters a single host-domain capture register.
 // The next host edge writes RAM and updates checksum synchronously.
 (* preserve *) reg [31:0] capture_data_q;
 reg [31:0] raw_read;
 reg read_valid_q;
 wire valid_word=table_word[7:6]==0;
 wire id_write=table_write&&valid_word&&!table_word[0];
 wire len_write=table_write&&valid_word&&table_word[0]&&known&&table_word[5:1]==slot_index;
 wire slot_id_match=table_data==103;
 // One shared length classifier for all metadata checks (bits 10,2 only).
 wire table_other=|(table_data & 32'hfffffbfb);
 wire table_zero=!table_other&&!table_data[10]&&!table_data[2];
 wire table_1024=!table_other&&table_data[10]&&!table_data[2];
 wire table_1028=!table_other&&table_data[10]&&table_data[2];
 wire size_other=|(upload_size & 48'hfffffffffbfb);
 wire size_1024=!size_other&&upload_size[10]&&!upload_size[2];
 wire size_1028=!size_other&&upload_size[10]&&upload_size[2];
 wire count_in_range=!upload_count[8] || (upload_extended&&upload_count==9'd256);
 wire count_last=upload_extended?(upload_count==9'd256):(upload_count==9'd255);
 wire upload_good=loading&&upload_write&&count_in_range&&upload_offset==12'h400+{1'b0,upload_count,2'b00};
 wire first_guard=upload_extended&&upload_count==0&&upload_data==PAD_MAGIC;
 wire tail_padding=upload_extended&&!prefix_loaded&&upload_count==256;
 wire payload_write=upload_good&&!first_guard&&!tail_padding;
 wire [7:0] upload_index=upload_count[7:0]-{7'd0,prefix_loaded};
 wire [4:0] upword=upload_index[4:0];
 wire [7:0] read_index=read_word[7:0]-8'd1;
 wire prev_loaded_ok=loaded&&!loading;
 // Only proven empty late descriptor or corrected live length for this launch. Never accept a new unknown existing file.
 assign recoverable_fault=fault&&!hard_fault&&recovery_meta_ok&&known&&seen&&!loading&&!appending&&!table_write&&!upload_begin&&!upload_write&&
  ((recover_kind==RK_MISSING&&!expected_old&&!loaded&&!committed&&!cleared&&!bad_existing)||
   (recover_kind==RK_LIVE_SIZE&&(committed||cleared)&&published));
 assign recover_committed=recoverable_fault&&(recover_kind==RK_LIVE_SIZE);
 assign ready=boot_done&&known&&seen&&!fault&&!loading&&(cleared||bad_existing||!expected_old||prev_loaded_ok)&&!appending&&!committed;
 assign full=used==8;
 assign existing=seen&&expected_old;
 assign capture_word=write_word_idx;
 wire validated_old=boot_done&&expected_old&&loaded&&!loading&&!bad_existing;
 assign publish=(committed||validated_old||cleared)&&dirty&&!fault&&!table_write&&!host_write_d;
 assign publish_word={2'b0,slot_index,1'b1};
 assign publish_size=32'd1028;
 assign read_ready=!appending&&!dirty&&!fault&&(((committed||cleared)&&published)||validated_old);
 assign read_data=guard_q?PAD_MAGIC:read_valid_q?raw_read:32'd0;
 wire append_write=appending&&!fault&&(&settle_cycles);
 // Original later append XOR assignment has priority on overlap; one operand mux and XOR.
 wire [31:0] checksum_step=xor_sum^((append_write&&write_word_idx!=31)?capture_data_q:upload_data);
 wire [7:0] write_addr=payload_write?upload_index:{used[2:0],write_word_idx};
 wire [31:0] write_data=payload_write?upload_data:(write_word_idx==31?xor_sum:capture_data_q);
 // One write port, one registered host read. Read gating hides unwritten empty entries.
 always @(posedge clk)begin
  if(appending&&!fault&&settle_cycles==4'd14)capture_data_q<=(write_word_idx==25&&bad_existing)?{24'h424144,5'd0,bad_reason}:(write_word_idx==26&&sd_witness[31])?sd_witness:capture_data;
  if(payload_write||append_write)mem[write_addr]<=write_data;
  raw_read<=mem[read_index];
 end
 always @(posedge clk)begin
  if(rst)begin
   slot_index<=0;known<=0;seen<=0;expected_old<=0;expected_extended<=0;boot_done<=0;host_write_d<=0;
   fault<=0;recover_kind<=RK_NONE;hard_fault<=0;recovery_meta_ok<=0;bad_existing<=0;bad_reason<=0;loading<=0;loaded<=0;empty_tail<=0;blank_record<=0;valid_header<=0;upload_count<=0;xor_sum<=0;used<=0;
   appending<=0;committed<=0;dirty<=0;published<=0;cleared<=0;write_word_idx<=0;settle_cycles<=0;read_valid_q<=0;guard_q<=0;upload_extended<=0;prefix_loaded<=0;
  end else begin
   host_write_d<=table_write;
   guard_q<=read_ready&&read_word==0;
   read_valid_q<=read_ready&&read_word!=0&&read_word<=256&&{2'b0,read_index[7:5]}<used;
   if(id_write)begin
    if(slot_id_match&&!known)begin slot_index<=table_word[5:1];known<=1;end
    else if(known&&(slot_id_match!=(table_word[5:1]==slot_index)))begin fault<=1;hard_fault<=1;end
   end
   if(len_write)begin
    if(!boot_done)begin
     if(!table_zero&&!table_1024&&!table_1028)begin bad_existing<=1;bad_reason<=3'd1;end
     if(seen&&(expected_old!=(!table_zero)||expected_extended!=(table_1028)))begin fault<=1;hard_fault<=1;end
     seen<=1;expected_old<=!table_zero;expected_extended<=table_1028;
    end else if(fault)begin
     if(recover_kind==RK_MISSING&&!hard_fault)begin
      if(table_zero&&!loaded&&!loading&&!expected_old&&!bad_existing)begin seen<=1;recovery_meta_ok<=1;end
      else begin hard_fault<=1;recovery_meta_ok<=0;end
     end else if(recover_kind==RK_LIVE_SIZE&&!hard_fault)recovery_meta_ok<=table_1028;
    end else if(committed||validated_old||cleared)begin
     if(table_zero)dirty<=1;
     else if((!table_1028&&!(table_1024&&!expected_extended&&!published))||(committed&&!published))begin
      fault<=1;recovery_meta_ok<=0;
      if((committed||cleared)&&published)recover_kind<=RK_LIVE_SIZE;
      else hard_fault<=1;
     end
    end else if(!bad_existing&&(expected_old?(expected_extended?!table_1028:!table_1024):!table_zero))begin fault<=1;hard_fault<=1;end
   end
   if(upload_begin)begin
    if(boot_done||loading||loaded||appending)begin fault<=1;hard_fault<=1;end
    else if(!size_1024&&!size_1028)begin bad_existing<=1;bad_reason<=3'd1;end
    else begin loading<=1;upload_count<=0;used<=0;empty_tail<=0;xor_sum<=0;upload_extended<=size_1028;prefix_loaded<=0;end
   end
   if(upload_write)begin
    if(!upload_good)begin if(boot_done)begin fault<=1;hard_fault<=1;end else begin bad_existing<=1;if(!bad_existing)bad_reason<=3'd2;end end
    else begin
     if(first_guard)prefix_loaded<=1;
     else if(tail_padding)begin if(upload_data!=0)begin bad_existing<=1;bad_reason<=3'd3;end end
     else if(upword==0)begin blank_record<=upload_data==0;valid_header<=upload_data==32'h32545a42;xor_sum<=upload_data;end
     else if(upword<31)begin
      xor_sum<=checksum_step;
      if(upload_data!=0&&blank_record)begin blank_record<=0;valid_header<=0;end
     end else begin
      if(blank_record&&upload_data==0)empty_tail<=1;
      else if(!valid_header||empty_tail||upload_data!=xor_sum)begin bad_existing<=1;if(!bad_existing)bad_reason<=3'd4;end
      else used<=used+1'b1;
      xor_sum<=0;
     end
     upload_count<=upload_count+1'b1;
     if(count_last)begin loading<=0;loaded<=1;end
    end
   end
   if(boot_complete&&!boot_done)begin
    boot_done<=1;
    if(!known||!seen)begin
     fault<=1;recovery_meta_ok<=0;
     if(!expected_old&&!loading&&!loaded&&!upload_write&&!upload_begin&&!bad_existing)recover_kind<=RK_MISSING;
     else hard_fault<=1;
    end
    else if(expected_old&&(bad_existing||!prev_loaded_ok||loading||upload_write||upload_begin||expected_extended!=upload_extended))begin
     // The original file remains untouched until an intentional capture is committed.
     bad_existing<=1;used<=0;loading<=0;dirty<=0;
     if(!bad_existing)bad_reason<=3'd5;
    end else if(!expected_old&&(loading||upload_write||upload_begin||prev_loaded_ok))begin fault<=1;hard_fault<=1;end
    else if(expected_old&&!expected_extended)dirty<=1;
   end
   if(append_start)begin
    if(ready&&!full)begin appending<=1;write_word_idx<=0;settle_cycles<=0;xor_sum<=0;end
    else begin fault<=1;hard_fault<=1;end
   end
   if(appending&&!fault)begin if(append_write)settle_cycles<=0;else settle_cycles<=settle_cycles+1'b1;end
   if(append_write)begin
    if(write_word_idx==31)begin appending<=0;committed<=1;used<=used+1'b1;dirty<=1;published<=0;end
    else begin xor_sum<=checksum_step;write_word_idx<=write_word_idx+1'b1;end
   end
   if(publish)begin dirty<=0;published<=1;end
   // Confirmation never clears records. A simultaneous host command blocks recovery.
   if(recover_fault_request&&recoverable_fault&&!table_write&&!upload_begin&&!upload_write&&!append_start&&!clear_journal)begin
    fault<=0;recover_kind<=RK_NONE;recovery_meta_ok<=0;
    if(recover_committed)begin dirty<=1;published<=0;end
   end
   // A confirmed menu reset invalidates logical records; no RAM erase pass.
   // The native slot is saved only on the ordinary exit path.
   if(clear_journal&&boot_done&&known&&seen&&!fault&&!loading&&!appending)begin
    used<=0;bad_existing<=0;bad_reason<=0;cleared<=1;dirty<=1;published<=0;
   end
  end
 end
endmodule
