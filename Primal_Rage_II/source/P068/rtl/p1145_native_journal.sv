// One host-clock 256x32 native-save journal; eight 128-byte captures.
// Same native nonvolatile APF slot protocol (103) used by P380/P472.
// Preserve old validated records; append logical record; no target commands or file I/O during play.
// Optional format constraints; enabled in PR2. Empty zero-filled rows remain legal.
module p1145_native_journal #(
 parameter CHECK_SCHEMA=0, GUARDED_TRANSPORT=0, PREBOOT_CAPTURE=0, TABLE_DISCOVERY=0,
 parameter [31:0] EXPECTED_TAG=0,EXPECTED_BYTES=0,EXPECTED_HZ=0,EXPECTED_TICK=0,EXPECTED_SAMPLE=0
)(
 input wire clk,rst,table_write,input wire [7:0] table_word,input wire [31:0] table_data,
 input wire upload_begin,input wire [47:0] upload_size,
 input wire upload_write,input wire [11:0] upload_offset,input wire [31:0] upload_data,
 input wire boot_complete,append_start,transport_complete,
 input wire scan_found,input wire [7:0] scan_word,input wire [31:0] scan_size,
 output wire [4:0] capture_word,input wire [31:0] capture_data,
 input wire [8:0] read_word,output wire [31:0] read_data,
 output wire ready,full,read_ready,publish,existing,output wire [7:0] publish_word,
 output wire [31:0] publish_size,output reg fault,output wire [4:0] used
);
 (* ramstyle="M10K" *) reg [31:0] mem[0:255];
 reg [4:0] slot_index;
 reg known,seen,expected_old,boot_done,host_write_d;
 reg loading,loaded,empty_tail,blank_record,valid_header;
 reg expected_extended,upload_extended,prefix_loaded,guard_q;
 localparam [31:0] PAD_MAGIC=32'h425a5044;
 reg [8:0] upload_count;
 reg [3:0] used_count;
 assign used={1'b0,used_count};
 reg [31:0] xor_sum;
 reg appending,committed,dirty,published;
 reg [4:0] write_word_idx;
 reg [3:0] settle_cycles;
 // Sealed capture payload stays stable. Register it one cycle before the
 // native RAM write, avoiding the diagnostic mux on the RAM/checksum path.
 (* preserve *) reg [31:0] capture_data_q;
 reg [31:0] raw_read;
 reg read_valid_q;
 wire valid_word=table_word[7:6]==0;
 wire id_write=table_write&&valid_word&&!table_word[0];
 wire len_write=table_write&&valid_word&&table_word[0]&&known&&table_word[5:1]==slot_index;
 wire slot_id_match=table_data==103;
 wire [8:0] upload_limit=upload_extended?9'd257:9'd256;
 wire upload_good=loading&&upload_write&&upload_count<upload_limit&&upload_offset==12'h400+{1'b0,upload_count,2'b00};
 // Prefix is emitted instead of exposing the first real record to a potential
 // firmware one-word read shift. Shifted transport must have zero final pad.
 wire first_guard=upload_extended&&upload_count==0&&upload_data==PAD_MAGIC;
 wire tail_padding=upload_extended&&!prefix_loaded&&upload_count==256;
 wire payload_write=upload_good&&!first_guard&&!tail_padding;
 wire [7:0] upload_index=upload_count[7:0]-{7'd0,prefix_loaded};
 wire [4:0] upword=upload_index[4:0];
 wire [7:0] read_index=read_word[7:0]-(GUARDED_TRANSPORT?8'd1:8'd0);
 // A foreign journal may have the same magic and a valid XOR. Do not append to it.
 wire bad_schema=CHECK_SCHEMA&&(
   (upword==2&&upload_data!=EXPECTED_TAG)||
   (upword==3&&upload_data!=EXPECTED_BYTES)||
   (upword==4&&upload_data!=EXPECTED_HZ)||
   (upword==5&&upload_data!=EXPECTED_TICK)||
   (upword==22&&upload_data!=EXPECTED_SAMPLE));
 // PR2 schema-1 upload validation only. Never participates in game/media-ready.
 // Share a 24-bit reference register across elapsed, classified frames, and VRAM samples.
 // No new RAM/DSP and no new state in capture/read/write datapaths.
 wire bad_pr2_fields;
 generate if(CHECK_SCHEMA&&EXPECTED_TAG==32'h50523201)begin: pr2_schema_fields
  reg format41,format42;
  reg [23:0] count_ref;
  always @(posedge clk) begin
   if(rst)begin format41<=0;format42<=0;count_ref<=0;end
   else if(payload_write) begin
    case(upword)
     1:begin format41<=upload_data[5:0]>=6'd41;format42<=upload_data[5:0]>=6'd42;end
     7,20:count_ref<=upload_data[23:0];
     9:count_ref<={8'b0,upload_data[31:16]};
     default:begin end
    endcase
   end
  end
  wire narrow24=upword==6||upword==7||upword==8||upword==13||upword==16||upword==20||upword==21;
  // The reference is valid before each bound check due to exact sequential upload ordering.
  assign bad_pr2_fields=
     (upword==1&&((|upload_data[31:6])||upload_data[5:0]<6'd38||upload_data[5:0]>6'd51))||
     (narrow24&&(|upload_data[31:24]))||
     (upword==15&&(|upload_data[31:16]))||
     (upword==18&&(|upload_data[31:20]))||
     (upword==19&&((|upload_data[31:23])||(!format42&&(|upload_data[22:21]))))||
     (upword==23&&((|upload_data[31:6])||(!format42&&upload_data[5])||(!format41&&upload_data[4])))||
     (upword>=24&&upword<31&&(|upload_data))||
     ((upword==8||upword==21)&&upload_data[23:0]>count_ref)||
     (upword==9&&upload_data[15:0]>upload_data[31:16])||
     (upword==10&&(upload_data[31:16]>count_ref[15:0]||upload_data[15:0]>count_ref[15:0]));
 end else begin: no_pr2_schema_fields
  assign bad_pr2_fields=1'b0;
 end endgenerate
 wire prev_loaded_ok=loaded&&!loading;
 // Host APF allcomplete only admits capture when the slot table and any
 // previous journal upload agree, including length/schema validation.
 wire early_admit=PREBOOT_CAPTURE&&transport_complete&&known&&seen&&!fault&&!table_write&&!host_write_d&&
  (expected_old==prev_loaded_ok)&&!loading&&!upload_write&&!upload_begin&&
  (!expected_old||expected_extended==upload_extended);
 assign ready=boot_done&&known&&seen&&!fault&&(expected_old?prev_loaded_ok:!loading)&&!appending&&!committed;
 assign full=used==8;
 // An allocated all-zero save is not a validated existing report.
 assign existing=seen&&expected_old&&((loaded&&!loading&&used_count!=0)||fault);
 assign capture_word=write_word_idx;
 wire validated_old=boot_done&&expected_old&&loaded&&!loading&&used_count!=0;
 assign publish=(committed||validated_old)&&dirty&&!fault&&!table_write&&!host_write_d;
 assign publish_word={2'b0,slot_index,1'b1};
 assign publish_size=GUARDED_TRANSPORT?32'd1028:32'd1024;
 assign read_ready=!appending&&!dirty&&!fault&&((committed&&published)||validated_old);
 assign read_data=guard_q?PAD_MAGIC:read_valid_q?raw_read:32'd0;
 wire append_write=appending&&!fault&&(&settle_cycles);
 // A common XOR datapath for incoming data and finalized capture words.
 // Preserve the original append assignment priority if an invalid overlap occurs.
 wire [31:0] checksum_step=xor_sum^((append_write&&write_word_idx!=31)?capture_data_q:upload_data);
 wire [7:0] write_addr=payload_write?upload_index:{used[2:0],write_word_idx};
 wire [31:0] write_data=payload_write?upload_data:(write_word_idx==31?xor_sum:capture_data_q);
 // One write port, one registered host read. Read gating hides unwritten empty entries.
 always @(posedge clk)begin
  if(appending&&!fault&&settle_cycles==4'd14)capture_data_q<=capture_data;
  if(payload_write||append_write)mem[write_addr]<=write_data;
  raw_read<=mem[read_index];
 end
 always @(posedge clk)begin
  if(rst)begin
   slot_index<=0;known<=0;seen<=0;expected_old<=0;boot_done<=0;host_write_d<=0;
   fault<=0;loading<=0;loaded<=0;empty_tail<=0;blank_record<=0;valid_header<=0;upload_count<=0;xor_sum<=0;used_count<=0;
   appending<=0;committed<=0;dirty<=0;published<=0;write_word_idx<=0;settle_cycles<=0;read_valid_q<=0;expected_extended<=0;upload_extended<=0;prefix_loaded<=0;guard_q<=0;
  end else begin
   host_write_d<=table_write;
   guard_q<=GUARDED_TRANSPORT&&read_ready&&read_word==0;
   read_valid_q<=read_ready&&(!GUARDED_TRANSPORT||(read_word!=0&&read_word<=256))&&{2'b0,read_index[7:5]}<used;
   // The port-A scanner can recover the slot even if raw table writes happened
   // before this observer left reset. Do not reinterpret a live/committed journal.
   if(TABLE_DISCOVERY&&scan_found&&!boot_done&&!table_write&&!host_write_d)begin
    if(scan_word[7:6]!=0||!scan_word[0]||(scan_size!=0&&scan_size!=1024&&scan_size!=1028))fault<=1;
    else if((known&&slot_index!=scan_word[5:1])||
            (seen&&(expected_old!=(scan_size!=0)||expected_extended!=(scan_size==1028))))fault<=1;
    else begin
     known<=1;seen<=1;slot_index<=scan_word[5:1];
     expected_old<=scan_size!=0;expected_extended<=scan_size==1028;
    end
   end
   if(id_write)begin
    if(slot_id_match&&!known)begin slot_index<=table_word[5:1];known<=1;end
    else if(known&&(slot_id_match!=(table_word[5:1]==slot_index)))fault<=1;
   end
   if(len_write)begin
    if(!boot_done)begin
     if(table_data!=0&&table_data!=1024&&!(GUARDED_TRANSPORT&&table_data==1028))fault<=1;
     if(seen&&(expected_old!=(table_data!=0)||expected_extended!=(table_data==1028)))fault<=1;
     seen<=1;expected_old<=table_data!=0;expected_extended<=table_data==1028;
    end else if(committed||validated_old)begin
     if(table_data==0)dirty<=1;
     else if((table_data!=publish_size&&!(GUARDED_TRANSPORT&&table_data==1024&&!expected_extended&&!published))||(committed&&!published))fault<=1;
    end else if(table_data!=(expected_old?(expected_extended?1028:1024):0))fault<=1;
   end
   if(upload_begin)begin
    if(boot_done||loading||loaded||(upload_size!=1024&&!(GUARDED_TRANSPORT&&upload_size==1028))||appending)fault<=1;
    else begin loading<=1;upload_count<=0;used_count<=0;empty_tail<=0;xor_sum<=0;upload_extended<=upload_size==1028;prefix_loaded<=0;end
   end
   if(upload_write)begin
    if(!upload_good)fault<=1;
    else begin
     if(first_guard)prefix_loaded<=1;
     else if(tail_padding)begin if(upload_data!=0)fault<=1;end
     else if(upword==0)begin blank_record<=upload_data==0;valid_header<=upload_data==32'h32545a42;xor_sum<=upload_data;end
     else if(upword<31)begin
      xor_sum<=checksum_step;
      if(upload_data!=0&&blank_record)begin blank_record<=0;valid_header<=0;end
      else if(!blank_record&&(bad_schema||bad_pr2_fields))valid_header<=0;
     end else begin
      if(blank_record&&upload_data==0)empty_tail<=1;
      else if(!valid_header||empty_tail||upload_data!=xor_sum)fault<=1;
      else used_count<=used_count+1'b1;
      xor_sum<=0;
     end
     upload_count<=upload_count+1'b1;
     if(upload_count==upload_limit-1'b1)begin loading<=0;loaded<=1;end
    end
   end
   if(((boot_complete&&!TABLE_DISCOVERY)||early_admit)&&!boot_done)begin
    boot_done<=1;
    if(!known||!seen||(expected_old!=prev_loaded_ok)||loading||upload_write||upload_begin||(expected_old&&expected_extended!=upload_extended))fault<=1;
    // Publish a guarded copy of a validated legacy image, retaining all rows.
    else if(GUARDED_TRANSPORT&&expected_old&&!expected_extended&&used_count!=0)dirty<=1;
   end
   if(append_start)begin
    if(ready&&!full)begin appending<=1;write_word_idx<=0;settle_cycles<=0;xor_sum<=0;end
    else fault<=1;
   end
   if(appending&&!fault)begin if(append_write)settle_cycles<=0;else settle_cycles<=settle_cycles+1'b1;end
   if(append_write)begin
    if(write_word_idx==31)begin appending<=0;committed<=1;used_count<=used_count+1'b1;dirty<=1;published<=0;end
    else begin xor_sum<=checksum_step;write_word_idx<=write_word_idx+1'b1;end
   end
   if(publish)begin dirty<=0;published<=1;end
  end
 end
endmodule
