// P001 alternative: tag and payload capacity unchanged. Three independent
// 1-bit dual-port RAM validity planes avoid 1024 FFs and asynchronous mux
// trees. Each plane clears for exactly one physical invalidation source.
// A line is valid iff ALL THREE flags were set by the same accepted fill.
// Reset sweeps the bit arrays; reads miss until the sweep finishes.
// This variant may conservatively miss; it must NEVER return stale data.
// Only select after owner/coherence and resource review. No Quartus claim.
module gp2_pocket_ram_cache_fused_p006 #(parameter SHARE_TAG_READ=0, parameter integer CACHE_REGION=0, parameter integer INDEX_BITS=10, parameter integer HASH_SHIFT=0, parameter MERGE_OWNER_CLEAR=0)(
 input wire clk,reset,
 input wire lookup_req,
 input wire[24:0]lookup_word,
 output wire lookup_ready,lookup_hit,
 output wire[15:0]lookup_data,
 input wire fill_en,input wire[24:0]fill_word,
 input wire[63:0]fill_burst,
 input wire sub_write_committed,input wire[24:0]sub_write_word,
 input wire[15:0]sub_write_data,input wire[1:0]sub_write_be,
 input wire other_write_grant,input wire[24:0]other_write_word,
 input wire external_nmi_pending,input wire[24:0]external_nmi_word,
 output reg[31:0]hits,fills,invalidations,write_throughs
);
localparam LINES=1<<INDEX_BITS;
// Region 0 retains the generic full physical tag. GP2 owner supplies
// only qualified physical addresses to the two specialized instances.
// Main: 8 workRAM tags, 4 palette tags, 1 CLUT tag = 13 distinct.
// Sub: 256 BG15 tags and 32 workRAM tags = 288 distinct.
// Keep full physical address for coherence/hazard/index checks.
localparam integer BASE_TAG_BITS=CACHE_REGION==1?4:CACHE_REGION==2?9:13;
localparam integer TAG_BITS=BASE_TAG_BITS+10-INDEX_BITS;
function automatic [BASE_TAG_BITS-1:0] encode_base_tag(input [24:0] w);
 begin
  if(CACHE_REGION==1)
   encode_base_tag=BASE_TAG_BITS'(w[22]?{1'b0,w[14:12]}:{1'b1,w[15]?3'b100:{1'b0,w[13:12]}});
  else if(CACHE_REGION==2)encode_base_tag=BASE_TAG_BITS'({w[22],w[19:12]});
  else encode_base_tag=BASE_TAG_BITS'(w[24:12]);
 end
endfunction
function automatic [TAG_BITS-1:0] encode_tag(input [24:0] w);
 begin
  if(INDEX_BITS==10) encode_tag=TAG_BITS'(encode_base_tag(w));
  else encode_tag=TAG_BITS'((TAG_BITS'(encode_base_tag(w))<<(10-INDEX_BITS)) | TAG_BITS'((32'(w)>> (INDEX_BITS+2)) & ((1<<(10-INDEX_BITS))-1)));
 end
endfunction


function automatic [INDEX_BITS-1:0] cache_index(input [24:0] w);
 reg [22:0] line;
 begin
 line=w[24:2];
 cache_index=INDEX_BITS'(line ^ ((HASH_SHIFT==0)?23'd0:(line>>HASH_SHIFT)));
 end
endfunction
wire [INDEX_BITS-1:0] look_ix=cache_index(lookup_word);
wire [INDEX_BITS-1:0] fill_ix=cache_index(fill_word);
wire [INDEX_BITS-1:0] sub_ix=cache_index(sub_write_word);
wire [INDEX_BITS-1:0] ext_ix=cache_index(other_write_word);
wire [INDEX_BITS-1:0] nmi_ix=cache_index(external_nmi_word);
// Main B25 owner grant (!busy&&!s_ack) and committed write (busy&&s_ack)
// cannot coexist. If any future owner violates this, clear all validity
// rather than dropping an invalidation. Sub remains fully independent.
wire owner_conflict=(sub_write_committed&&other_write_grant)||(fill_en&&(sub_write_committed||other_write_grant));
reg sweeping=1;
reg [INDEX_BITS-1:0] sweep_ix=0;
always @(posedge clk)begin
 if(reset||owner_conflict)begin sweeping<=1;sweep_ix<=0;end
 else if(sweeping)begin
  if(&sweep_ix)sweeping<=0;
  else sweep_ix<=sweep_ix+1'b1;
 end
end
wire operational=!reset&&!sweeping&&!owner_conflict;
reg [INDEX_BITS-1:0] sub_ix_q=0;
wire [TAG_BITS-1:0] tag_q,own_q;
wire own_prefetched;
wire own_tag_match=own_prefetched&&sub_ix_q==sub_ix&&own_q==encode_tag(sub_write_word);
// If a fill and write arrive together, fail closed on the own-write slot;
// the data arrays have one write address, never silently drop a write.
wire own_write=operational&&sub_write_committed&&own_tag_match&&!fill_en;
wire own_clear=operational&&sub_write_committed&&!own_write;
wire ext_clear=operational&&other_write_grant;
wire nmi_clear=operational&&external_nmi_pending;
wire fill_collision=(sub_write_committed&&sub_ix==fill_ix)||
 (other_write_grant&&ext_ix==fill_ix)||(external_nmi_pending&&nmi_ix==fill_ix);
