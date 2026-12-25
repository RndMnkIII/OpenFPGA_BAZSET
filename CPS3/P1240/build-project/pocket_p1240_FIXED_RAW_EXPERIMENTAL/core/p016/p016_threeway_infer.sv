// Derived from P014 sparse fast, three independent ways per copy (1024 sets).
// P014 isolated sparse palette: one local source completion/admission per clock.
// Replicated source/video read stores with coherent write and explicit NEW_DATA.
// Nonresident accesses require ordered backing completion (never silently zero).
module p014_threeway (
 input logic clk,rst,
 output logic initialized,terminal_fault,
 input logic src_valid,src_write,input logic [16:0] src_addr,
 input logic [15:0] src_data,input logic [1:0] src_mask,
 output logic src_ready,src_done,src_fault,output logic [15:0] src_result,
 input logic [16:0] vid_addr,output logic vid_valid,vid_miss,
 output logic [16:0] vid_result_addr,output logic [15:0] vid_data,
 output logic fb_req,fb_write,fb_old_zero,output logic [16:0] fb_addr,
 output logic [15:0] fb_data,output logic [1:0] fb_mask,
 input logic fb_done,fb_fault,input logic [15:0] fb_result
);
 // Pure synchronous RAMs and separate explicit read-during-write forwarding.
 logic [16:0] scrub;
 logic [23:0] nr0,nr1,nr2;
 logic [23:0] raw_s0,raw_s1,raw_s2,raw_v0,raw_v1,raw_v2;
 logic raw_sb,raw_vb;
 logic s_set_forward,s_bit_forward,v_set_forward,v_bit_forward;
 logic [23:0] sf0,sf1,sf2,vf0,vf1,vf2;
 logic snz,vnz;
 logic [23:0] sr0;
 logic [23:0] sr1;
 logic [23:0] sr2;
 wire [23:0] vr0=v_set_forward?vf0:raw_v0;
 wire [23:0] vr1=v_set_forward?vf1:raw_v1;
 wire [23:0] vr2=v_set_forward?vf2:raw_v2;
 logic sbit;
 wire vbit=v_bit_forward?vnz:raw_vb;
 logic [16:0] sa;logic [15:0] sd;logic [1:0] sm;logic sw;
 logic v_sample,v_forward;logic [15:0] v_bypass;
 typedef enum logic [2:0] {SCRUB,IDLE,CAPTURE,LOOKUP,FALLBACK} st_t;
 st_t state;
 logic hit0;
 wire capture_hit0=s_set_forward?(sf0[23]&&sf0[22:16]==sa[16:10]):(raw_s0[23]&&raw_s0[22:16]==sa[16:10]);
 logic hit1;
 wire capture_hit1=s_set_forward?(sf1[23]&&sf1[22:16]==sa[16:10]):(raw_s1[23]&&raw_s1[22:16]==sa[16:10]);
 logic hit2;
 wire capture_hit2=s_set_forward?(sf2[23]&&sf2[22:16]==sa[16:10]):(raw_s2[23]&&raw_s2[22:16]==sa[16:10]);
 wire known=!sbit||hit0||hit1||hit2;
 wire [15:0] oldword=!sbit?16'b0:(hit0?sr0[15:0]:hit1?sr1[15:0]:sr2[15:0]);
 wire [15:0] merged={sm[1]?sd[15:8]:oldword[15:8],sm[0]?sd[7:0]:oldword[7:0]};
 // P624: precompute nonzero of unaffected bytes during CAPTURE, alongside
 // tag matching. Eliminate selected-word mux + byte merge + reduction
 // from the hit-to-nonzero-RAM retirement path. No added state/cycle.
 logic cap_write_nz,cap_keep_nz0,cap_keep_nz1,cap_keep_nz2;
 wire [15:0] keep_mask={{8{!sm[1]}},{8{!sm[0]}}};
 wire [15:0] cap_word0=s_set_forward?sf0[15:0]:raw_s0[15:0];
 wire [15:0] cap_word1=s_set_forward?sf1[15:0]:raw_s1[15:0];
 wire [15:0] cap_word2=s_set_forward?sf2[15:0]:raw_s2[15:0];
 wire merged_nz=cap_write_nz||(sbit&&(hit0?cap_keep_nz0:hit1?cap_keep_nz1:cap_keep_nz2));
 wire free_way=!sr0[23]||!sr1[23]||!sr2[23];
 wire local_write=state==LOOKUP&&sw&&sm!=0&&known&&(!merged_nz||hit0||hit1||hit2||free_way);
 wire overflow_write=state==LOOKUP&&sw&&sm!=0&&(!known||(merged_nz&&!hit0&&!hit1&&!hit2&&!free_way));
 wire wants_fb=overflow_write||(state==LOOKUP&&!sw&&!known);
 wire external_commit=state==FALLBACK&&fb_done&&!fb_fault&&sw;
 wire do_commit=local_write||external_commit;
 wire [15:0] commit_data=local_write?merged:fb_result;
 wire commit_nz=local_write?merged_nz:(|fb_result);
 wire accept=src_valid&&src_ready;
 // All accepted requests read here; speculative unaccepted reads are discarded.
 // CAPTURE alone consumes the previous read, and still requires real accept.
 wire source_probe=(state==IDLE)||(state==LOOKUP);
 // Single explicit write port per replicated array: scrub shares commit port.
 wire scrub_en=state==SCRUB;
 wire bit_we=scrub_en||do_commit;
 wire set_we=(scrub_en&&scrub[16:10]==0)||do_commit;
 wire [16:0] wr_addr=scrub_en?scrub:sa;
 wire wr_nz=!scrub_en&&commit_nz;
 wire [23:0] wr0=scrub_en?24'b0:nr0;
 wire [23:0] wr1=scrub_en?24'b0:nr1;
 wire [23:0] wr2=scrub_en?24'b0:nr2;
 p016_sparse_sdp #(.AW(17),.DW(1)) nz_s (clk,!rst&&bit_we,source_probe,wr_addr,src_addr,wr_nz,raw_sb);
 // P1236 isolated packing: same write/read enable and address for all three ways.
 p016_sparse_sdp #(.AW(10),.DW(72)) ways_s (clk,!rst&&set_we,source_probe,wr_addr[9:0],src_addr[9:0],{wr2,wr1,wr0},{raw_s2,raw_s1,raw_s0});
 p016_sparse_sdp #(.AW(17),.DW(1)) nz_v (clk,!rst&&bit_we,1'b1,wr_addr,vid_addr,wr_nz,raw_vb);
 // P1236 isolated packing: same write/read enable and address for all three ways.
 p016_sparse_sdp #(.AW(10),.DW(72)) ways_v (clk,!rst&&set_we,1'b1,wr_addr[9:0],vid_addr[9:0],{wr2,wr1,wr0},{raw_v2,raw_v1,raw_v0});
 assign initialized=state!=SCRUB;
 assign src_ready=!terminal_fault&&!rst&&(state==IDLE||(state==LOOKUP&&!wants_fb));
 assign fb_req=state==FALLBACK&&!rst&&!terminal_fault;
 // This bit is qualified by fb_req at the wrapper. sbit is held from CAPTURE.
 assign fb_old_zero=fb_req&&sw&&!sbit;
 assign fb_addr=sa;
 assign fb_write=sw;
 always_comb begin
  fb_mask=known&&sw?2'b11:sm;
  fb_data=known&&sw?merged:sd;
  nr0=sr0;nr1=sr1;nr2=sr2;
  if(!commit_nz)begin
   if(hit0)nr0=0;
   if(hit1)nr1=0;
   if(hit2)nr2=0;
  end else if(hit0||(!hit1&&!hit2&&!sr0[23]))nr0={1'b1,sa[16:10],commit_data};
  else if(hit1||(!hit2&&!sr1[23]))nr1={1'b1,sa[16:10],commit_data};
  else if(hit2||!sr2[23])nr2={1'b1,sa[16:10],commit_data};
 end
 // P724: separate sample classification from the parallel priority data mux.
 // The valid and miss outputs partition the same active sample; the downstream
 // sample-valid OR no longer needs a priority mux through the nonzero RAM.
 wire v_active=v_sample&&!terminal_fault&&!rst;
 wire vh0=vr0[23]&&vr0[22:16]==vid_result_addr[16:10];
 wire vh1=vr1[23]&&vr1[22:16]==vid_result_addr[16:10];
 wire vh2=vr2[23]&&vr2[22:16]==vid_result_addr[16:10];
 wire v_need_miss=!v_forward&&vbit&&!(vh0||vh1||vh2);
 assign vid_valid=v_active&&!v_need_miss;
 assign vid_miss=v_active&&v_need_miss;
 wire v_pick0=vh0;
 wire v_pick1=!vh0&&vh1;
 wire v_pick2=!vh0&&!vh1&&vh2;
 wire [15:0] v_cache_data=({16{v_pick0}}&vr0[15:0])|
                         ({16{v_pick1}}&vr1[15:0])|
                         ({16{v_pick2}}&vr2[15:0]);
 // Late nonzero result gates the cache payload only once, rather than
 // steering a cascaded priority mux. Exact forwarding outranks the cache.
 assign vid_data=({16{v_active&&v_forward}}&v_bypass)|
                 ({16{v_active&&!v_forward&&vbit}}&v_cache_data);
 always_ff @(posedge clk)begin
  // Dedicated synchronous read addresses plus explicit post-commit forwarding;
  // same-set reads never rely on vendor-specific mixed-port read-during-write.
  v_set_forward<=!rst&&do_commit&&vid_addr[9:0]==sa[9:0];
  v_bit_forward<=!rst&&do_commit&&vid_addr==sa;
  vf0<=nr0;vf1<=nr1;vf2<=nr2;vnz<=commit_nz;
  vid_result_addr<=vid_addr;
  if(state==CAPTURE)begin
   // P609: tag compare runs in capture, not write-retirement; forwarding source is identical.
   hit0<=capture_hit0;hit1<=capture_hit1;hit2<=capture_hit2;
   cap_write_nz<=|(sd&~keep_mask);
   cap_keep_nz0<=|(cap_word0&keep_mask);
   cap_keep_nz1<=|(cap_word1&keep_mask);
   cap_keep_nz2<=|(cap_word2&keep_mask);
   sr0<=s_set_forward?sf0:raw_s0;
   sr1<=s_set_forward?sf1:raw_s1;
   sr2<=s_set_forward?sf2:raw_s2;
   sbit<=s_bit_forward?snz:raw_sb;
  end
  if(accept)begin
   s_set_forward<=do_commit&&src_addr[9:0]==sa[9:0];
   s_bit_forward<=do_commit&&src_addr==sa;
   sf0<=nr0;sf1<=nr1;sf2<=nr2;snz<=commit_nz;
   sa<=src_addr;sd<=src_data;sm<=src_mask;sw<=src_write;

  end
  if(rst)begin
   state<=SCRUB;scrub<=0;terminal_fault<=0;src_done<=0;src_fault<=0;src_result<=0;
   v_sample<=0;v_forward<=0;v_bypass<=0;
  end else begin
   src_done<=0;src_fault<=0;
   v_sample<=state!=SCRUB;
   v_forward<=do_commit&&vid_addr==sa;
   v_bypass<=commit_data;

   if(state==SCRUB)begin
    if(scrub==17'h1ffff)state<=IDLE;
    else scrub<=scrub+1'b1;
   end

   case(state)
    IDLE:if(accept)state<=CAPTURE;
    CAPTURE:state<=LOOKUP;
    LOOKUP:begin
     if(wants_fb)state<=FALLBACK;
     else begin
      src_done<=1;src_result<=sw?(sm==0?16'b0:merged):oldword;
      state<=accept?CAPTURE:IDLE;
     end
    end
    FALLBACK:if(fb_done)begin
     src_done<=1;src_fault<=fb_fault;src_result<=fb_result;
     if(fb_fault)terminal_fault<=1;
     state<=IDLE;
    end
    default:;
   endcase
  end
 end
endmodule

// P016 inference boundary: no reset, bypass, mux or asynchronous read in
// this module. RDW value is immaterial because all collisions are forwarded
// in the caller. The read enable preserves a pending source lookup.
module p016_sparse_sdp #(parameter AW=10,DW=24)(
 input wire clk,we,re,input wire [AW-1:0] wa,ra,
 input wire [DW-1:0] wd, output reg [DW-1:0] q
);
 (* ramstyle = "M10K, no_rw_check" *) reg [DW-1:0] mem [0:(1<<AW)-1];
 always @(posedge clk) if(we) mem[wa]<=wd;
 always @(posedge clk) if(re) q<=mem[ra];
endmodule
