// Pocket P002: external asynchronous SRAM, 60 MHz. No embedded ROM.
// Physical SRAM timing: address/data setup 1 cycle; WE low 4; hold 1.
// OE low for 5 cycles before capture, with turnaround in IDLE.
module toki_world_oki_original_9m1_cache_T255_T985_ctx(
 input wire context_capture,context_restore,context_reset,toki_step_en,
 input wire clk_sys,reset,rom_ready,
 input wire upload_valid,input wire [23:0] upload_addr,input wire [15:0] upload_data,
 input wire [6:0] sample_table_index,
 output wire [17:0] sample_table_start,sample_table_end,
 input wire [17:0] voice_addr0,voice_addr1,voice_addr2,voice_addr3,
 output wire [7:0] voice_data0,voice_data1,voice_data2,voice_data3,
 output wire [3:0] voice_data_valid,
 output reg ready,busy,error,
 output reg [31:0] original_words_loaded,
 output wire [31:0] original_bursts_loaded,
 output wire [24:1] phy_addr3,output wire [3:0] phy_len3,output wire phy_req3,
 input wire phy_ack3,phy_burst_valid,phy_burst_owner,input wire [15:0] phy_burst_data,
 output wire rom_crc_pass,rom_crc_fail,output wire [31:0] rom_crc_observed,
 output wire sram_near_full,output reg [16:0] sram_a,
 inout wire [15:0] sram_dq,output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 wire do_write=!reset && upload_valid && upload_addr>=24'h030000 && upload_addr<24'h040000;
 wire [15:0] capture_index=upload_addr[15:0];
 (* ramstyle = "M10K, no_rw_check" *) reg [35:0] sample_table[0:127];
 reg [35:0] table_word;
 reg [15:0] header_word0,header_word1;
 assign sample_table_start=ready?table_word[35:18]:18'd0;
 assign sample_table_end=ready?table_word[17:0]:18'd0;
 assign phy_addr3=0; assign phy_len3=8; assign phy_req3=0; assign original_bursts_loaded=0;
 // 64-word elastic FIFO. Stop upstream at 32, reserving the rest for
 // already-issued SDRAM writes; actual overflow is a sticky fatal error.
 reg [15:0] fifo[0:63];
 reg [6:0] wr_ptr,rd_ptr;
 wire [6:0] level=wr_ptr-rd_ptr;
 assign sram_near_full=level>=7'd32;
 localparam IDLE=0,WSET=1,WRITE=2,WHOLD=3,READ=4;
 reg [2:0] state;
 reg [2:0] count;
 reg [15:0] write_data;
 reg [16:0] words_written;
 wire take_write=state==IDLE && level!=0;
 wire accept=do_write && level<64 && original_words_loaded<65536 && capture_index==original_words_loaded[15:0];
 wire read_active=state==READ;
 assign sram_we_n=state!=WRITE;
 assign sram_oe_n=!read_active;
 assign sram_ub_n=!(state!=IDLE);
 assign sram_lb_n=sram_ub_n;
 assign sram_dq=(state==WSET||state==WRITE||state==WHOLD)?write_data:16'hzzzz;
 function automatic [15:0] physical(input [15:0] q);
  physical={q[15],q[12],q[13],q[14],q[11:0]};
 endfunction
 function automatic [6:0] prefix_hash(input [15:0] q);
  prefix_hash=q[7:1]^q[9:3];
 endfunction
 reg [127:0] prefix_valid;
 (* ramstyle = "M10K, no_rw_check" *) reg [31:0] prefix[0:127];
 reg [31:0] prefix_word;
 reg [7:0] pre_index; // 0=idle word, 1..128=sample table rows
 wire [6:0] table_row=pre_index[6:0]-7'd1;
 reg [7:0] table_lookup_index;
 always @(posedge clk_sys)begin
  table_word<=sample_table[ready?sample_table_index:table_row];
  table_lookup_index<=pre_index;
 end
 wire pre_valid=(pre_index==0)||(!table_word[35] && table_word[35:18]<table_word[17:0]);
 wire [15:0] pre_q=pre_index==0?16'd0:table_word[34:19];
 reg [1:0] fetch_slot; reg fetch_next;
 wire [17:0] va[0:3];
 assign va[0]=voice_addr0;assign va[1]=voice_addr1;assign va[2]=voice_addr2;assign va[3]=voice_addr3;
 reg [15:0] tag_a[0:3],tag_b[0:3],data_a[0:3],data_b[0:3];
 reg [3:0] valid_a,valid_b;
 wire [15:0] current_q=va[fetch_slot][16:1];
 wire [15:0] wanted_q=current_q+{15'd0,fetch_next};
 wire resident=(valid_a[fetch_slot]&&tag_a[fetch_slot]==wanted_q)||(valid_b[fetch_slot]&&tag_b[fetch_slot]==wanted_q);
 wire wanted_valid=!va[fetch_slot][17]&&(!fetch_next||current_q!=16'hffff);
 reg reading_prefix;
 reg [15:0] request_q;
 reg [1:0] request_slot;
 wire start_pre=state==IDLE&&level==0&&rom_ready&&words_written==17'd65536&&!ready&&!error&&pre_index<=128&&table_lookup_index==pre_index;
 wire start_fetch=state==IDLE&&level==0&&ready&&!error&&wanted_valid&&!resident;
 wire [6:0] response_hash=prefix_hash(request_q);
 // Upload, SRAM transport, boot-time start-word prefetch and runtime read-ahead.
 always @(posedge clk_sys) begin
  if(reset)begin
   state<=IDLE;count<=0;wr_ptr<=0;rd_ptr<=0;words_written<=0;
   sram_a<=0;write_data<=0;ready<=0;busy<=0;error<=0;original_words_loaded<=0;
   header_word0<=0;header_word1<=0;prefix_valid<=0;pre_index<=0;
   fetch_slot<=0;fetch_next<=0;valid_a<=0;valid_b<=0;
   reading_prefix<=0;request_q<=0;request_slot<=0;
  end else begin
   if(do_write)begin
    busy<=1;
    if(!accept)error<=1;
    else begin
     fifo[wr_ptr[5:0]]<=upload_data;wr_ptr<=wr_ptr+1'b1;
     original_words_loaded<=original_words_loaded+1'b1;
     if(capture_index<512)case(capture_index[1:0])
      0:header_word0<=upload_data;
      1:header_word1<=upload_data;
      2:sample_table[capture_index[8:2]]<={header_word0[9:0],header_word1[15:8],header_word1[1:0],upload_data};
      default:;
     endcase
    end
   end
   if(rom_ready&&original_words_loaded!=65536)error<=1;
   // Snapshot/Jukebox transport is not exported by the Pocket wrapper.
   if(context_restore&&!context_reset)begin valid_a<=0;valid_b<=0;end
   case(state)
    IDLE:begin
     if(take_write)begin
      write_data<=fifo[rd_ptr[5:0]];rd_ptr<=rd_ptr+1'b1;
      sram_a<={1'b0,words_written[15:0]};state<=WSET;
     end else if(start_pre)begin
      if(pre_valid)begin request_q<=pre_q;sram_a<={1'b0,physical(pre_q)};reading_prefix<=1;count<=0;state<=READ;end
      else pre_index<=pre_index+1'b1;
     end else if(rom_ready&&words_written==17'd65536&&pre_index==129&&!error)begin
      busy<=0;
      if(rom_crc_observed==32'hae7a6b8b)ready<=1;
      else begin ready<=0;error<=1;end
     end
     if(ready&&!take_write)begin
      if(start_fetch)begin
       request_q<=wanted_q;request_slot<=fetch_slot;sram_a<={1'b0,physical(wanted_q)};
       reading_prefix<=0;count<=0;state<=READ;
      end
      fetch_next<=!fetch_next;
      if(fetch_next)fetch_slot<=fetch_slot+1'b1;
     end
    end
    WSET:begin state<=WRITE;count<=0;end
    WRITE:if(count==3)state<=WHOLD;else count<=count+1'b1;
    WHOLD:begin words_written<=words_written+1'b1;state<=IDLE;end
    READ:if(count==4)begin
     state<=IDLE;
     if(reading_prefix)begin
      if(prefix_valid[response_hash]&&prefix_word[31:16]!=request_q)error<=1;
      else begin prefix[response_hash]<={request_q,sram_dq};prefix_valid[response_hash]<=1;end
      pre_index<=pre_index+1'b1;
     end else if(valid_a[request_slot]&&tag_a[request_slot]==va[request_slot][16:1])begin
      tag_b[request_slot]<=request_q;data_b[request_slot]<=sram_dq;valid_b[request_slot]<=1;
     end else begin
      tag_a[request_slot]<=request_q;data_a[request_slot]<=sram_dq;valid_a[request_slot]<=1;
     end
    end else count<=count+1'b1;
    default:state<=IDLE;
   endcase
   if(error)begin ready<=0;busy<=0;end
  end
 end
 // Preserve the upstream round-robin tag/data pipeline on cache hits.
 reg [1:0] read_slot=0,slot_q=0;
 reg [17:0] addr_q=0;
 reg [15:0] alternate_word_q;
 reg alternate_hit_q=0,prefix_valid_q=0;
 wire prefix_hit_q=prefix_valid_q&&prefix_word[31:16]==addr_q[16:1];
 wire hit_q=addr_q[17]||prefix_hit_q||alternate_hit_q;
 wire [15:0] word_q=addr_q[17]?16'd0:prefix_hit_q?prefix_word[15:0]:alternate_word_q;
 wire [17:0] requested_addr=va[read_slot];
 wire [15:0] q=requested_addr[16:1];
 wire [6:0] h=prefix_hash(q);
 wire lookup_en=!context_capture&&!context_restore&&(toki_step_en||reset||!ready);
 wire [6:0] prefix_addr=(!ready&&state==READ&&reading_prefix)?response_hash:h;
 always @(posedge clk_sys)if(lookup_en)prefix_word<=prefix[prefix_addr];
 wire a_hit=valid_a[read_slot]&&tag_a[read_slot]==q;
 wire b_hit=valid_b[read_slot]&&tag_b[read_slot]==q;
 reg [17:0] voice_tag[0:3];
 reg [7:0] voice_data[0:3];
 reg [3:0] tag_valid=0;
 assign voice_data0=voice_data[0];assign voice_data1=voice_data[1];assign voice_data2=voice_data[2];assign voice_data3=voice_data[3];
 genvar v;
 generate for(v=0;v<4;v=v+1)begin:valid_out
  assign voice_data_valid[v]=tag_valid[v]&&voice_tag[v]==va[v];
 end endgenerate
 integer i;
 always @(posedge clk_sys)begin
  if(lookup_en)begin
   read_slot<=read_slot+1'b1;slot_q<=read_slot;addr_q<=requested_addr;
   prefix_valid_q<=prefix_valid[h];
   alternate_hit_q<=a_hit||b_hit;
   alternate_word_q<=a_hit?data_a[read_slot]:data_b[read_slot];
  end
  if(reset||context_restore)begin
   tag_valid<=0;
   for(i=0;i<4;i=i+1)begin voice_tag[i]<=0;voice_data[i]<=0;end
  end else if(ready&&toki_step_en&&!context_capture&&hit_q)begin
   voice_tag[slot_q]<=addr_q;tag_valid[slot_q]<=1;
   voice_data[slot_q]<=addr_q[0]?word_q[7:0]:word_q[15:8];
  end
 end
 toki_sound_rom_crc_probe_ctx #(.WORDS(65536),.EXPECTED_CRC(32'hae7a6b8b)) diagnostic_crc(
 .context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),
 .clk(clk_sys),.reset(reset),.accept_word(accept),.ready(ready),.data(upload_data),
 .passed(rom_crc_pass),.failed(rom_crc_fail),.observed_crc(rom_crc_observed),.count());
endmodule
