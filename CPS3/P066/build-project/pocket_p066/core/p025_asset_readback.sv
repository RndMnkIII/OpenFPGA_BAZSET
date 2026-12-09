// Byte-serial shared CRC32 (IEEE reflected) stream and actual readback verifier.
// P033: full stream CRC plus eight exact physical line samples. No post-load full scan.
// All payload is retired before verification; sample readback is bounded.
// All interfaces are in sys_clk; terminal rd_done is exactly one pulse.
module p025_asset_readback(
 input logic clk,rst,
 input logic stream_retire,
 input logic [31:0] stream_addr,stream_data,
 input logic header_bad,verify_req,header_ready,
 input logic [1:0] profile,
 input logic [31:0] session_expected_bytes,profile_size,profile_crc,
 output logic verify_valid,verify_ok,
 output logic rd_req,
 output logic [1:0] rd_bank,
 output logic [25:0] rd_addr,
 input logic rd_done,
 input logic [127:0] rd_data,
 output logic abort_busy,fault,
 output logic [31:0] expected_crc,observed_crc,written_bytes,readback_bytes,
 output logic [7:0] fault_detail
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
 logic [31:0] midpoint,prog_end,sample_offset;
 function automatic logic [31:0] offset_of(input logic [2:0] i);
   case(i)
     0:offset_of=0;
     1:offset_of=32'h0007fff0;
     2:offset_of=32'h00080000;
     3:offset_of=midpoint-16;
     4:offset_of=midpoint;
     5:offset_of=prog_end-16;
     6:offset_of=prog_end;
     7:offset_of=PAYLOAD-16;
   endcase
 endfunction
 assign prog_end=profile==0?32'h00880000:32'h01080000;
 assign midpoint=profile==0?32'h00480000:32'h00880000;
 assign sample_offset=offset_of(sample_idx);
 always_comb begin
   capture=0;capture_idx=0;
   for(int i=0;i<8;i++)begin
     if({4'b0,sample_in_addr[31:4]}==((offset_of(3'(i))+32)>>4))begin capture=1;capture_idx=3'(i);end
   end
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
 wire map_valid;
 typedef enum logic [3:0] {CAPTURE,CHECK_META,CHECK_CRC,CHECK_SAMPLES,READ_WORD,FETCH,CHECK_WORD,COMPARE,FINAL_CHECK,REPORT,WAIT_DROP,ABORT_DRAIN} state_t;
 state_t state;
 logic [31:0] crc,stream_bytes;
 logic [127:0] shift_data;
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
   logic [31:0] v;
   v=c^{24'b0,b};
   for(int i=0;i<8;i++)v=(v>>1)^((v[0])?32'hedb88320:32'b0);
   return v;
 endfunction
 wire [31:0] next_crc=crc8(crc,shift_data[7:0]);
 assign written_bytes=(stream_bytes>=32)?stream_bytes-32:0;
 assign rd_req=(state==READ_WORD)||(state==ABORT_DRAIN);
 // Independent physical map: not the writer's virtual translation.
 p025_readback_map map(.profile,.offset(sample_offset),.valid(map_valid),.bank(rd_bank),.paddr(rd_addr));
 assign abort_busy=(state==ABORT_DRAIN)||(state==READ_WORD&&!verify_req);
 assign verify_valid=(state==REPORT)&&verify_req;
 assign verify_ok=verify_valid&&pass_l&&!fault&&!header_bad&&!rd_done&&!stream_retire&&header_ready;
 always_ff @(posedge clk or posedge rst) begin
   if(rst) begin
     state<=CAPTURE;crc<=32'hffffffff;stream_bytes<=0;shift_data<=0;remaining<=0;
     expected_crc<=0;observed_crc<=0;readback_bytes<=0;fault<=0;sampled<=0;sample_idx<=0;word_idx<=0;fault_detail<=0;pass_l<=0;cmp_lo<=0;cmp_hi<=0;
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
           crc<=next_crc;shift_data<={8'b0,shift_data[127:8]};remaining<=remaining-1'b1;
         end
         if(stream_retire)begin
           if(stream_addr==0&&remaining==0)begin
             // Start of an ordered loader session; wipes prior CRC only after
             // any aborted read has completed and a new header is retired.
             stream_bytes<=4;crc<=32'hffffffff;expected_crc<=0;observed_crc<=0;
             shift_data<={96'b0,stream_data[7:0],stream_data[15:8],stream_data[23:16],stream_data[31:24]};remaining<=4;
             readback_bytes<=0;fault<=rd_done;sampled<=0;fault_detail<=rd_done?8'h20:8'h00;pass_l<=0;
           end else if(stream_addr!=stream_bytes || stream_addr==0 || stream_bytes>=session_expected_bytes ||
                       remaining>1 || stream_addr[1:0]!=0)reject(3'd1);
           else begin
             stream_bytes<=stream_bytes+4;
             begin
               shift_data<={96'b0,stream_data[7:0],stream_data[15:8],stream_data[23:16],stream_data[31:24]};
               remaining<=4;
             end
           end
         end
         // Last input word CRC may still be processing when P003 enters VERIFY.
         if(verify_req&&!stream_retire&&remaining==0&&!sample_in_valid&&!sample_wr_valid)begin
           expected_crc<=~crc;observed_crc<=0;readback_bytes<=0;sample_idx<=0;word_idx<=0;
           pass_l<=0;state<=CHECK_META;
         end
       end
       CHECK_META: begin
         if(!verify_req)begin reject(3'd7);state<=CAPTURE;end
         else if(fault||rd_done||stream_retire)begin reject(3'd1);state<=REPORT;end
         else if(header_bad||!header_ready||profile_size!=session_expected_bytes||profile_size<48||profile_size[3:0]!=0||stream_bytes!=profile_size)begin reject(3'd2);state<=REPORT;end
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
           if(rd_done)state<=CAPTURE;else state<=ABORT_DRAIN;
         end else if(!map_valid)begin reject(3'd5);state<=REPORT;end
         else if(rd_done)begin shift_data<=rd_data;word_idx<=0;state<=FETCH;end
       end
       FETCH:if(!verify_req)begin reject(3'd7);state<=CAPTURE;end else state<=CHECK_WORD;
       CHECK_WORD:begin
         if(!verify_req)begin reject(3'd7);state<=CAPTURE;end
         else begin
           cmp_lo<=shift_data[15:0]==sample_q[15:0];
           cmp_hi<=shift_data[31:16]==sample_q[31:16];
           state<=COMPARE;
         end
       end
       COMPARE:begin
         if(!verify_req)begin reject(3'd7);state<=CAPTURE;end
         else if(!cmp_lo||!cmp_hi)begin reject(3'd6);state<=REPORT;end
         else if(word_idx==3)begin
           readback_bytes<=readback_bytes+16;
           if(sample_idx==7)state<=FINAL_CHECK;
           else begin sample_idx<=sample_idx+1'b1;word_idx<=0;state<=READ_WORD;end
         end else begin word_idx<=word_idx+1'b1;shift_data<=shift_data>>32;state<=FETCH;end
       end
       FINAL_CHECK: begin
         if(!verify_req)begin reject(3'd7);state<=CAPTURE;end
         else begin
           if(fault||rd_done||stream_retire)reject(3'd1);
           else if(header_bad||!header_ready||readback_bytes!=128||written_bytes!=PAYLOAD||expected_crc!=profile_crc)reject(3'd7);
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


