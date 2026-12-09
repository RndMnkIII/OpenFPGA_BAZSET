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
 output logic fb_req,fb_write,output logic [16:0] fb_addr,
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
 wire [23:0] sr0=s_set_forward?sf0:raw_s0;
 wire [23:0] sr1=s_set_forward?sf1:raw_s1;
 wire [23:0] sr2=s_set_forward?sf2:raw_s2;
 wire [23:0] vr0=v_set_forward?vf0:raw_v0;
 wire [23:0] vr1=v_set_forward?vf1:raw_v1;
 wire [23:0] vr2=v_set_forward?vf2:raw_v2;
 wire sbit=s_bit_forward?snz:raw_sb;
 wire vbit=v_bit_forward?vnz:raw_vb;
 logic [16:0] sa;logic [15:0] sd;logic [1:0] sm;logic sw;
 logic v_sample,v_forward;logic [15:0] v_bypass;
 typedef enum logic [1:0] {SCRUB,IDLE,LOOKUP,FALLBACK} st_t;
 st_t state;
 wire hit0=sr0[23]&&sr0[22:16]==sa[16:10];
 wire hit1=sr1[23]&&sr1[22:16]==sa[16:10];
 wire hit2=sr2[23]&&sr2[22:16]==sa[16:10];
 wire known=!sbit||hit0||hit1||hit2;
 wire [15:0] oldword=!sbit?16'b0:(hit0?sr0[15:0]:hit1?sr1[15:0]:sr2[15:0]);
 wire [15:0] merged={sm[1]?sd[15:8]:oldword[15:8],sm[0]?sd[7:0]:oldword[7:0]};
 wire free_way=!sr0[23]||!sr1[23]||!sr2[23];
 wire local_write=state==LOOKUP&&sw&&sm!=0&&known&&(merged==0||hit0||hit1||hit2||free_way);
 wire overflow_write=state==LOOKUP&&sw&&sm!=0&&(!known||(merged!=0&&!hit0&&!hit1&&!hit2&&!free_way));
 wire wants_fb=overflow_write||(state==LOOKUP&&!sw&&!known);
 wire external_commit=state==FALLBACK&&fb_done&&!fb_fault&&sw;
 wire do_commit=local_write||external_commit;
 wire [15:0] commit_data=local_write?merged:fb_result;
 wire accept=src_valid&&src_ready;
 // Single explicit write port per replicated array: scrub shares commit port.
 wire scrub_en=state==SCRUB;
 wire bit_we=scrub_en||do_commit;
 wire set_we=(scrub_en&&scrub[16:10]==0)||do_commit;
 wire [16:0] wr_addr=scrub_en?scrub:sa;
 wire wr_nz=!scrub_en&&commit_data!=0;
 wire [23:0] wr0=scrub_en?24'b0:nr0;
 wire [23:0] wr1=scrub_en?24'b0:nr1;
 wire [23:0] wr2=scrub_en?24'b0:nr2;
 p016_sparse_sdp #(.AW(17),.DW(1)) nz_s (clk,!rst&&bit_we,accept,wr_addr,src_addr,wr_nz,raw_sb);
 p016_sparse_sdp #(.AW(10),.DW(24)) way0_s (clk,!rst&&set_we,accept,wr_addr[9:0],src_addr[9:0],wr0,raw_s0);
 p016_sparse_sdp #(.AW(10),.DW(24)) way1_s (clk,!rst&&set_we,accept,wr_addr[9:0],src_addr[9:0],wr1,raw_s1);
 p016_sparse_sdp #(.AW(10),.DW(24)) way2_s (clk,!rst&&set_we,accept,wr_addr[9:0],src_addr[9:0],wr2,raw_s2);
 p016_sparse_sdp #(.AW(17),.DW(1)) nz_v (clk,!rst&&bit_we,1'b1,wr_addr,vid_addr,wr_nz,raw_vb);
 p016_sparse_sdp #(.AW(10),.DW(24)) way0_v (clk,!rst&&set_we,1'b1,wr_addr[9:0],vid_addr[9:0],wr0,raw_v0);
 p016_sparse_sdp #(.AW(10),.DW(24)) way1_v (clk,!rst&&set_we,1'b1,wr_addr[9:0],vid_addr[9:0],wr1,raw_v1);
 p016_sparse_sdp #(.AW(10),.DW(24)) way2_v (clk,!rst&&set_we,1'b1,wr_addr[9:0],vid_addr[9:0],wr2,raw_v2);
 assign initialized=state!=SCRUB;
 assign src_ready=!terminal_fault&&!rst&&(state==IDLE||(state==LOOKUP&&!wants_fb));
 assign fb_req=state==FALLBACK&&!rst&&!terminal_fault;
 assign fb_addr=sa;
 assign fb_write=sw;
 always_comb begin
  fb_mask=known&&sw?2'b11:sm;
  fb_data=known&&sw?merged:sd;
  nr0=sr0;nr1=sr1;nr2=sr2;
  if(commit_data==0)begin
   if(hit0)nr0=0;
   if(hit1)nr1=0;
   if(hit2)nr2=0;
  end else if(hit0||(!hit1&&!hit2&&!sr0[23]))nr0={1'b1,sa[16:10],commit_data};
  else if(hit1||(!hit2&&!sr1[23]))nr1={1'b1,sa[16:10],commit_data};
  else if(hit2||!sr2[23])nr2={1'b1,sa[16:10],commit_data};
 end
 always_comb begin
  vid_valid=0;vid_miss=0;vid_data=0;
  if(v_sample&&!terminal_fault&&!rst)begin
   if(v_forward)begin vid_valid=1;vid_data=v_bypass;end
   else if(!vbit)begin vid_valid=1;vid_data=0;end
   else if(vr0[23]&&vr0[22:16]==vid_result_addr[16:10])begin vid_valid=1;vid_data=vr0[15:0];end
   else if(vr1[23]&&vr1[22:16]==vid_result_addr[16:10])begin vid_valid=1;vid_data=vr1[15:0];end
   else if(vr2[23]&&vr2[22:16]==vid_result_addr[16:10])begin vid_valid=1;vid_data=vr2[15:0];end
   else vid_miss=1;
  end
 end
 always_ff @(posedge clk)begin
  // Dedicated synchronous read addresses plus explicit post-commit forwarding;
  // same-set reads never rely on vendor-specific mixed-port read-during-write.
  v_set_forward<=!rst&&do_commit&&vid_addr[9:0]==sa[9:0];
  v_bit_forward<=!rst&&do_commit&&vid_addr==sa;
  vf0<=nr0;vf1<=nr1;vf2<=nr2;vnz<=commit_data!=0;
  vid_result_addr<=vid_addr;
  if(accept)begin
   s_set_forward<=do_commit&&src_addr[9:0]==sa[9:0];
   s_bit_forward<=do_commit&&src_addr==sa;
   sf0<=nr0;sf1<=nr1;sf2<=nr2;snz<=commit_data!=0;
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
    IDLE:if(accept)state<=LOOKUP;
    LOOKUP:begin
     if(wants_fb)state<=FALLBACK;
     else begin
      src_done<=1;src_result<=sw?(sm==0?16'b0:merged):oldword;
      state<=accept?LOOKUP:IDLE;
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