wire accepted_fill=operational&&fill_en&&!lookup_req&&!fill_collision;
// P006 main only: owner fill and owner invalidation share a single write
// port because the actual serialized owner cannot issue both together.
// Independent NMI validity retains its own two-write-port plane.
wire [1:0] valid_q;
wire [INDEX_BITS-1:0] nmi_address_a=sweeping?sweep_ix:accepted_fill?fill_ix:look_ix;
wire nmi_write_a=!reset&&(sweeping||accepted_fill);
gp2_validity_plane_p008 #(.INDEX_BITS(INDEX_BITS)) nmi_plane(
 .clk(clk),.write_a(nmi_write_a),.read_a(!nmi_write_a&&!reset&&lookup_req),.data_a(!sweeping),
 .address_a(nmi_address_a),.clear_b(nmi_clear),.address_b(nmi_ix),.q(valid_q[1]));
(* ramstyle="M10K" *) reg [TAG_BITS:0] tags[0:LINES-1];
reg [TAG_BITS:0] q;
reg prefetched=0;
wire [INDEX_BITS-1:0] read_ix=lookup_req?look_ix:sub_ix;
wire tag_write=!reset&&(sweeping||accepted_fill||own_clear||ext_clear);
wire [INDEX_BITS-1:0] tag_write_ix=sweeping?sweep_ix:accepted_fill?fill_ix:own_clear?sub_ix:ext_ix;
wire [TAG_BITS:0] tag_write_data=accepted_fill?{1'b1,encode_tag(fill_word)}:{(TAG_BITS+1){1'b0}};
always @(posedge clk)begin
 q<=tags[read_ix];
 sub_ix_q<=sub_ix;
 prefetched<=operational&&!lookup_req&&!(tag_write&&tag_write_ix==read_ix);
 if(tag_write)tags[tag_write_ix]<=tag_write_data;
end
assign tag_q=q[TAG_BITS-1:0];
assign own_q=q[TAG_BITS-1:0];
assign own_prefetched=prefetched&&q[TAG_BITS];
assign valid_q[0]=q[TAG_BITS];
// This implementation intentionally supports ONLY the merged shared-tag main.
// Fail elaboration for any accidental use with different parameters.
generate if(!SHARE_TAG_READ||CACHE_REGION!=1||!MERGE_OWNER_CLEAR)begin: unsupported
 INVALID_P006_MAIN_CACHE_CONFIGURATION invalid_configuration();
end endgenerate
wire[15:0] pair_q[0:3];
genvar b;
generate for(b=0;b<4;b=b+1)begin: data_words
 (* ramstyle="M10K" *) reg [15:0] ram[0:LINES-1];
 reg[15:0] q;
 wire hit_write=own_write&&sub_write_word[1:0]==2'(b);
 wire [1:0] be=accepted_fill?2'b11:(hit_write?sub_write_be:2'b00);
 wire [INDEX_BITS-1:0] wa=accepted_fill?fill_ix:sub_ix;
 wire [15:0] wd=accepted_fill?fill_burst[b*16+:16]:sub_write_data;
 always @(posedge clk)begin
  if(lookup_req)q<=ram[look_ix];
  if(be[0])ram[wa][7:0]<=wd[7:0];
  if(be[1])ram[wa][15:8]<=wd[15:8];
 end
 assign pair_q[b]=q;
end endgenerate
reg lookup_d=0, lookup_allowed=0, revoked=0;
reg [1:0] lookup_low_d=0;
reg [INDEX_BITS-1:0] lookup_index_d=0;
reg [TAG_BITS-1:0] lookup_tag_d=0;
wire [63:0] burst={pair_q[3],pair_q[2],pair_q[1],pair_q[0]};
assign lookup_ready=lookup_d;
assign lookup_data=burst[{lookup_low_d,4'b0}+:16];
assign lookup_hit=operational&&lookup_d&&lookup_allowed&&(&valid_q)&&tag_q==lookup_tag_d&&!revoked&&
 !(other_write_grant&&ext_ix==lookup_index_d)&&
 !(external_nmi_pending&&nmi_ix==lookup_index_d)&&
 !(sub_write_committed&&sub_ix==lookup_index_d)&&
 !(fill_en&&fill_ix==lookup_index_d);
always @(posedge clk)begin
 if(reset)begin
  lookup_d<=0;lookup_allowed<=0;revoked<=0;
  lookup_low_d<=0;lookup_index_d<=0;lookup_tag_d<=0;
  hits<=0;fills<=0;invalidations<=0;write_throughs<=0;
 end else begin
  lookup_d<=lookup_req;
  if(lookup_req)begin
   lookup_allowed<=operational;
   lookup_low_d<=lookup_word[1:0];lookup_index_d<=look_ix;
   lookup_tag_d<=encode_tag(lookup_word);
   revoked<=(other_write_grant&&ext_ix==look_ix)||
    (external_nmi_pending&&nmi_ix==look_ix)||
    (sub_write_committed&&sub_ix==look_ix)||
    (fill_en&&fill_ix==look_ix);
  end
  if(lookup_hit)hits<=hits+1'b1;
  if(accepted_fill)fills<=fills+1'b1;
  // Event telemetry, not the old resident-only count. Native top leaves
  // these counters open. Never use these counters to infer actual hit rate.
  if(own_write)write_throughs<=write_throughs+1'b1;
  if(ext_clear||nmi_clear||own_clear)
   invalidations<=invalidations+32'(ext_clear)+32'(nmi_clear)+32'(own_clear);
 end
end
endmodule
