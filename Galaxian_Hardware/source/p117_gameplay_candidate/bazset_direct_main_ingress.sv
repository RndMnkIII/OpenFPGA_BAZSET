// Isolated P062 direct-to-final-bank ingress proof of concept. No Quartus.
// Host writes one complete 32-bit word per clock. After seal, system checks CRCs
// from final memory before executing. Local GXHW geometry copied from P058 loader.
module bazset_direct_main_ingress(
 input wire hclk,sclk,hreset,sreset,
 input wire begin_load,seal,abort_load,input wire [31:0] expected_bytes,
 input wire word_valid,input wire [31:0] word_offset,word_data,
 output wire busy,loaded,error,output wire [31:0] captured_words,
 output wire execution_hold,output wire [7:0] controls,
 input wire [16:0] main_addr,input wire [15:0] gfx_addr,audio_addr,
 input wire [9:0] prom_addr, input wire [13:0] voice_addr,
 output wire [7:0] main_data,gfx_data,audio_data,prom_data,voice_data,
 input wire main_rd_en,voice_rd_en,input wire [14:0] graphics_row_addr,input wire [11:0] graphics_web_addr,output wire [7:0] graphics0,graphics1,graphics2,graphics_web,
 output reg loader_start,loader_finish,loader_abort,
 output wire byte_valid,output wire [7:0] byte_data,input wire byte_ready,finish_ready,loader_loaded,loader_failed
);
 localparam HI=0,HC=1,HT=2,HD=3,HE=4;
 localparam MAX_BYTES=82016;
 // Either reset invalidates both transaction domains; release separately synchronized.
 wire reset_request=hreset||sreset;
 (* async_reg="true" *) reg hr1,hr2,sr1,sr2;
 always @(posedge hclk or posedge reset_request)
  if(reset_request)begin hr1<=1;hr2<=1;end else begin hr1<=0;hr2<=hr1;end
 always @(posedge sclk or posedge reset_request)
  if(reset_request)begin sr1<=1;sr2<=1;end else begin sr1<=0;sr2<=sr1;end
 reg [2:0] hs;
 // Valid transactions are 64..196928 bytes, so 18-bit byte count and
 // 16-bit word count are exact; external inputs/outputs retain full widths.
 reg [17:0] limit;
 reg [15:0] captured_words_i;
 assign captured_words={16'd0,captured_words_i};
 reg req,ack,ok,abort_pending;
 (* async_reg="true" *) reg ack_m,ack_s,ok_m,ok_s,req_m,req_s;
 // Compact immutable post-seal header mailbox; every discarded bit is validated at host capture.
 reg [7:0] header_profile,header_ctl,header_flags;
 reg [9:0] header_good;
 reg [31:0] hdr_crc[0:4];
 reg [31:0] hcrc;
 wire [31:0] header_word_be={word_data[7:0],word_data[15:8],word_data[23:16],word_data[31:24]};
 wire [31:0] hlen0=32'd65536;
 reg [2:0] hlen1_packed;
 wire [31:0] hlen1={17'd0,hlen1_packed,12'd0};
 wire [31:0] hlen2=32'd32,hlen3=32'd0,hlen4=32'd0;
 reg [10:0] htotal_packed;
 wire [31:0] htotal={1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,htotal_packed[10],htotal_packed[9],htotal_packed[8],htotal_packed[7],htotal_packed[6],htotal_packed[5],1'b0,1'b0,htotal_packed[4],htotal_packed[3],htotal_packed[2],htotal_packed[1],htotal_packed[0],1'b0,1'b0,1'b0,1'b0,1'b0};
 reg [31:0] hc;
 function [31:0] crc_byte(input [31:0] prev,input [7:0] b);
 reg [31:0] t;integer k;
 begin t=prev^{24'd0,b};for(k=0;k<8;k=k+1)t=t[0]?((t>>1)^32'hedb88320):(t>>1);crc_byte=t;end
 endfunction
 // Group equivalent geometry rows and fold fixed total into each geometry shape.
 wire small_gfx=header_profile==0&&(header_ctl==0||header_ctl==7||header_ctl==8||header_ctl==9||header_ctl==11||header_ctl==12||header_ctl==13||header_ctl==14||header_ctl==15||header_ctl==31);
 wire medium_gfx=(header_profile==0&&(header_ctl==24||header_ctl==25||header_ctl==32))||(header_profile==1&&(header_ctl==1||header_ctl==18||header_ctl==23));
 wire large_gfx=header_profile==1&&header_ctl==30;
 wire exact_geometry=header_flags==0&&((small_gfx&&hlen1==4096&&htotal==69728)||(medium_gfx&&hlen1==8192&&htotal==73824)||(large_gfx&&hlen1==16384&&htotal==82016));
 wire valid_hdr=exact_geometry&&(&header_good)&&hcrc==~hc;
 function [31:0] crc_word(input [31:0] prev,input [31:0] w);
 reg [31:0] c; integer k;
 begin c=prev; for(k=0;k<4;k=k+1)c=crc_byte(c,w[k*8+:8]);crc_word=c;end
 endfunction
 // Bundled crossing: host capture completed before all payload data and
 // remains stable until returned acknowledgement. Register once on request
 // acceptance after two system-clock synchronizer stages. All system-domain
 // descriptor uses below are from this copy, never raw host registers.
 (* preserve *) reg [148:0] sys_header_mailbox;
 wire sys_profile;
 wire [5:0] sys_ctl;
 wire [2:0] sys_hlen1_packed;
 wire [10:0] sys_htotal_packed;
 wire [31:0] sys_crc0,sys_crc1,sys_crc2,sys_hcrc;
 assign {sys_profile,sys_ctl,sys_hlen1_packed,sys_htotal_packed,
         sys_crc0,sys_crc1,sys_crc2,sys_hcrc}=sys_header_mailbox;
 wire [31:0] sys_hlen1={17'd0,sys_hlen1_packed,12'd0};
 wire [31:0] sys_htotal={14'd0,sys_htotal_packed[10:5],2'd0,sys_htotal_packed[4:0],5'd0};
 wire [31:0] lens[0:4];
 assign lens[0]=hlen0;
 assign lens[1]=sys_hlen1;
 assign lens[2]=hlen2;
 assign lens[3]=hlen3;
 assign lens[4]=hlen4;
 wire [31:0] crcs[0:4];
 genvar i;
 generate for(i=0;i<5;i=i+1)begin:CRCS
 assign crcs[i]=hdr_crc[i];
 end endgenerate
 wire empty_ok=(hlen0!=0||crcs[0]==0)&&(hlen1!=0||crcs[1]==0)&&
 (hlen2!=0||crcs[2]==0)&&(hlen3!=0||crcs[3]==0)&&(hlen4!=0||crcs[4]==0);
 wire geometry_ok=valid_hdr&&empty_ok&&htotal==limit&&!(hlen3!=0&&hlen4!=0);
 // physical regions preserve raw GXHW offsets; region 4 maps to upper main bank.
 // Only after header/geometry acceptance can region arithmetic affect a write.
 // For a valid payload offset, choose first matching region: every earlier
 // subtract is nonnegative; subtracts after the first match are immaterial.
 wire [17:0] offs18={captured_words_i,2'b00};
 wire [31:0] offs={14'd0,offs18};
 wire [17:0] p0=offs18-18'd64,p1=p0-hlen0[17:0],p2=p1-hlen1[17:0];
 wire [2:0] wr_region=p0<hlen0[17:0]?0:p1<hlen1[17:0]?1:p2<hlen2[17:0]?2:5;
 wire [17:0] wr_rel=wr_region==0?p0:wr_region==1?p1:p2;
 wire accepted=hs==HC&&word_valid&&!begin_load&&!abort_load&&!seal&&word_offset==offs&&offs<limit;
 // The live ROM window ends at 0x5fff (Sky Base). Every admitted builder
 // emits canonical zero bytes for the unused transport tail, even Victory C.
 wire main_pad=wr_region==0&&wr_rel>=18'h06000;
 wire wr_en=accepted&&offs>=64&&geometry_ok&&wr_region<3&&!hr2;
 assign busy=hs==HC||hs==HT;
 assign loaded=hs==HD&&!hr2;
 assign error=hs==HE;
 // Glitch-free, one-bit host hold assertion; no combinational bridge
 // command or multi-bit host-state decode drives system asynchronous reset.
 // Assertion at begin-load clock is at least 16 words before first RAM write.
 // Release on the very same successful acknowledgement edge as hs enters HD.
 reg host_hold;
 always @(posedge hclk)begin
   if(hr2)host_hold<=1;
   else if(hs==HT&&ack_s==req&&ok_s&&!abort_pending&&!abort_load&&!begin_load&&!word_valid&&!seal)host_hold<=0;
   else if(hs==HD&&!abort_load&&!begin_load&&!word_valid&&!seal)host_hold<=0;
   else host_hold<=1;
 end
 wire hold_async=hr2||sr2||host_hold;
 (* async_reg="true" *) reg hold_meta,hold_sync;
 always @(posedge sclk or posedge hold_async)begin
  if(hold_async)begin hold_meta<=1;hold_sync<=1;end
  else begin hold_meta<=0;hold_sync<=hold_meta;end
 end
 assign execution_hold=hold_sync;
 assign controls=header_ctl; // mailbox stable when execution_hold is released
 always @(posedge hclk)begin
  if(hr2)begin hs<=HI;limit<=0;captured_words_i<=0;req<=0;ack_m<=0;ack_s<=0;
    ok_m<=0;ok_s<=0;abort_pending<=0;hc<=32'hffffffff;end
  else begin
   ack_m<=ack;ack_s<=ack_m;ok_m<=ok;ok_s<=ok_m;
   if(hs==HT)begin
    if(abort_load||begin_load||word_valid||seal)abort_pending<=1;
    if(ack_s==req)hs<=ok_s&&!abort_pending&&!abort_load&&!begin_load&&!word_valid&&!seal?HD:HE;
   end else if(abort_load||(word_valid&&!accepted)||(seal&&hs!=HC)||(begin_load&&busy))hs<=HE;
   else if(begin_load)begin
    abort_pending<=0;
    if(expected_bytes!=69728&&expected_bytes!=73824&&expected_bytes!=82016)hs<=HE;
    else begin hs<=HC;limit<=expected_bytes[17:0];captured_words_i<=0;hc<=32'hffffffff;end
   end else if(hs==HC)begin
    if(accepted)begin
      if(offs<64)begin
        case(offs[5:2])
         4'd0:header_good[0]<=header_word_be==32'h47584857;
         4'd1:begin header_good[1]<=word_data[7:0]==8'd1;header_profile<=word_data[15:8];header_ctl<=word_data[23:16];header_flags<=word_data[31:24];end
         4'd2:header_good[2]<=header_word_be==32'd65536;
         4'd3:begin hlen1_packed<=header_word_be[14:12];header_good[3]<=(header_word_be&32'hffff8fff)==0;end
         4'd4:header_good[4]<=header_word_be==32'd32;
         4'd5:header_good[5]<=header_word_be==32'd0;
         4'd6:header_good[6]<=header_word_be==32'd0;
         4'd12:begin htotal_packed<={header_word_be[17],header_word_be[16],header_word_be[15],header_word_be[14],header_word_be[13],header_word_be[12],header_word_be[9],header_word_be[8],header_word_be[7],header_word_be[6],header_word_be[5]};header_good[7]<=(header_word_be&32'hfffc0c1f)==0;end
         4'd7:hdr_crc[0]<=header_word_be;
         4'd8:hdr_crc[1]<=header_word_be;
         4'd9:hdr_crc[2]<=header_word_be;
         4'd10:hdr_crc[3]<=header_word_be;
         4'd11:hdr_crc[4]<=header_word_be;
         4'd13:hcrc<=header_word_be;
         4'd14:header_good[8]<=word_data==0;
         4'd15:header_good[9]<=word_data==0;
        endcase
        if(offs<52)hc<=crc_word(hc,word_data);
      end else if(!geometry_ok||wr_region==5||(main_pad&&word_data!=0))hs<=HE;
      captured_words_i<=captured_words_i+16'd1;
    end
    if(seal)begin
      if(offs!=limit||word_valid||!geometry_ok)hs<=HE;
      else begin req<=~req;hs<=HT;end
    end
   end
  end
 end
 // Keep only reachable program ROM, two graphics planes, and 32-byte PROM.
 // Host and verifier still consume all 64KiB of the original GXHW transport.
 (* ramstyle="M10K" *) reg [31:0] main_lo[0:6143];
 (* ramstyle="M10K" *) reg [31:0] prom_ram[0:7];
 always @(posedge hclk) if(wr_en&&wr_region==0&&!main_pad)main_lo[wr_rel[14:2]]<=word_data;
 always @(posedge hclk) if(wr_en&&wr_region==2)prom_ram[wr_rel[4:2]]<=word_data;
 localparam SI=0,RSTART=1,RHDR=2,RNEXT=3,RISSUE=4,RLATCH=5,RBYTES=6,RWAIT=7,RDONE=8,SACK=9;
 reg [3:0] ss;reg [2:0] cur;reg [5:0] header_idx;reg [1:0] lane;reg [31:0] held;
 reg [16:0] idx;
 reg [31:0] lower_q,prom_raw_q;
 wire [31:0] gfx_q;
 wire checking=ss!=SI;
 wire [16:0] mra=checking?idx:main_addr;
 wire main_re=checking||main_rd_en;
 wire [9:0] pra=checking?idx[9:0]:prom_addr;
 reg main_valid_q,prom_valid_q;
 reg [1:0] ml,gl,pl;
 wire [31:0] main_q=main_valid_q?lower_q:32'd0;
 wire [31:0] prom_q=prom_valid_q?prom_raw_q:32'd0;
 always @(posedge sclk) begin
   if(main_re)begin main_valid_q<=mra<17'h06000;ml<=main_addr[1:0];end
   prom_valid_q<=pra<10'd32;
   gl<=gfx_addr[1:0];pl<=prom_addr[1:0];
 end
 always @(posedge sclk) if(main_re&&mra<17'h06000)lower_q<=main_lo[mra[14:2]];
 always @(posedge sclk) if(pra<10'd32)prom_raw_q<=prom_ram[pra[4:2]];
 wire [15:0] graphics_data;
 bazset_lean_gfx_sdp32_verify graphics_mem(
 .host_clk(hclk),.sys_clk(sclk),.hold(hs==HC),
 .host_gfx_bytes(hlen1[16:0]),.sys_gfx_bytes(sys_hlen1[16:0]),.raw_we(wr_en&&wr_region==1),
 .raw_addr(wr_rel[15:0]),.raw_word(word_data),.read_addr(graphics_row_addr),
 .read_data(graphics_data),.verify_mode(checking),.verify_raw_addr(idx[15:0]),.verify_raw_word(gfx_q));
 assign {graphics1,graphics0}=execution_hold?16'd0:graphics_data;
 assign graphics2=8'd0;
 assign graphics_web=8'd0;
 assign main_data=execution_hold?8'd0:main_q[ml*8+:8];
 assign gfx_data=execution_hold?8'd0:gfx_q[gl*8+:8];
 assign prom_data=execution_hold?8'd0:prom_q[pl*8+:8];
 assign audio_data=8'd0;
 assign voice_data=8'd0;
 wire [31:0] crc_q=cur==0?main_q:cur==1?gfx_q:cur==2?prom_q:32'd0;
 assign byte_valid=ss==RHDR||ss==RBYTES;
 // Only a validated header reaches RHDR; each removed field reconstructs
 // exactly its admitted wire-format value. Network order bytes first.
 reg [31:0] replay_word;
 always @* case(header_idx[5:2])
  0:replay_word=32'h47584857;
  1:replay_word={8'd1,7'd0,sys_profile,2'd0,sys_ctl,8'd0};
  2:replay_word=hlen0;
  3:replay_word=sys_hlen1;
  4:replay_word=hlen2;
  5:replay_word=hlen3;
  6:replay_word=hlen4;
  7:replay_word=sys_crc0;
  8:replay_word=sys_crc1;
  9:replay_word=sys_crc2;
  10:replay_word=32'd0;
  11:replay_word=32'd0;
  12:replay_word=sys_htotal;
  13:replay_word=sys_hcrc;
  default:replay_word=32'd0;
 endcase
 assign byte_data=ss==RHDR?replay_word[(3-header_idx[1:0])*8+:8]:held[lane*8+:8];
 always @(posedge sclk)begin
  loader_start<=0;loader_finish<=0;loader_abort<=0;
  if(sr2)begin req_m<=0;req_s<=0;ack<=0;ok<=0;ss<=SI;cur<=0;idx<=0;header_idx<=0;lane<=0;held<=0;end
  else begin
   req_m<=req;req_s<=req_m;
   if(ss!=SI&&ss!=RSTART&&ss!=SACK&&loader_failed)begin
     loader_abort<=1;ok<=0;ss<=SACK;
   end else case(ss)
    SI:if(req_s!=ack)begin sys_header_mailbox<={header_profile[0],header_ctl[5:0],hlen1_packed,htotal_packed,hdr_crc[0],hdr_crc[1],hdr_crc[2],hcrc};cur<=0;ok<=0;loader_start<=1;header_idx<=0;ss<=RSTART;end
    RSTART:ss<=RHDR;
    RHDR:if(byte_ready)begin
      if(header_idx==63)ss<=RNEXT;else header_idx<=header_idx+1;
    end
    RNEXT:begin idx<=0;lane<=0;
      if(cur==5)ss<=RWAIT;
      else if(lens[cur]==0)cur<=cur+1;
      else ss<=RISSUE;
    end
    RISSUE:ss<=RLATCH;
    RLATCH:begin held<=crc_q;ss<=RBYTES;end
    RBYTES:if(byte_ready)begin
      if(lane==3)begin lane<=0;
        if(idx+4==lens[cur])begin cur<=cur+1;ss<=RNEXT;end
        else begin idx<=idx+17'd4;ss<=RISSUE;end
      end else lane<=lane+1;
    end
    RWAIT:if(finish_ready)begin loader_finish<=1;ss<=RDONE;end
    RDONE:if(loader_loaded)begin ok<=1;ss<=SACK;end
    SACK:begin ack<=req_s;ss<=SI;end
    default:ss<=SI;
   endcase
  end
 end
endmodule


module bazset_lean_gfx_sdp32_verify(
 input wire host_clk,sys_clk,hold,input wire [16:0] host_gfx_bytes,sys_gfx_bytes,
 input wire raw_we,input wire [15:0] raw_addr,input wire [31:0] raw_word,
 input wire [14:0] read_addr, output wire [15:0] read_data,
 input wire verify_mode,input wire [15:0] verify_raw_addr,output wire [31:0] verify_raw_word
);
 (* ramstyle="M10K, no_rw_check" *) reg [31:0] bank0[0:2047],bank1[0:2047];
 wire [15:0] host_plane_bytes=host_gfx_bytes[16:1],sys_plane_bytes=sys_gfx_bytes[16:1];
 wire write_plane=raw_addr>=host_plane_bytes;
 wire [15:0] write_addr=write_plane?raw_addr-host_plane_bytes:raw_addr;
 wire we=hold&&raw_we&&{1'b0,raw_addr}<host_gfx_bytes&&raw_addr[1:0]==0;
 always @(posedge host_clk) begin
   if(we&&!write_plane)bank0[write_addr[12:2]]<=raw_word;
   if(we&&write_plane)bank1[write_addr[12:2]]<=raw_word;
 end
 wire verify_plane=verify_raw_addr>=sys_plane_bytes;
 wire [15:0] verify_addr=verify_plane?verify_raw_addr-sys_plane_bytes:verify_raw_addr;
 wire [14:0] ra=verify_mode?verify_addr[14:0]:read_addr;
 reg [31:0] q0,q1;
 reg [1:0] read_lane;
 reg valid,verify_valid_q,verify_plane_q;
 always @(posedge sys_clk)begin
   q0<=bank0[ra[12:2]];
   q1<=bank1[ra[12:2]];
   read_lane<=ra[1:0];
   valid<={1'b0,read_addr}<sys_plane_bytes;
   verify_valid_q<=verify_mode&&{1'b0,verify_raw_addr}<sys_gfx_bytes;
   verify_plane_q<=verify_plane;
 end
 assign read_data=valid?{q1[8*read_lane+:8],q0[8*read_lane+:8]}:16'd0;
 assign verify_raw_word=!verify_valid_q?32'hffffffff:verify_plane_q?q1:q0;
endmodule
