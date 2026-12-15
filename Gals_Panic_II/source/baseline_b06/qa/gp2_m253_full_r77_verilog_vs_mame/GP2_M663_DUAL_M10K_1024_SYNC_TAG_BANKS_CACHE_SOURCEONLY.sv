// M589 experimental private 1024x64bit true M10K synchronous read cache.
// Original GP2 CPU2 physical workRAM+BG15 read lines only.
// Non-speculative CPU2 write-through after actual SDRAM ACK; external owners
// invalidate immediately at grant. 8 byte banks permit original byte strobes.
// One SYS-cycle cache lookup pipeline; NO CPU clocks or SDRAM PHY changes.
module gp2_cpu2_mame_1024line_bramcache_m663 #(parameter SHARE_TAG_READ=0, parameter integer CACHE_REGION=0)(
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
localparam INDEX_BITS=10;
localparam LINES=1024;
// Region 0 retains the generic full physical tag. GP2 owner supplies
// only qualified physical addresses to the two specialized instances.
// Main: 8 workRAM tags, 4 palette tags, 1 CLUT tag = 13 distinct.
// Sub: 256 BG15 tags and 32 workRAM tags = 288 distinct.
// Keep full physical address for coherence/hazard/index checks.
localparam integer TAG_BITS=CACHE_REGION==1?4:CACHE_REGION==2?9:13;
function automatic [TAG_BITS-1:0] encode_tag(input [24:0] w);
 begin
  if(CACHE_REGION==1)
   encode_tag=TAG_BITS'(w[22]?{1'b0,w[14:12]}:{1'b1,w[15]?3'b100:{1'b0,w[13:12]}});
  else if(CACHE_REGION==2)encode_tag=TAG_BITS'({w[22],w[19:12]});
  else encode_tag=TAG_BITS'(w[24:12]);
 end
endfunction

wire[LINES-1:0]valid;
wire valid_sub,valid_ext,valid_nmi,valid_look;


// Generic independent ports remain available. The actual owner can
// select one RAM read port because a lookup is issued only when idle,
// while physical write ACK follows an already-registered owner grant.
wire [TAG_BITS-1:0] tag_own_q,tag_d;
wire tag_own_valid;
reg [9:0] sub_ix_q=0;
wire[9:0]look_ix=lookup_word[11:2];
wire[9:0]fill_ix=fill_word[11:2];
wire[9:0]sub_ix=sub_write_word[11:2];
wire[9:0]ext_ix=other_write_word[11:2];
wire[9:0]nmi_ix=external_nmi_word[11:2];
reg lookup_d=0,tag_valid_d=0;
reg[11:0]lookup_low_d=0;
reg[TAG_BITS-1:0]lookup_tag_d=0;
// If any original physical owner writes this bank at the clock edge
// where we read a registered M10K tag, the returned data may already
// have become stale. Fail closed for that single lookup response.
// Invalidation false positives only cause a real SDRAM cache refill.
reg lookup_revoked_d=0;

// Real CPU2 physical SDRAM ACK must be held long enough for prior
// synchronous tag-write-side port to fetch same cache slot. If not,
// fail CLOSED by invalidating this slot after the physical ACK.
wire cache_accepted_write=sub_write_committed&&valid_sub&&
 tag_own_valid&&sub_ix_q==sub_ix&&tag_own_q==encode_tag(sub_write_word);
wire cache_unprefetched_write=sub_write_committed&&valid_sub&&
 !cache_accepted_write;
// M636 critical CycloneV combinational reduction: no FOURTH and FIFTH
// asynchronous 1024x13-bit tag mux/read port for other CPU and B13 NMI.
// Blindly invalidating the *index* is conservative for unrelated tags,
// never returns stale data and does not require SDRAM fake ACK.
wire cache_other_write=other_write_grant&&valid_ext;
wire cache_nmi_write=external_nmi_pending&&valid_nmi;
wire fill_hazard=(sub_write_committed&&fill_word[24:2]==sub_write_word[24:2])||
 (other_write_grant&&fill_word[24:2]==other_write_word[24:2])||
 (external_nmi_pending&&fill_word[24:2]==external_nmi_word[24:2]);
wire accepted_fill=fill_en&&!fill_hazard;
// SOURCE-ONLY TIMING PROTOTYPE: 32 independent 32-line valid banks.
 // Each bank has a local 5-bit dynamic write address and 5-bit bank decoder.
 // Priority exactly matches original: NMI > other > unprefetched > fill.
 // Decode the four low-address selectors ONCE for all 32 banks.

 localparam SHARE_VALID_READ=SHARE_TAG_READ && (CACHE_REGION!=1);
 wire [9:0] valid_read_ix=SHARE_VALID_READ?(lookup_req?look_ix:sub_ix):look_ix;
 wire valid_read;
 reg valid_prefetched=0;
 wire valid_read_set=accepted_fill&&fill_ix==valid_read_ix;
 wire valid_read_clear=(sub_write_committed&&!cache_accepted_write&&sub_ix==valid_read_ix)||
  (other_write_grant&&ext_ix==valid_read_ix)||(external_nmi_pending&&nmi_ix==valid_read_ix);
 always @(posedge clk)begin
  if(reset)valid_prefetched<=0;
  else valid_prefetched<=(valid_read|valid_read_set)&~(valid_read&valid_read_clear);
 end
 assign valid_look=valid_read;
 wire [63:0] valid_set_mask=64'd1<<fill_ix[5:0];
wire [63:0] valid_sub_mask=64'd1<<sub_ix[5:0];
wire [63:0] valid_ext_mask=64'd1<<ext_ix[5:0];
wire [63:0] valid_nmi_mask=64'd1<<nmi_ix[5:0];
wire [63:0] valid_read_mask=64'd1<<valid_read_ix[5:0];
wire [15:0] local_ext;
 assign valid_ext=local_ext[ext_ix[9:6]];
wire [15:0] local_nmi;
 assign valid_nmi=local_nmi[nmi_ix[9:6]];
wire [15:0] local_read;
 assign valid_read=local_read[valid_read_ix[9:6]];
wire [15:0] local_sub;
 assign valid_sub=SHARE_VALID_READ?valid_prefetched:local_sub[sub_ix[9:6]];
 genvar vb;
 generate for(vb=0;vb<16;vb=vb+1)begin:valid_banks
 reg [63:0] bank=0;
 assign valid[vb*64+:64]=bank;
 if(!SHARE_VALID_READ)begin: independent_sub_read
 assign local_sub[vb]=|(bank&valid_sub_mask);
 end else begin: unused_sub_read
 assign local_sub[vb]=1'b0;
 end
 assign local_ext[vb]=|(bank&valid_ext_mask);
 assign local_nmi[vb]=|(bank&valid_nmi_mask);
 assign local_read[vb]=|(bank&valid_read_mask);
 wire [63:0] sets=(accepted_fill&&fill_ix[9:6]==4'(vb))?valid_set_mask:64'd0;
 wire [63:0] clears_raw=
 ((sub_write_committed&&!cache_accepted_write&&sub_ix[9:6]==4'(vb))?valid_sub_mask:64'd0)|
 ((other_write_grant&&ext_ix[9:6]==4'(vb))?valid_ext_mask:64'd0)|
 ((external_nmi_pending&&nmi_ix[9:6]==4'(vb))?valid_nmi_mask:64'd0);
 always @(posedge clk)begin
 if(reset)bank<=0;else bank<=(bank|sets)&~(bank&clears_raw);
 end
 end endgenerate
wire[7:0]bytes_q[0:7];
genvar b;
generate for(b=0;b<8;b=b+1)begin: bank_bytes
 (* ramstyle="M10K" *) reg[7:0]ram[0:LINES-1];
 reg[7:0]q=0;
 // Original 68K 16bit write uses two byte lanes (BE[1] = high byte).
 wire write_this_bank=cache_accepted_write&&
 ((sub_write_word[1:0]==(b/2))&&sub_write_be[b%2]);
 wire[7:0]update_byte=(b%2)?sub_write_data[15:8]:sub_write_data[7:0];
 // Critical Quartus-17 resource fix: two independent indexed WRITE
 // expressions infer 8x8192 DFF/ALM instead of a true M10K. One combined
 // registered synchronous write port supports physical-fill OR post-ACK
 // CPU2 write-through, with unchanged fill-has-priority semantics.
 wire write_en=accepted_fill||write_this_bank;
 wire[9:0]write_addr=accepted_fill?fill_ix:sub_ix;
 wire[7:0]write_data=accepted_fill?fill_burst[b*8+:8]:update_byte;
 always @(posedge clk)begin
   if(lookup_req)q<=ram[look_ix]; // one truly synchronous M10K read
   if(write_en)ram[write_addr]<=write_data; // one M10K write port
 end
 assign bytes_q[b]=q;
end endgenerate
generate if(SHARE_TAG_READ)begin: shared_tag
 (* ramstyle="M10K" *) reg[TAG_BITS-1:0] tag_ram[0:LINES-1];
 reg[TAG_BITS-1:0] tag_q=0;
 reg write_prefetched=0;
 assign tag_d=tag_q;
 assign tag_own_q=tag_q;
 assign tag_own_valid=write_prefetched;
 always @(posedge clk)begin
  tag_q<=tag_ram[lookup_req?look_ix:sub_ix];
  sub_ix_q<=sub_ix;
  write_prefetched<=!reset&&!lookup_req;
  if(!reset&&accepted_fill)tag_ram[fill_ix]<=encode_tag(fill_word);
 end
end else begin: independent_tags
 (* ramstyle="M10K" *) reg[TAG_BITS-1:0] tag_lookup_ram[0:LINES-1];
 (* ramstyle="M10K" *) reg[TAG_BITS-1:0] tag_write_ram[0:LINES-1];
 reg[TAG_BITS-1:0] own_q=0,lookup_q=0;
 assign tag_d=lookup_q;assign tag_own_q=own_q;assign tag_own_valid=1'b1;
 always @(posedge clk)begin
  if(lookup_req)lookup_q<=tag_lookup_ram[look_ix];
  own_q<=tag_write_ram[sub_ix];
  sub_ix_q<=sub_ix;
  if(!reset&&accepted_fill)begin
   tag_lookup_ram[fill_ix]<=encode_tag(fill_word);
   tag_write_ram[fill_ix]<=encode_tag(fill_word);
  end
 end
end endgenerate
wire[63:0]lookup_burst={
 bytes_q[7],bytes_q[6],bytes_q[5],bytes_q[4],
 bytes_q[3],bytes_q[2],bytes_q[1],bytes_q[0]};
assign lookup_data=lookup_burst[{lookup_low_d[1:0],4'b0}+:16];
assign lookup_ready=lookup_d;
// Registered single tag read replaces another large asynchronous
// live-tag mux. R77 AS-epoch and immediate slot-collision masking
// ensure no changed original CPU AS/DTACK can claim stale RAM data.
assign lookup_hit=lookup_d&&tag_valid_d&&tag_d==lookup_tag_d&&
 !lookup_revoked_d &&
 !(other_write_grant&&other_write_word[11:2]==lookup_low_d[11:2]) &&
 !(external_nmi_pending&&external_nmi_word[11:2]==lookup_low_d[11:2]) &&
 !(sub_write_committed&&sub_write_word[11:2]==lookup_low_d[11:2]) &&
 !(fill_en&&fill_word[11:2]==lookup_low_d[11:2]);
always @(posedge clk)begin
 if(reset)begin
  lookup_d<=0;tag_valid_d<=0;lookup_low_d<=0;lookup_tag_d<=0;lookup_revoked_d<=0;
  hits<=0;fills<=0;invalidations<=0;write_throughs<=0;
 end else begin
  lookup_d<=lookup_req;
  if(lookup_req)begin
   lookup_low_d<=lookup_word[11:0];lookup_tag_d<=encode_tag(lookup_word);
   tag_valid_d<=valid_look;
   // This detects simultaneous invalidate/write at the EXACT clock
   // where synchronous read/tag pipeline is registered; later external
   // writes are masked combinationally until this lookup completes.
   lookup_revoked_d<=
    (other_write_grant&&other_write_word[11:2]==look_ix)||
    (external_nmi_pending&&external_nmi_word[11:2]==look_ix)||
    (sub_write_committed&&sub_write_word[11:2]==look_ix)||
    (fill_en&&fill_word[11:2]==look_ix);
  end
  if(lookup_hit)hits<=hits+1'b1;
  if(accepted_fill)begin
   fills<=fills+1'b1;
  end
  if(cache_accepted_write)write_throughs<=write_throughs+1'b1;
  // At a real PHY ACK the FPGA must not leave a stale line valid
  // if its tag read was unexpectedly too young. Conservative miss
  // is correct; forbidden stale 68000 data is never returned.
  if(cache_other_write||cache_nmi_write)
   invalidations<=invalidations+cache_other_write+cache_nmi_write;
 end
end
endmodule
