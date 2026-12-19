// Byte-serial shared CRC32 (IEEE reflected) stream and actual readback verifier.
// P033: full stream CRC plus eight exact physical line samples. No post-load full scan.
// All payload is retired before verification; sample readback is bounded.
// All interfaces are in sys_clk; terminal rd_done is exactly one pulse.
module p025_asset_readback #(parameter bit RD_DATA_HELD=0) (
 input logic clk,rst,
 input logic stream_retire,
 input logic [31:0] stream_addr,stream_data,
 input logic header_bad,verify_req,header_ready,
 input logic [1:0] profile,input logic p2_si,
 input logic [31:0] session_expected_bytes,profile_size,profile_crc,
 output logic verify_valid,verify_ok,
 output logic rd_req,
 output logic [1:0] rd_bank,
 output logic [25:0] rd_addr,
 input logic rd_done,
 input logic [127:0] rd_data,
 output logic abort_busy,fault,
 output logic [31:0] expected_crc,observed_crc,written_bytes,readback_bytes,
 output wire [31:0] total_stream_bytes,
 output logic [7:0] fault_detail,
 output logic [1:0] id_total_match,id_crc_match,
 output logic id_readback_match
);
 wire [31:0] PAYLOAD=profile_size-32;

 logic [31:0] samples[0:31];
 logic [31:0] sample_q;
 logic [7:0] sampled;
 logic [2:0] sample_idx,capture_idx;
 logic [1:0] word_idx;
 logic capture;
 // Separate stream observation, sample decode and synchronous RAM write.
 // All write controls/data originate from a local registered stage.
 (* preserve *) logic sample_in_valid,sample_wr_valid;
 (* preserve *) logic [31:0] sample_in_addr,sample_in_data,sample_wr_data;
 (* preserve *) logic [4:0] sample_wr_addr;
 logic cmp_lo,cmp_hi;
 // P376: prepare comparisons every cycle; only COMPARE consumes them.
 always_ff @(posedge clk or posedge rst) begin
   if(rst)begin cmp_lo<=0;cmp_hi<=0;end
   else begin
     cmp_lo<=compare_sample_word[15:0]==sample_q[15:0];
     cmp_hi<=compare_sample_word[31:16]==sample_q[31:16];
   end
 end
 logic [31:0] sample_offset, sample_offset_q;
 // P494 experimental held header line predecode; valid header is stable.
 // sample_in_valid gates the next stage one clock after these regs update.
 // Only the final sample address is variable. All other cache lines are
 // fixed constants selected by four held header flags. Keep the same
 // registered observation stage and highest-index match priority.
 (* preserve *) logic [27:0] sample_last;
 (* preserve *) logic sample_third,sample_zero,sample_extended,sample_third_raw,sample_si_hot;

 // P639: physical sample addresses need only the accepted header epoch.
 // Predecode variable tail and size predicates at the existing capture stage.
 (* preserve *) logic [1:0] sample_profile;
 (* preserve *) logic sample_p2_si,sample_hot_layout;
 // Each slot is decoded from the accepted header at the existing
 // header epoch edge. Retain a one-hot copy of the sample index so
 // the active physical map sees a single parallel mask/reduction.
 logic [31:0] sample_slot [0:7];
 logic [7:0] sample_onehot;
 always_comb begin
   sample_offset=32'd0;
   for(int k=0;k<8;k++)sample_offset=sample_offset | (sample_slot[k] & {32{sample_onehot[k]}});
 end
 // Preserve held header epoch and the original final-address arithmetic.
 always_ff @(posedge clk) begin
   if(header_ready)begin
     sample_slot[0]<=32'd0;
     sample_slot[1]<=profile==3?32'h00080000:32'h0007fff0;
     sample_slot[2]<=profile==3?32'h01080000:32'h00080000;
     sample_slot[3]<=profile==3?32'h01a7fff0:profile==0?(profile_size>32'd46661664 ? 32'h02c7fff0:32'h0047fff0):32'h0087fff0;
     sample_slot[4]<=profile==3?32'h01a80000:(profile==2 && p2_si && profile_size==32'd73924640)?32'h0407fff0:profile==0?(profile_size>32'd46661664 ? 32'h02c80000:32'h00480000):32'h00880000;
     sample_slot[5]<=profile==3?32'h02a7fff0:profile==0?32'h0087fff0:32'h0107fff0;
     sample_slot[6]<=profile==3?32'h02a80000:profile==0?32'h00880000:32'h01080000;
     sample_slot[7]<=profile==3?32'h0507fff0:(profile==2&&!p2_si&&profile_size==32'd67633184)?32'h03c7fff0:PAYLOAD-16;
     sample_profile<=profile;sample_p2_si<=p2_si;
     sample_hot_layout<=profile_size==32'd50855968 || profile_size==32'd48758816 || profile_size==32'd57147424 || profile_size==32'd69730336 || profile_size==32'd73924640 || profile_size==32'd85458976;
     sample_last<=profile==3?28'h0508001:(profile==2&&!p2_si&&profile_size==32'd67633184)?28'h03c8001:profile_size[31:4]-28'd1;
     sample_third<=profile==3;sample_si_hot<=profile==2 && p2_si && profile_size==32'd73924640;
     sample_zero<=profile==0;
     sample_extended<=profile_size>32'd46661664;
     sample_third_raw<=profile_size==32'd84410400;
   end
 end
 always_comb begin
   capture=0;capture_idx=0;
   case(sample_in_addr[31:4])
     28'h0000002: begin capture=1;capture_idx=0;end
     28'h0008001: if(!sample_third)begin capture=1;capture_idx=1;end
     28'h0008002: begin capture=1;capture_idx=sample_third?3'd1:3'd2;end
     28'h0048001: if(sample_zero&&!sample_extended)begin capture=1;capture_idx=3;end
     28'h0048002: if(sample_zero&&!sample_extended)begin capture=1;capture_idx=4;end
     28'h0088001: if(!sample_third)begin capture=1;capture_idx=sample_zero?3'd5:3'd3;end
     28'h0088002: if(!sample_third&&!sample_si_hot)begin capture=1;capture_idx=sample_zero?3'd6:3'd4;end
     28'h0108001: if(!sample_third&&!sample_zero)begin capture=1;capture_idx=5;end
     28'h0108002: if(!sample_zero)begin capture=1;capture_idx=sample_third?3'd2:3'd6;end
     28'h01a8001: if(sample_third&&sample_third_raw)begin capture=1;capture_idx=3;end
     28'h01a8002: if(sample_third&&sample_third_raw)begin capture=1;capture_idx=4;end
     28'h02c8001: if(sample_zero&&sample_extended)begin capture=1;capture_idx=3;end
     28'h02c8002: if(sample_zero&&sample_extended)begin capture=1;capture_idx=4;end
     28'h02a8001: if(sample_third&&sample_third_raw)begin capture=1;capture_idx=5;end
     28'h02a8002: if(sample_third&&sample_third_raw)begin capture=1;capture_idx=6;end
     28'h0408001: if(sample_si_hot)begin capture=1;capture_idx=4;end
     default:begin end
   endcase
   // The old for-loop gave index 7 precedence on any alias.
   if(sample_in_addr[31:4]==sample_last)begin capture=1;capture_idx=7;end
 end
 wire [31:0] stream_le={stream_data[7:0],stream_data[15:8],stream_data[23:16],stream_data[31:24]};
 always_ff @(posedge clk or posedge rst) begin
   if(rst)begin sample_in_valid<=0;sample_wr_valid<=0;end
   else begin
     sample_in_valid<=stream_retire&&state==CAPTURE&&header_ready;
     sample_wr_valid<=sample_in_valid&&capture;
   end
 end
 always_ff @(posedge clk) begin
   if(stream_retire)begin sample_in_addr<=stream_addr;sample_in_data<=stream_le;end
   if(sample_in_valid)begin sample_wr_addr<={capture_idx,sample_in_addr[3:2]};sample_wr_data<=sample_in_data;end
   if(sample_wr_valid)samples[sample_wr_addr]<=sample_wr_data;
   sample_q<=samples[{sample_idx,word_idx}];
 end
 // P1055: readback completes exactly eight physical samples. The original
 // byte counter only increments by 16 on each successfully compared line.
 // Preserve every visible byte count and failure check with four count bits.
 logic [3:0] completed_samples;
 assign readback_bytes={24'd0,completed_samples,4'd0};
 `ifdef SIMULATION
 always @(posedge clk) if(!rst && completed_samples>4'd8)
   $fatal(1,"P1055 verifier completed-sample bound violated");
 `endif
 logic map_valid,on_sd;
 wire map_valid_d,on_sd_d;
 wire [1:0] rd_bank_d;
 wire [25:0] rd_addr_d;
 // Predecode offset during prior sample comparison. Only capture map on
 // existing edges that can enter READ_WORD; hold through every active request.
 always_ff @(posedge clk) begin
   sample_offset_q<=sample_offset;
   if(state==CHECK_SAMPLES || (state==COMPARE && word_idx==3 && sample_idx!=7)) begin
     map_valid<=map_valid_d;on_sd<=on_sd_d;rd_bank<=rd_bank_d;rd_addr<=rd_addr_d;
   end
 end
 typedef enum logic [3:0] {CAPTURE,CHECK_META,CHECK_CRC,CHECK_SAMPLES,READ_WORD,FETCH,CHECK_WORD,COMPARE,FINAL_CHECK,REPORT,WAIT_DROP,ABORT_DRAIN} state_t;
 state_t state;
 logic [31:0] crc,stream_bytes;
 // Unreset held CRC snapshot with an exact resettable presence tag.
 // Avoid a second reset/clear/conditional-load cone on all 32 CRC bits.
 logic [31:0] expected_crc_hold;
 logic expected_crc_valid;
 wire crc_snapshot=(state==CAPTURE)&&verify_req&&!stream_retire&&remaining==0&&!sample_in_valid&&!sample_wr_valid;
 always_ff @(posedge clk) if(!rst&&crc_snapshot)expected_crc_hold<=~crc;
 assign expected_crc=expected_crc_valid?expected_crc_hold:32'd0;
 // P521 experiment: isolate stream CRC 32-bit shifting from readback 128-bit shifting.
 logic [31:0] crc_shift_data;
 logic [127:0] readback_shift_data;
 logic [31:0] held_sample_word;
 wire [31:0] compare_sample_word=RD_DATA_HELD?held_sample_word:readback_shift_data[31:0];
 // Native owner's game_dout is held until the next admitted completion.
 // FETCH is already a dedicated cycle. Register the selected word here,
 // ahead of CHECK_WORD's compare, rather than adding a mux to the compare cone.
 generate if(RD_DATA_HELD) begin : held_readback
   always_ff @(posedge clk) if(state==FETCH) held_sample_word<=rd_data[32*word_idx+:32];
 end endgenerate
 logic [4:0] remaining;
 logic pass_l;
 // First failing stage, with physical sample and word indices for mismatch.
 task automatic reject(input logic [2:0] why);
   begin
     fault<=1;
     if(!fault)fault_detail<={why,sample_idx,word_idx};
   end
 endtask
 function automatic logic [31:0] crc8(input logic [31:0] c,input logic [7:0] b);
   logic [7:0] t;
   t=c[7:0]^b;
   crc8[0]=t[2] ^ c[8];
   crc8[1]=t[0] ^ t[3] ^ c[9];
   crc8[2]=t[0] ^ t[1] ^ t[4] ^ c[10];
   crc8[3]=t[1] ^ t[2] ^ t[5] ^ c[11];
   crc8[4]=t[0] ^ t[2] ^ t[3] ^ t[6] ^ c[12];
   crc8[5]=t[1] ^ t[3] ^ t[4] ^ t[7] ^ c[13];
   crc8[6]=t[4] ^ t[5] ^ c[14];
   crc8[7]=t[0] ^ t[5] ^ t[6] ^ c[15];
   crc8[8]=t[1] ^ t[6] ^ t[7] ^ c[16];
   crc8[9]=t[7] ^ c[17];
   crc8[10]=t[2] ^ c[18];
   crc8[11]=t[3] ^ c[19];
   crc8[12]=t[0] ^ t[4] ^ c[20];
   crc8[13]=t[0] ^ t[1] ^ t[5] ^ c[21];
   crc8[14]=t[1] ^ t[2] ^ t[6] ^ c[22];
   crc8[15]=t[2] ^ t[3] ^ t[7] ^ c[23];
   crc8[16]=t[0] ^ t[2] ^ t[3] ^ t[4] ^ c[24];
   crc8[17]=t[0] ^ t[1] ^ t[3] ^ t[4] ^ t[5] ^ c[25];
   crc8[18]=t[0] ^ t[1] ^ t[2] ^ t[4] ^ t[5] ^ t[6] ^ c[26];
   crc8[19]=t[1] ^ t[2] ^ t[3] ^ t[5] ^ t[6] ^ t[7] ^ c[27];
   crc8[20]=t[3] ^ t[4] ^ t[6] ^ t[7] ^ c[28];
   crc8[21]=t[2] ^ t[4] ^ t[5] ^ t[7] ^ c[29];
   crc8[22]=t[2] ^ t[3] ^ t[5] ^ t[6] ^ c[30];
   crc8[23]=t[3] ^ t[4] ^ t[6] ^ t[7] ^ c[31];
   crc8[24]=t[0] ^ t[2] ^ t[4] ^ t[5] ^ t[7];
   crc8[25]=t[0] ^ t[1] ^ t[2] ^ t[3] ^ t[5] ^ t[6];
   crc8[26]=t[0] ^ t[1] ^ t[2] ^ t[3] ^ t[4] ^ t[6] ^ t[7];
   crc8[27]=t[1] ^ t[3] ^ t[4] ^ t[5] ^ t[7];
   crc8[28]=t[0] ^ t[4] ^ t[5] ^ t[6];
   crc8[29]=t[0] ^ t[1] ^ t[5] ^ t[6] ^ t[7];
   crc8[30]=t[0] ^ t[1] ^ t[6] ^ t[7];
   crc8[31]=t[1] ^ t[7];
 endfunction
 wire [31:0] next_crc=crc8(crc,crc_shift_data[7:0]);
 assign total_stream_bytes=stream_bytes;
 assign written_bytes=(stream_bytes>=32)?stream_bytes-32:0;
 assign rd_req=((state==READ_WORD)||(state==ABORT_DRAIN))&&map_valid&&!on_sd;
 // Independent physical map: not the writer's virtual translation.
 p517_readback_map map(.profile(sample_profile),.p2_si(sample_p2_si),.hot_layout(sample_hot_layout),.offset(sample_offset_q),.valid(map_valid_d),.on_sd(on_sd_d),.bank(rd_bank_d),.paddr(rd_addr_d),.sd_file_offset());
 assign abort_busy=(state==ABORT_DRAIN)||(state==READ_WORD&&!verify_req);
 assign verify_valid=(state==REPORT)&&verify_req;
 assign verify_ok=verify_valid&&pass_l&&!fault&&!header_bad&&!rd_done&&!stream_retire&&header_ready;
 always_ff @(posedge clk or posedge rst) begin
   if(rst) begin
     state<=CAPTURE;crc<=32'hffffffff;stream_bytes<=0;id_total_match<=0;id_crc_match<=0;id_readback_match<=0;crc_shift_data<=0;if(!RD_DATA_HELD)readback_shift_data<=0;remaining<=0;
     expected_crc_valid<=0;observed_crc<=0;completed_samples<=0;fault<=0;sampled<=0;sample_idx<=0;sample_onehot<=8'h01;word_idx<=0;fault_detail<=0;pass_l<=0;
   end else begin
     // An unsolicited read completion or unexpected write while verifying is
     // a protocol error. Legitimately canceled READ_WORD drains in-flight first.
     if(rd_done&&!rd_req)reject(3'd1);
     if(stream_retire&&state!=CAPTURE)reject(3'd1);
     case(state)
       CAPTURE: begin
         // A sample is present only after its final staged RAM write.
         if(sample_wr_valid&&sample_wr_addr[1:0]==3)sampled[sample_wr_addr[4:2]]<=1;
         if(remaining!=0)begin
           crc<=next_crc;crc_shift_data<={8'b0,crc_shift_data[31:8]};remaining<=remaining-1'b1;
         end
         if(stream_retire)begin
           if(stream_addr==0&&remaining==0)begin
             // Start of an ordered loader session; wipes prior CRC only after
             // any aborted read has completed and a new header is retired.
             stream_bytes<=4;id_total_match<=0;id_crc_match<=0;id_readback_match<=0;crc<=32'hffffffff;expected_crc_valid<=0;observed_crc<=0;
             crc_shift_data<=stream_le;remaining<=4;
             completed_samples<=0;fault<=rd_done;sampled<=0;fault_detail<=rd_done?8'h20:8'h00;pass_l<=0;
           end else if(stream_addr!=stream_bytes || stream_addr==0 || stream_bytes>=session_expected_bytes ||
                       remaining>1 || stream_addr[1:0]!=0)reject(3'd1);
           else begin
             stream_bytes<=stream_bytes+4;
             id_total_match<={stream_bytes==32'd85458972,stream_bytes==32'd84410396};
             begin
               crc_shift_data<=stream_le;
               remaining<=4;
             end
           end
         end
         // Last input word CRC may still be processing when P003 enters VERIFY.
         if(crc_snapshot)begin
           expected_crc_valid<=1;id_crc_match<={(~crc)==32'h8ded50bf,(~crc)==32'h882a5183};observed_crc<=0;completed_samples<=0;id_readback_match<=0;sample_idx<=0;sample_onehot<=8'h01;word_idx<=0;
           pass_l<=0;state<=CHECK_META;
         end
       end
       CHECK_META: begin
         if(!verify_req)begin reject(3'd7);state<=CAPTURE;end
         else if(fault||rd_done||stream_retire)begin reject(3'd1);state<=REPORT;end
         else if(header_bad||!header_ready||profile_size!=session_expected_bytes||profile_size<48||profile_size[3:0]!=0||stream_bytes!=profile_size||(profile==3&&profile_size!=32'd84410400))begin reject(3'd2);state<=REPORT;end
         else state<=CHECK_CRC;
       end
       CHECK_CRC: begin
         if(!verify_req)begin reject(3'd7);state<=CAPTURE;end
         else if(expected_crc!=profile_crc)begin reject(3'd3);state<=REPORT;end
         else state<=CHECK_SAMPLES;
       end
       CHECK_SAMPLES: begin
         if(!verify_req)begin reject(3'd7);state<=CAPTURE;end
         else if(sampled!=8'hff)begin reject(3'd4);state<=REPORT;end
         else if(fault||rd_done||stream_retire)begin reject(3'd1);state<=REPORT;end
         else state<=READ_WORD;
       end
       READ_WORD: begin
         if(!verify_req)begin
           reject(3'd7);
           if(rd_done||!map_valid||on_sd)state<=CAPTURE;else state<=ABORT_DRAIN;
         end else if(!map_valid||on_sd)begin reject(3'd5);state<=REPORT;end
         else if(rd_done)begin if(!RD_DATA_HELD)readback_shift_data<=rd_data;word_idx<=0;state<=FETCH;if(sample_idx!=7)sample_onehot<=sample_onehot<<1;end
       end
       FETCH:if(!verify_req)begin reject(3'd7);state<=CAPTURE;end else state<=CHECK_WORD;
       CHECK_WORD:begin
         if(!verify_req)begin reject(3'd7);state<=CAPTURE;end
         else begin
           state<=COMPARE;
         end
       end
       COMPARE:begin
         if(!verify_req)begin reject(3'd7);state<=CAPTURE;end
         else if(!cmp_lo||!cmp_hi)begin reject(3'd6);state<=REPORT;end
         else if(word_idx==3)begin
           completed_samples<=completed_samples+4'd1;id_readback_match<=completed_samples==4'd7;
           if(sample_idx==7)state<=FINAL_CHECK;
           else begin sample_idx<=sample_idx+1'b1;word_idx<=0;state<=READ_WORD;end
         end else begin word_idx<=word_idx+1'b1;if(!RD_DATA_HELD)readback_shift_data<=readback_shift_data>>32;state<=FETCH;end
       end
       FINAL_CHECK: begin
         if(!verify_req)begin reject(3'd7);state<=CAPTURE;end
         else begin
           if(fault||rd_done||stream_retire)reject(3'd1);
           else if(header_bad||!header_ready||completed_samples!=4'd8||written_bytes!=PAYLOAD||expected_crc!=profile_crc)reject(3'd7);
           else pass_l<=1;
           state<=REPORT;
         end
       end
       REPORT: begin
         if(!verify_req)state<=CAPTURE;else state<=WAIT_DROP;
       end
       WAIT_DROP: if(!verify_req)state<=CAPTURE;
       ABORT_DRAIN: if(rd_done)begin remaining<=0;state<=CAPTURE;end
       default: begin reject(3'd7);remaining<=0;state<=CAPTURE;end
     endcase
   end
 end
endmodule


