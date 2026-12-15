// B24 R30 Source only. Original FX68k physical RAM polling cache.
// B24 ORIGINAL-ROM CPU2 physical-write-ACK cache-coherence experiment.
// SPDX-License-Identifier: GPL-3.0-only
// GP2 test-only one-port WRAM + real decoded BG15/BG8, palette, sprite VRAM owner. Standalone test module, not connected
// to any production MiSTer RBF. Input selects from original GP2 MAME decoder.
// U1866: legacy 320x240 BG15 mirror was rendered obsolete by the
// original 4-plane 512x256 renderer. Default disable to avoid doubling
// SDRAM writes and holding CPU2 DTACK; opt-in reference supports native QA.
module gp2_cpu_video_mirrored_owner_b25_seven_private #(parameter LEGACY_BG15_MIRROR=0, parameter MAIN_CACHE_INDEX_BITS=10, parameter SUB_CACHE_INDEX_BITS=10, parameter MAIN_HASH_SHIFT=0, parameter SUB_HASH_SHIFT=0) (
 input wire clk48,reset,active,ioctl_download,
 input wire [23:1] main_addr,sub_addr,
 input wire [23:0] main_cs,
 input wire [4:0] main_aux_cs,
 input wire [6:0] sub_cs,
 input wire main_as_n,main_rw_n,main_uds_n,main_lds_n,
 input wire sub_as_n,sub_rw_n,sub_uds_n,sub_lds_n,
 input wire [15:0] main_data_out,sub_data_out,
 output wire [15:0] main_data_in,sub_data_in,
 output wire main_dtack_n,sub_dtack_n,
 // U806 private third original 0x0c MCU sub-RAM write owner. Four-phase ACK.
 input wire mcu_write_req,
 input wire [15:0] mcu_write_addr,mcu_write_data,
 output reg mcu_write_ack,
 // U838 MCU RAM2 read WORD and queue-length HIGH byte clear in addition to
 // previous MCU U799 3 write jobs. All requests synchronized in clk48 domain.
 input wire mcu_read_req,input wire[15:0]mcu_read_word_offset,
 output reg mcu_read_ack,output reg[15:0]mcu_read_data,
 // B24 fifth honest PISCES sub-RAM read owner: original SUB 100000..13FFFE
 // requires 17-bit (131072-word) offset. Existing MCU port is only 16-bit.
 input wire pisces_read_req,input wire[16:0]pisces_read_word_offset,
 output reg pisces_read_ack,output reg[15:0]pisces_read_data,
 // NEW private sixth client: original PISCES 256x224 bitmap 16bit writes.
 input wire bitmap_phys_req,bitmap_phys_we,
 input wire [25:1]bitmap_phys_addr,
 input wire [15:0]bitmap_phys_data,
 input wire [1:0]bitmap_phys_be,
 output reg bitmap_phys_ack,
 // 7th PRIVATE client: physically ordered, byte-lane-correct M461
 // MAIN descriptor writes, no fake gate ACK. B13 old interface remains one.
 input wire reply_phys_req,reply_phys_we,
 input wire[25:1]reply_phys_addr,
 input wire[15:0]reply_phys_data,
 input wire[1:0]reply_phys_be,
 output reg reply_phys_ack,
 output wire reply_phys_inflight,

 input wire mcu_clear_req,input wire[15:0]mcu_clear_word_offset,
 input wire[15:0]mcu_clear_wdata,input wire[1:0]mcu_clear_be,
 output reg mcu_clear_ack,
 // U855 fourth independent MCU_INIT physical client; MAIN source 0x1f00000
 // word READ, SUB destination 0x1f08000 word WRITE. NMI2 remains isolated.
 input wire init_main_read_req,input wire[15:0]init_main_read_word,
 output reg init_main_read_ack,output reg[15:0]init_main_read_data,
 input wire init_sub_write_req,input wire[15:0]init_sub_write_word,init_sub_write_data,
 output reg init_sub_write_ack,
 output wire s_req,s_we, output wire[25:1] s_addr,
 output wire[15:0] s_din,output wire[1:0] s_be,
 input wire s_ack,input wire[63:0] s_dout,
 // B24 SAME 48MHz original NMI1 external P0 physical write snoop.
 // Must be wired to the real B13/B19 client NMI1 ACK and ADDR.
 // Queued/in-flight external write prevents stale cache read even
 // BEFORE real physical ACK. Do not tie off in production.
 input wire external_nmi_req,external_nmi_we,external_nmi_ack,
 input wire[25:1]external_nmi_addr,
 // Read-only instrumentation: physical SDRAM data, never fabricated.
 output wire[31:0] cache_hits,cache_fills,cache_invalidations,cache_write_throughs,
 output reg[31:0]main_poll_hits,main_poll_fills,main_poll_invalidations
);
wire video_main,video_sub;
wire [24:0]video_main_word,video_sub_word;
wire [3:0]video_main_region,video_sub_region;
gp2_video_space_addr map_video_main(
 .is_sub(1'b0),.cpu_addr(main_addr),.main_cs(main_cs),.main_aux_cs(main_aux_cs),.sub_cs(sub_cs),
 .mapped(video_main),.sdram_word(video_main_word),.region_id(video_main_region));
gp2_video_space_addr map_video_sub(
 .is_sub(1'b1),.cpu_addr(sub_addr),.main_cs(main_cs),.main_aux_cs(main_aux_cs),.sub_cs(sub_cs),
 .mapped(video_sub),.sdram_word(video_sub_word),.region_id(video_sub_region));
wire main_ram_range = main_addr>=23'h080000 && main_addr<=23'h087fff;
wire main_aux_range = main_addr>=23'h088000 && main_addr<=23'h088007;
wire sub_ram_range  = sub_addr>=23'h080000 && sub_addr<=23'h09ffff;
wire valid_m = ((main_cs[1]&&main_ram_range) ||
                 (main_aux_cs[0]&&main_aux_range) || video_main) &&
                !main_as_n&&(!main_uds_n||!main_lds_n);
wire valid_s = ((sub_cs[1]&&sub_ram_range)||video_sub) &&
                !sub_as_n&&(!sub_uds_n||!sub_lds_n);
wire[24:0] word_m = video_main ? video_main_word :
                      (main_aux_cs[0] ? 25'h1f28000+
                       ({2'b0,main_addr}-25'h088000)
                    : 25'h1f00000+({2'b0,main_addr}-25'h080000));
wire[24:0] word_s = video_sub ? video_sub_word : 25'h1f08000 +
                    ({2'b0,sub_addr}-25'h080000);
// Real original SDRAM word address is controller [25:1] (25 bits)
wire mirror_write_en;
wire[24:0] mirror_phys;
wire[1:0] mirror_lanes;
gp2_bg15_visible_write_mirror transposed_bg15(
.sub_addr(sub_addr),.sub_cs_bg15(sub_cs[2]),
.sub_as_n(sub_as_n),.sub_rw_n(sub_rw_n),
.sub_uds_n(sub_uds_n),.sub_lds_n(sub_lds_n),
.gp2_active(active),.game_ready(!reset),.ioctl_download(ioctl_download),
.valid_mirror_write(mirror_write_en),.mirror_sdram_word(mirror_phys),
.mirror_be(mirror_lanes));
// Never DTACK an original visible BG15 write until its row-major mirror write
// is also acknowledged. This is test-only; no video display owner yet.
reg mirroring,mirror_wait,mirror_expected;
reg[24:0]mirror_target;
reg[1:0]mirror_be_hold;
reg selected_bitmap,served_bitmap;
reg selected_reply,served_reply;
// Physical owner retains the granted reply until ACK. Include registered ACK
// so the client can hold request across physical completion and ACK observation.

reg[25:1]reply_hold_addr;
reg[15:0]reply_hold_data;
reg[1:0]reply_hold_be;
reg reply_hold_we;
reg[25:1]bitmap_hold_addr;
reg[15:0]bitmap_hold_data;
reg[1:0]bitmap_hold_be;
reg bitmap_hold_we;
reg busy,served_m,served_s,served_c,served_i,
 selected_sub,selected_mcu,selected_mcu_read,selected_mcu_clear,
 selected_init,selected_init_read,selected_pisces;
reg served_pisces;
assign reply_phys_inflight=((busy&&selected_reply)||reply_phys_ack)&&
 reply_hold_addr==reply_phys_addr&&reply_hold_data==reply_phys_data&&
 reply_hold_we==reply_phys_we&&reply_hold_be==reply_phys_be;
// R77 bad-cycle quarantine is an AS-epoch guard, NOT a memory-ACK bypass.
// Any change to an already accepted 68000 CPU transaction while AS remains
// asserted cancels the CPU response and blocks accepting a second request
// until that CPU cleanly releases AS. Previously this could reissue a bad
// physical transaction against the changed address under same invalid AS.
reg r77_main_invalid_as_epoch=0, r77_sub_invalid_as_epoch=0;
// GP2-099 source-only: snapshot full 17-bit task word offset at grant.
// Once the request falls or changes before the *real* SDRAM ACK, this
// physical transfer must drain WITHOUT any requester ACK. Sticky cancel
// prevents a reissue, including the same address, stealing old data.
reg pisces_inflight_cancelled;
reg [16:0]pisces_accepted_offset;
reg [2:0]last_client;
reg[1:0] selected_read_lane;
// M590 only: 256-line direct-mapped, 64bit physically filled CPU2
// data/workRAM/BG15 cache (separate source-only revision). Original
// CPU2 WRITE still physically waits on existing B25 SDRAM ACK, with
// correct big-endian byte-lane write through, external owner invalidation.
wire sub_cacheable=(video_sub||(sub_cs[1]&&sub_ram_range));
wire sub_cache_hit;
wire[15:0]sub_cached_word;
// U1718 GP2-only: preserve exact 68000 word/byte-lanes/bus direction at grant.
// An AS abort or changed CPU cycle while SDRAM completes must not receive DTACK.
reg [24:0] accepted_cpu_word;
reg accepted_cpu_rw_n;
reg [1:0] accepted_cpu_be;
// MAME0.289 CPU1 PC 0x7834--0x7840 polls MAIN RAM at
// 0x100000 and 0x100002 195,564 times EACH by 1.2 game seconds.
 // MAIN physical work RAM maps byte 100000 to physical SDRAM WORD 1f00000;
 // fixed exact 64bit cache TAG 1f00000>>2. Same-tag writes fail closed.
reg main_poll_valid=0;
reg[63:0]main_poll_line=0;
localparam[22:0]MAIN_POLL_LINE_TAG=23'h7c0000;
wire external_nmi_same_line=external_nmi_req&&external_nmi_we&&
 external_nmi_addr[25:3]==MAIN_POLL_LINE_TAG;
wire external_nmi_real_same_ACK=external_nmi_same_line&&external_nmi_ack;
wire main_poll_local_addr=main_cs[1]&&main_ram_range &&
 (word_m[24:2]==MAIN_POLL_LINE_TAG);
wire main_poll_cache_hit=main_poll_valid&&main_poll_local_addr&&
 main_rw_n&&valid_m&&!external_nmi_same_line;
wire[15:0]main_poll_cached_word=main_poll_line[{word_m[1:0],4'b0}+:16];
wire owner_cpu_cycle_still_valid=selected_sub?
 (valid_s && word_s==accepted_cpu_word &&
  sub_rw_n==accepted_cpu_rw_n &&
  {!sub_uds_n,!sub_lds_n}==accepted_cpu_be):
 (valid_m && word_m==accepted_cpu_word &&
  main_rw_n==accepted_cpu_rw_n &&
  {!main_uds_n,!main_lds_n}==accepted_cpu_be);
wire enabled=active&&!ioctl_download&&!reset;
reg [15:0] main_data_in_reg,sub_data_in_reg;
reg main_dtack_n_reg,sub_dtack_n_reg;
// This is an original B13/B15/x2 PHYSICAL ACK, never an optimistic
// posted write or PISCES/MCU fabricated completion. CPU validity
// includes live AS, address, UDS/LDS, RW, and original CPU CEs.
wire gp2_fast_cpu_phys_ack=enabled && busy && s_ack &&
 !mirror_wait && (!mirror_expected || mirroring) &&
 !selected_bitmap && !selected_reply && !selected_pisces &&
 !selected_mcu && !selected_init && owner_cpu_cycle_still_valid;
assign main_dtack_n=main_dtack_n_reg &&
 !(gp2_fast_cpu_phys_ack && !selected_sub);
assign sub_dtack_n=sub_dtack_n_reg &&
 !(gp2_fast_cpu_phys_ack && selected_sub);
assign main_data_in=(gp2_fast_cpu_phys_ack && !selected_sub &&
 accepted_cpu_rw_n) ? s_dout[{selected_read_lane,4'b0}+:16]:main_data_in_reg;
assign sub_data_in=(gp2_fast_cpu_phys_ack && selected_sub &&
 accepted_cpu_rw_n) ? s_dout[{selected_read_lane,4'b0}+:16]:sub_data_in_reg;
wire want_m=enabled&&valid_m&&!served_m&&!r77_main_invalid_as_epoch;
wire want_s=enabled&&valid_s&&!served_s&&!r77_sub_invalid_as_epoch;
wire mcu_any=mcu_write_req||mcu_read_req||mcu_clear_req;
// U1866: declare conflict before use; Icarus and Quartus bind the same net.
wire mcu_conflict=(mcu_write_req&&mcu_read_req)||
 (mcu_write_req&&mcu_clear_req)||(mcu_read_req&&mcu_clear_req);
wire want_c=enabled&&mcu_any&&!served_c&&!mcu_conflict;
wire init_any=init_main_read_req||init_sub_write_req;
wire init_conflict=init_main_read_req&&init_sub_write_req;
wire want_i=enabled&&init_any&&!served_i&&!init_conflict;
wire want_p=enabled&&pisces_read_req&&!served_pisces;
wire want_b=enabled&&bitmap_phys_req&&!served_bitmap;
wire want_r=enabled&&reply_phys_req&&!served_reply;

reg m590_lookup_pending=0;
reg[24:0]m590_lookup_word=0;
wire m590_lookup_still_valid=m590_lookup_pending&&want_s&&sub_rw_n&&
  sub_cacheable&&(word_s==m590_lookup_word);
// M599 original MAIN RAM cache lookup is separate from retained
// single-line hot-poll cache. Both M10K pipelines cannot accept a
// different physical ownership while their tag/data read is outstanding.
reg m599_main_pending=0;
reg[24:0]m599_main_word=0;
function automatic main_cacheable_word(input [24:0] w);
begin
 main_cacheable_word=(w[24:15]==10'h3e0)||
                     (w[24:14]==11'h651)||
                     (w[24:9]==16'hca48 &&
                       ((!w[8] && (|w[7:4])) || (w[8] && w[7:4]==4'd0)));
end
endfunction
// Only these physical lines can enter the CPU2 cache. All region
// boundaries are 64-bit line aligned. An unrelated physical word
// cannot alias any resident physical tag, even if its index matches.
function automatic sub_cacheable_phys(input [24:0] w);
begin
 sub_cacheable_phys=(w[24:20]==5'h18)||
                   (w[24:17]==8'hf8 && (|w[16:15]))||
                   (w[24:15]==10'h3e4);
end
endfunction
wire m599_main_pending_valid=m599_main_pending&&want_m&&main_rw_n&&
  main_cacheable_word(word_m)&&(word_m[24:2]!=MAIN_POLL_LINE_TAG)&&
  word_m==m599_main_word;

// B24 five-client RR: 0 main,1 sub,2 MCU,3 init,4 PISCES.
// Every pending client gets an opportunity in at most five acknowledged
// transactions (unless a client has a permanently held ACK).
wire [6:0] rr_wants={want_r,want_b,want_p,want_i,want_c,want_s,want_m};
wire [6:0] rr_after=rr_wants & (7'h7e << last_client);
wire [6:0] rr_candidates=(|rr_after)?rr_after:rr_wants;
// One-hot priority selection. Main remains the idle default exactly as
// in the binary selector. Pending cache lookups retain absolute priority.
wire [6:0] first_candidate;
assign first_candidate[0]=rr_candidates[0]||!(|rr_candidates);
genvar g;
generate for(g=1;g<7;g=g+1)begin: select_first
 assign first_candidate[g]=rr_candidates[g]&&!(|rr_candidates[g-1:0]);
end endgenerate
wire [6:0] chosen_onehot=m599_main_pending_valid?7'b0000001:
 m590_lookup_still_valid?7'b0000010:first_candidate;
wire choose_m=chosen_onehot[0];
wire choose_s=chosen_onehot[1];
wire choose_c=chosen_onehot[2];
wire choose_i=chosen_onehot[3];
wire choose_p=chosen_onehot[4];
wire choose_bitmap=chosen_onehot[5];
wire choose_reply=chosen_onehot[6];
wire[24:0] mcu_word=25'h1f08000+
 (mcu_write_req?{10'd0,mcu_write_addr[15:1]}:
  mcu_clear_req?{9'd0,mcu_clear_word_offset}:
  {9'd0,mcu_read_word_offset});
wire[24:0] init_word=init_main_read_req ?
   25'h1f00000+{9'd0,init_main_read_word}:
   25'h1f08000+{9'd0,init_sub_write_word};
wire[24:0] pisces_word=25'h1f08000+{8'd0,pisces_read_word_offset};
// All choose_* are one-hot. Parallel mask + OR avoids an encoded
// priority mux cascade on each of the 25 address, 16 data and 2 BE bits.
wire[24:0] chosen_word=({25{choose_reply}}&reply_phys_addr)|
 ({25{choose_bitmap}}&bitmap_phys_addr)|({25{choose_p}}&pisces_word)|
 ({25{choose_i}}&init_word)|({25{choose_c}}&mcu_word)|
 ({25{choose_s}}&word_s)|({25{choose_m}}&word_m);
wire chosen_write=(choose_reply&&reply_phys_we)||(choose_bitmap&&bitmap_phys_we)||
 (choose_i&&init_sub_write_req)||(choose_c&&(mcu_write_req||mcu_clear_req))||
 (choose_s&&!sub_rw_n)||(choose_m&&!main_rw_n);
wire[15:0] chosen_data=({16{choose_reply}}&reply_phys_data)|
 ({16{choose_bitmap}}&bitmap_phys_data)|({16{choose_i}}&init_sub_write_data)|
 ({16{choose_c}}&(mcu_clear_req?mcu_clear_wdata:mcu_write_data))|
 ({16{choose_s}}&sub_data_out)|({16{choose_m}}&main_data_out);
wire[1:0] chosen_be=({2{choose_reply}}&reply_phys_be)|
 ({2{choose_bitmap}}&bitmap_phys_be)|({2{choose_p||choose_i}}&2'b11)|
 ({2{choose_c}}&(mcu_clear_req?mcu_clear_be:2'b11))|
 ({2{choose_s}}&{!sub_uds_n,!sub_lds_n})|({2{choose_m}}&{!main_uds_n,!main_lds_n});

// M590: one native CPU2 cache for genuine workRAM + original BG15,
// no CPU clock/DTACK changes; never cache program ROM or MMC/MMIO.
// Must not fill a canceled/changed original CPU2 bus transaction.
// A write-through updates cache at the physical SDRAM ACK only.
wire m590_lookup_start=enabled&&!busy&&!s_ack&&
 !m590_lookup_pending&&want_s&&(choose_s)&&
 sub_cacheable&&sub_cacheable_phys(word_s)&&sub_rw_n;
wire m590_sub_read_fill=enabled&&busy&&s_ack&&
 selected_sub&&!selected_bitmap&&!selected_reply&&
 !selected_pisces&&!selected_mcu&&!selected_init&&
 accepted_cpu_rw_n&&owner_cpu_cycle_still_valid&&sub_cacheable&&sub_cacheable_phys(accepted_cpu_word);
wire m590_sub_physical_write=enabled&&busy&&s_ack&&
 selected_sub&&!selected_bitmap&&!selected_reply&&
 !selected_pisces&&!selected_mcu&&!selected_init&&
 !accepted_cpu_rw_n&&!mirror_wait&&!mirroring;
wire m590_other_write_grant=enabled&&!busy&&!s_ack&&
 (want_m||want_s||want_c||want_i||want_p||want_b||want_r)&&
 chosen_write&&!choose_s;
// Experimental one-SYS-tick registered invalidate of a physical
// write-owner GRANT, never a fabricated physical SDRAM WRITE ACK.
// The selected 7-owner controller asserts busy on this same 48MHz
// grant edge, and no CPU2 cache hit can be issued while busy.
// Future physical SDRAM ACK is gated by normal B13/B15/x2 latency;
// assert in native B25 integration tests before any FPGA merge.
reg m590_other_write_grant_q=0;
reg[24:0] m590_other_write_word_q=0;
always @(posedge clk48) begin
 if(!enabled)begin
  m590_other_write_grant_q<=0;
  m590_other_write_word_q<=0;
 end else begin
  m590_other_write_grant_q<=m590_other_write_grant;
  if(m590_other_write_grant)m590_other_write_word_q<=chosen_word;
 end
end
gp2_pocket_ram_cache_bramvalid #(.SHARE_TAG_READ(1),.CACHE_REGION(2),.INDEX_BITS(SUB_CACHE_INDEX_BITS),.HASH_SHIFT(SUB_HASH_SHIFT)) uM594_REAL_PHYSICAL_CPU2_CACHE(
 .clk(clk48),.reset(!enabled),
 .lookup_req(m590_lookup_start),.lookup_word(word_s),
 .lookup_ready(),.lookup_hit(sub_cache_hit),.lookup_data(sub_cached_word),
 .fill_en(m590_sub_read_fill),.fill_word(accepted_cpu_word),
 .fill_burst(s_dout),
 .sub_write_committed(m590_sub_physical_write&&sub_cacheable_phys(accepted_cpu_word)),
 .sub_write_word(accepted_cpu_word),.sub_write_data(s_din_q),
 .sub_write_be(accepted_cpu_be),
 .other_write_grant(m590_other_write_grant_q&&sub_cacheable_phys(m590_other_write_word_q)),
 .other_write_word(m590_other_write_word_q),
 // B13 direct NMI1 write is *outside* B25 arbitration. Invalidate
 // same physical 64bit line as soon as its independent write is queued.
 .external_nmi_pending(enabled&&external_nmi_req&&external_nmi_we&&sub_cacheable_phys(external_nmi_addr[25:1])),
 .external_nmi_word(external_nmi_addr[25:1]),
 .hits(cache_hits),.fills(cache_fills),
 .invalidations(cache_invalidations),.write_throughs(cache_write_throughs)
);

// M599: 1024-line M10K main RAM cache; original MAIN_POLL_LINE_TAG
// immediate 64bit physical-fill cache stays first priority/unchanged.
wire m599_main_lookup_start=enabled&&!busy&&!s_ack&&
 !m599_main_pending&&want_m&&(choose_m)&&main_rw_n&&
 main_cacheable_word(word_m)&&
 (word_m[24:2]!=MAIN_POLL_LINE_TAG)&&!main_poll_cache_hit;
wire r76_physical_MAIN_read_fill=enabled&&busy&&s_ack&&
 !mirror_wait && (!mirror_expected || mirroring) &&
 !selected_sub && !selected_bitmap && !selected_reply &&
 !selected_pisces && !selected_mcu && !selected_init &&
 accepted_cpu_rw_n && owner_cpu_cycle_still_valid &&
 main_cacheable_word(accepted_cpu_word);
wire m599_main_physical_write=enabled&&busy&&s_ack&&
 !selected_sub&&!selected_bitmap&&!selected_reply&&
 !selected_pisces&&!selected_mcu&&!selected_init&&
 !accepted_cpu_rw_n&&!mirror_wait&&!mirroring;
wire m599_main_other_write_grant=enabled&&!busy&&!s_ack&&
 (want_m||want_s||want_c||want_i||want_p||want_b||want_r)&&
 chosen_write&&(!choose_m);
wire r76_cache_read_hit;
wire[15:0]r76_cache_read_data;
gp2_pocket_ram_cache_fused_p006 #(.SHARE_TAG_READ(1),.CACHE_REGION(1),.INDEX_BITS(MAIN_CACHE_INDEX_BITS),.HASH_SHIFT(MAIN_HASH_SHIFT),.MERGE_OWNER_CLEAR(1)) uM599_REAL_PHYSICAL_MAIN_RAM_CACHE(
 .clk(clk48),.reset(!enabled),
 .lookup_req(m599_main_lookup_start),.lookup_word(word_m),
 .lookup_ready(),.lookup_hit(r76_cache_read_hit),
 .lookup_data(r76_cache_read_data),
 .fill_en(r76_physical_MAIN_read_fill),
 .fill_word(accepted_cpu_word),.fill_burst(s_dout),
 .sub_write_committed(m599_main_physical_write&&main_cacheable_word(accepted_cpu_word)),
 .sub_write_word(accepted_cpu_word),
 .sub_write_data(s_din_q),.sub_write_be(accepted_cpu_be),
 .other_write_grant(m599_main_other_write_grant&&main_cacheable_word(chosen_word)),
 .other_write_word(chosen_word),
 .external_nmi_pending(enabled&&external_nmi_req&&external_nmi_we&&main_cacheable_word(external_nmi_addr[25:1])),
 .external_nmi_word(external_nmi_addr[25:1]),
 .hits(),.fills(),.invalidations(),.write_throughs()
);

// GP2 Astra SOURCE ONLY: B25 early *request* path, never early ACK.
// The original GP2 U1718 write owner still must observe actual real
// slow-domain 96MHz x2 SDRAM completion before CPU DTACK can assert.
// Pending request and exact data/address/lane registered on the SAME
// clk48 edge on which B13 g204 can consume the early stable request.
// A held CPU AS after ACK is blocked by served_s. All other clients
// and reads retain exact old registered B25 handshake.
reg s_req_q=0,s_we_q=0;
reg [25:1] s_addr_q=0;
reg [15:0] s_din_q=0;
reg [1:0] s_be_q=0;
// M690 true-source Cyclone V timing repair: registered physical P0
// handoff. This intentionally eliminates the speculative SUB CPU2
// BG15 direct asynchronous pregrant bypass from 24MHz MAIN aob through
// main M10K pending->seven-owner pick->B13 mux to 48MHz SDRAM addr_p.
// The actual selected 7-owner B25 native s_*_q registers are ALWAYS
// the request/data/byte enable source. This adds at most one SYS 48MHz
// cycle to a newly granted original SUB BG15 write, but preserves
// original MAME 13.5MHz CPUs, 2x 8KiB caches and single physical
// SDRAM ACK DTACK/abort/order. Never relax real STA/clock constraints.
assign s_req=s_req_q;
assign s_we=s_we_q;
assign s_addr=s_addr_q;
assign s_din=s_din_q;
assign s_be=s_be_q;

initial begin
 selected_reply=0;served_reply=0;reply_phys_ack=0;
 reply_hold_addr=0;reply_hold_data=0;reply_hold_be=0;reply_hold_we=0;
 selected_bitmap=0;served_bitmap=0;bitmap_phys_ack=0;bitmap_hold_addr=0;bitmap_hold_data=0;bitmap_hold_be=0;bitmap_hold_we=0;
 busy=0;served_m=0;served_s=0;served_c=0;served_i=0;last_client=3'd2;selected_init=0;selected_init_read=0;selected_pisces=0;served_pisces=0;pisces_inflight_cancelled=0;pisces_accepted_offset=0;pisces_read_ack=0;pisces_read_data=0;init_main_read_ack=0;init_sub_write_ack=0;init_main_read_data=0;selected_mcu=0;selected_mcu_read=0;selected_mcu_clear=0;mcu_write_ack=0;mcu_read_ack=0;mcu_read_data=0;mcu_clear_ack=0;
 mirroring=0;mirror_wait=0;mirror_expected=0;mirror_target=0;mirror_be_hold=0;
 selected_sub=0;s_req_q=0;s_we_q=0;s_addr_q=0;s_din_q=0;s_be_q=0;
 main_dtack_n_reg=1;sub_dtack_n_reg=1;main_data_in_reg=0;sub_data_in_reg=0;
 // M590 old tiny cache removed
 // M590 old tiny cache removed
 // M590 old tiny cache removed
 // M590 counters now driven by physical cache module
 main_poll_hits=0;main_poll_fills=0;main_poll_invalidations=0;
end
always @(posedge clk48) begin
 if(!enabled)begin
  m590_lookup_pending<=0;m590_lookup_word<=0;
  m599_main_pending<=0;m599_main_word<=0;
  r77_main_invalid_as_epoch<=0;r77_sub_invalid_as_epoch<=0;
  selected_reply<=0;served_reply<=0;reply_phys_ack<=0;
  selected_bitmap<=0;served_bitmap<=0;bitmap_phys_ack<=0;
  busy<=0;s_req_q<=0;s_we_q<=0;s_addr_q<=0;s_din_q<=0;s_be_q<=0;
  mirroring<=0;mirror_wait<=0;mirror_expected<=0;
  served_m<=0;served_s<=0;served_c<=0;served_i<=0;served_pisces<=0;pisces_inflight_cancelled<=0;pisces_accepted_offset<=0;pisces_read_ack<=0;pisces_read_data<=0;init_main_read_ack<=0;init_sub_write_ack<=0;init_main_read_data<=0;mcu_write_ack<=0;mcu_read_ack<=0;mcu_read_data<=0;mcu_clear_ack<=0;
  main_dtack_n_reg<=1;sub_dtack_n_reg<=1;
 // M590 old tiny cache removed
  // M590 counters now driven by physical cache module
  main_poll_valid<=0;main_poll_line<=0;
  main_poll_hits<=0;main_poll_fills<=0;main_poll_invalidations<=0;
 end else begin
  // If original CPU2 aborted/changed its selected AS, never use the
  // previous synchronous SRAM response or its stale real memory value.
  if(sub_as_n || (m590_lookup_pending&&!m590_lookup_still_valid))
   m590_lookup_pending<=0;
  if(main_as_n || (m599_main_pending&&!m599_main_pending_valid))
   m599_main_pending<=0;
  // Cancellation is sampled in the owner clock domain. Even if the
  // old physical ACK and a changed request coincide on THIS edge, the
  // completion gate below checks live offset/valid signals directly.
  // Commit of arbitrary original NMI1 RAM writes is observed directly
  // at downstream physical B13/B15/x2 acknowledge, never guessed.
  // Same-line external write invalidates this one-word RAM read cache.
  if(external_nmi_real_same_ACK)begin
   main_poll_valid<=0;
   main_poll_invalidations<=main_poll_invalidations+1'b1;
  end
  if(busy && selected_pisces &&
      (!pisces_read_req || pisces_read_word_offset!=pisces_accepted_offset))
   pisces_inflight_cancelled<=1;
  // A valid next MAIN/SUB request requires a fully deasserted AS edge.
   // M606 R77 safety: asynchronous MAIN/SUB AS cannot be retargeted during
   // the one-SYS-tick M10K lookaside. Changed word/address during pending
   // lookup is a BAD AS epoch, identical to a changed in-flight SDRAM
   // request: do not ACK until the CPU deasserts AS and retries anew.
   if(main_as_n)r77_main_invalid_as_epoch<=0;
   else if((m599_main_pending&&!m599_main_pending_valid) ||
           (busy && !selected_sub && !selected_mcu && !selected_init &&
            !selected_bitmap && !selected_reply && !selected_pisces &&
            !owner_cpu_cycle_still_valid))
     r77_main_invalid_as_epoch<=1;
   if(sub_as_n)r77_sub_invalid_as_epoch<=0;
   else if((m590_lookup_pending&&!m590_lookup_still_valid) ||
           (busy && selected_sub && !owner_cpu_cycle_still_valid))
     r77_sub_invalid_as_epoch<=1;  if(main_as_n)begin served_m<=0;main_dtack_n_reg<=1;end
  if(sub_as_n)begin served_s<=0;sub_dtack_n_reg<=1;end
  if(!init_any)begin served_i<=0;init_main_read_ack<=0;init_sub_write_ack<=0;end
  if(!pisces_read_req)begin served_pisces<=0;pisces_read_ack<=0;end
  if(!bitmap_phys_req)begin served_bitmap<=0;bitmap_phys_ack<=0;end
  if(!reply_phys_req)begin served_reply<=0;reply_phys_ack<=0;end
  if(!mcu_any)begin served_c<=0;mcu_write_ack<=0;
   mcu_read_ack<=0;mcu_clear_ack<=0;end
  if(busy)begin
   if(mirror_wait)begin
    // x2 old request must fully retire (ACK LOW) before a second SDRAM write.
    if(!s_ack)begin
      mirror_wait<=0;mirroring<=1;
      s_addr_q<=mirror_target; // B24: 25-bit exact physical P0 word address
      s_req_q<=1;s_we_q<=1;s_be_q<=mirror_be_hold;
    end
   end else if(s_ack)begin
    s_req_q<=0;
    if(mirror_expected&&!mirroring)begin
      // FIRST original column-major write committed; now schedule mirror.
      mirror_wait<=1;
    end else begin
      // SECOND mirror SDRAM write has completed (or no mirror was needed).
      busy<=0;mirror_expected<=0;mirroring<=0;
      if(selected_bitmap)begin
       last_client<=3'd5;
       if(bitmap_phys_req && bitmap_phys_addr==bitmap_hold_addr &&
          bitmap_phys_we==bitmap_hold_we && bitmap_phys_data==bitmap_hold_data &&
          bitmap_phys_be==bitmap_hold_be)begin
        bitmap_phys_ack<=1;served_bitmap<=1;
       end else begin
        bitmap_phys_ack<=0;served_bitmap<=0;
       end
      end else if(selected_reply)begin
       last_client<=3'd6;
       if(reply_phys_req && reply_phys_addr==reply_hold_addr &&
          reply_phys_we==reply_hold_we && reply_phys_data==reply_hold_data &&
          reply_phys_be==reply_hold_be)begin
        reply_phys_ack<=1;served_reply<=1;
       end else begin
        reply_phys_ack<=0;served_reply<=0;
       end
      end else if(selected_pisces)begin
       last_client<=3'd4;
       if(!pisces_inflight_cancelled && pisces_read_req &&
          pisces_read_word_offset==pisces_accepted_offset)begin
        pisces_read_ack<=1;
        pisces_read_data<=s_dout[{selected_read_lane,4'b0}+:16];
        served_pisces<=1;
       end else begin
        // The SDRAM transfer still physically completes and ACK drops.
        // Never deliver its data to a withdrawn or reissued task.
        pisces_read_ack<=0;
        served_pisces<=0;
       end
      end else if(selected_init)begin
       if(selected_init_read)begin
        init_main_read_ack<=1;
        init_main_read_data<=s_dout[{selected_read_lane,4'b0}+:16];
       end else init_sub_write_ack<=1;
       served_i<=1;last_client<=3'd3;
      end else if(selected_mcu)begin
       if(selected_mcu_read)begin
        mcu_read_ack<=1;
        mcu_read_data<=s_dout[{selected_read_lane,4'b0}+:16];
       end else if(selected_mcu_clear)mcu_clear_ack<=1;
       else mcu_write_ack<=1;
       served_c<=1;last_client<=3'd2;
      end else if(selected_sub)begin
       last_client<=3'd1;
       // This branch executes ONLY after the existing true B13/B15/x2
       // 64MiB SDRAM device write ACK. CPU2 requested write and the
       // exact accepted source data and byte enables were latched at grant.
       // Keep cache bytes that the hardware write did not change.
       // The original CPU still waits for this PHYSICAL write ACK.
       // M590 source: CPU2 physical write-through is handled by
       // uM594 only on genuine B25 SDRAM write completion.
       if(owner_cpu_cycle_still_valid)begin
        sub_dtack_n_reg<=0;served_s<=1;
        sub_data_in_reg<=s_dout[{selected_read_lane,4'b0}+:16];
        // M590 original CPU2 read response fills only through genuine
        // B25 physical ACK, in uM594 real-physical fill gate.

       end
      end else begin
       last_client<=3'd0;
       // True selected MAIN CPU read RDATA arrives with physical P0 ACK.
       // Only immutable copy of REAL 64bit SDRAM burst can fill cache.
       if(accepted_cpu_rw_n&&accepted_cpu_word[24:2]==MAIN_POLL_LINE_TAG&&
          !external_nmi_same_line)begin
        main_poll_line<=s_dout;main_poll_valid<=1;
        main_poll_fills<=main_poll_fills+1'b1;
       end
       if(owner_cpu_cycle_still_valid)begin
        main_dtack_n_reg<=0;served_m<=1;
        main_data_in_reg<=s_dout[{selected_read_lane,4'b0}+:16];
       end
      end
    end
   end
  end else if(!s_ack && (want_m||want_s||want_c||want_i||want_p||want_b||want_r))begin
   if(m599_main_lookup_start)begin
    // Original AS/word held through one MAIN M10K read/tag lookup.
    m599_main_pending<=1;
    m599_main_word<=word_m;
   end else if(m599_main_pending&&!m599_main_pending_valid)begin
    // Main CPU aborted/changed its bus cycle before lookup finished.
    m599_main_pending<=0;
   end else if(m590_lookup_start)begin
    // No physical transaction until one BRAM read + tag lookup.
    m590_lookup_pending<=1;
    m590_lookup_word<=word_s;
   end else if(m590_lookup_pending&&!m590_lookup_still_valid)begin
    // Original bus address/AS changed during the pipeline: fail closed.
    m590_lookup_pending<=0;
   end else if(choose_m&&main_poll_cache_hit)begin
    main_data_in_reg<=main_poll_cached_word;
    main_dtack_n_reg<=0;served_m<=1;last_client<=3'd0;
    main_poll_hits<=main_poll_hits+1'b1;
   end else if(choose_m && m599_main_pending_valid&&r76_cache_read_hit)begin
    // A real physical SDRAM 64b read filled this clean line earlier.
    // No physical request is made for the hit; no fabricated physical ACK.
    main_data_in_reg<=r76_cache_read_data;
    main_dtack_n_reg<=0;
    served_m<=1;
    last_client<=3'd0;
    m599_main_pending<=0;
   end else if(choose_s&&m590_lookup_still_valid&&sub_cache_hit)begin
    // Only this still-live CPU2 READ may use a retained physically
    // acknowledged 64b line. We do NOT drive s_req or fake a PHY ACK.
    // CPU DTACK is a normal bus-memory response from an SRAM-style cache.
    // It remains low until the original AS is released (above).
    sub_data_in_reg<=sub_cached_word;
    sub_dtack_n_reg<=0;served_s<=1;last_client<=3'd1;
    m590_lookup_pending<=0;
// M590 counters now driven by physical cache module
   end else begin
   // M590 cache MISS: normal original physical SDRAM request still waits
   // for real port0 ACK, with unchanged 68000 AS/DTACK source semantics.
   if(choose_s)m590_lookup_pending<=0;
   if(choose_m)m599_main_pending<=0;
   selected_sub<=choose_s;selected_mcu<=choose_c;selected_init<=choose_i;selected_init_read<=choose_i&&init_main_read_req;
   selected_pisces<=choose_p;
   selected_bitmap<=choose_bitmap;
   selected_reply<=choose_reply;
   if(choose_reply)begin
    reply_hold_addr<=reply_phys_addr;
    reply_hold_data<=reply_phys_data;
    reply_hold_be<=reply_phys_be;
    reply_hold_we<=reply_phys_we;
   end
   if(choose_bitmap)begin
    bitmap_hold_addr<=bitmap_phys_addr;
    bitmap_hold_data<=bitmap_phys_data;
    bitmap_hold_be<=bitmap_phys_be;
    bitmap_hold_we<=bitmap_phys_we;
   end
   if(choose_p)begin
    pisces_inflight_cancelled<=0;
    pisces_accepted_offset<=pisces_read_word_offset;
   end
   accepted_cpu_word<=chosen_word;
   accepted_cpu_rw_n<=choose_s?sub_rw_n:main_rw_n;
   accepted_cpu_be<=choose_s?{!sub_uds_n,!sub_lds_n}:{!main_uds_n,!main_lds_n};
   selected_mcu_read<=choose_c&&mcu_read_req;
   selected_mcu_clear<=choose_c&&mcu_clear_req;
   mirror_expected<=LEGACY_BG15_MIRROR&&choose_s&&mirror_write_en;
   mirror_target<=mirror_phys;
   mirror_be_hold<=mirror_lanes;
   mirror_wait<=0;mirroring<=0;
   // The original physical SDRAM controller ALWAYS fetches 4-word READ bursts.
   // Its input read word address MUST be four-word aligned; the 68k word lane
   // is kept separately for correct 16-bit selection from the returned 64-bit burst.
   // Single-word WRITES, by contrast, must retain their exact word address.
   s_addr_q<= chosen_write ? chosen_word:
                 (chosen_word&25'h1fffffc);
   selected_read_lane<=chosen_word[1:0];
   s_req_q<=1;busy<=1;
   if(chosen_write&&chosen_word[24:2]==MAIN_POLL_LINE_TAG)begin
    // Any CPU1, PISCES reply, MCU or NMI-source physical B25 write
    // may change MAIN RAM0, conservatively evict BEFORE grant.
    main_poll_valid<=0;
    main_poll_invalidations<=main_poll_invalidations+1'b1;
   end
   // M590 uM594 invalidates same-line cached data on another
   // original MAIN/MCU/INIT/PISCES/BITMAP/REPLY owner write grant.

   s_we_q<=chosen_write;
   s_din_q<=chosen_data;
   s_be_q<=chosen_be;
   end // R22 cache MISS, native 4word physical SDRAM transaction
  end
 end
end
endmodule
