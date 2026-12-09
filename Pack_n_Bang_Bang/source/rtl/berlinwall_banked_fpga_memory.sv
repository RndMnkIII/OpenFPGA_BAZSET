// SPDX-License-Identifier: GPL-3.0-only
// Berlin Wall original BW-002 address map wrapped around an ACTUAL MiSTer
// Quartus-fitted sister core's bank-separated synchronous memory system.
// The donor kaneko_vmem.sv is alphanu1 GPL-3.0-or-later UNMODIFIED;
// credit and license retained. This wrapper changes address decoding only.
// Window 0xC00000..C03FFF VIEW2; 0x30E000..30FFFF scrambled VU-002;
// 0x400000..400FFF 2048 xGRB555 palette.
// One 68000 transaction accepted after registered memory response; hold /AS
// to avoid duplicate writes. All video ports are clocked synchronous BRAM.
// On cold/warm reset clears 8K VIEW2, 4K sprite, 2K palette in parallel
// through the SAME physical memory writes in <=8192 sys clocks.
module berlinwall_banked_fpga_memory (
 input wire clk_sys,reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,lds_n,read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,ready,
 output wire [15:0] cpu_read_data,
 output reg initialized,
 // layer 0 and layer 1 independent video tile/scroll ports
 input wire [9:0] layer0_tile_index,layer1_tile_index,
 input wire [10:0] layer0_scroll_index,layer1_scroll_index,
 output wire [31:0] layer0_tile_pair,layer1_tile_pair,
 output wire [15:0] layer0_scroll_word,layer1_scroll_word,
 input wire sprite_snapshot_capture,sprite_snapshot_release,
 output wire sprite_snapshot_ready,sprite_snapshot_frozen,
 input wire [11:0] sprite_video_word_addr,
 output wire [15:0] sprite_video_word_data,
 input wire [10:0] palette_video_word_addr,
 output wire [15:0] palette_video_word_data
);
 wire vsel=cpu_byte_addr>=24'hc00000 && cpu_byte_addr<=24'hc03ffe;
 wire ssel=cpu_byte_addr>=24'h30e000 && cpu_byte_addr<=24'h30fffe;
 wire psel=cpu_byte_addr>=24'h400000 && cpu_byte_addr<=24'h400ffe;
 assign selected=!as_n&&(!uds_n||!lds_n)&&(vsel||ssel||psel);
 reg held=0;
 reg [12:0] clear_addr=0;
 wire clearing=!initialized&&!reset;
 wire memwrite=selected&&!read_n&&!held&&initialized;
 wire [15:0] physical_spr_addr;
 wire [7:0] unused_reg;
 wire unused_reg_en;
 wire [15:0] local_spr_word={4'd0,(cpu_byte_addr[12:1])};
 kaneko_bw002_sprite_address u_mame_scramble(
    .ram_word_offset(local_spr_word),.reg_word_offset(8'd0),
    .physical_ram_word(physical_spr_addr),.physical_reg_word(unused_reg),
    .reg_enable(unused_reg_en));
 wire [12:0] live_addr=vsel ? ((cpu_byte_addr-24'hc00000)>>1)
                         : (ssel?{1'b0,physical_spr_addr[11:0]}
                                : {2'b00,cpu_byte_addr[11:1]});
 wire [12:0] mem_addr=clearing?clear_addr:live_addr;
 wire [15:0] mem_data=clearing?16'd0:cpu_write_data;
 wire hi=clearing||!uds_n;
 wire lo=clearing||!lds_n;
 wire wv=clearing || (memwrite&&vsel);
 wire ws=(clearing&&clear_addr<13'd4096)||(memwrite&&ssel);
 wire wp=(clearing&&clear_addr<13'd2048)||(memwrite&&psel);
 wire [15:0] vr, sr, pr;
 wire [11:0] sprite_live_video_word_addr;
 wire [15:0] sprite_live_video_data;
 wire sprite_snapshot_accept,sprite_snapshot_sync;
 wire [12:0] sprite_snapshot_committed;
 wire [15:0] sprite_snapshot_retries;
 // Old raw snapshot owns the parser; actual live RAM CPU writes remain
 // unmodified. The free live video port refills the mirror after par_done.
 pb007_sprite_snapshot_mirror u_sprite_snapshot(
  .clk(clk_sys),.rst(reset),.initialized(initialized),
  .cpu_write(ws),.cpu_word(mem_addr[11:0]),.cpu_data(mem_data),
  .cpu_uds(hi),.cpu_lds(lo),
  .capture_start(sprite_snapshot_capture),.parse_done(sprite_snapshot_release),
  .parser_word(sprite_video_word_addr),.parser_data(sprite_video_word_data),
  .capture_ready(sprite_snapshot_ready),.capture_accept(sprite_snapshot_accept),
  .frozen(sprite_snapshot_frozen),.sync_busy(sprite_snapshot_sync),
  .live_video_word(sprite_live_video_word_addr),.live_video_data(sprite_live_video_data),
  .committed_words(sprite_snapshot_committed),.retry_cycles(sprite_snapshot_retries));
 assign cpu_read_data=vsel?vr:(ssel?sr:(psel?pr:16'hffff));
 assign ready=selected&&initialized&&held;
 always @(posedge clk_sys)begin
    if(reset)begin
      held<=0;initialized<=0;clear_addr<=0;
    end else if(!initialized)begin
      held<=0;
      clear_addr<=clear_addr+13'd1;
      if(clear_addr==13'd8191)initialized<=1;
    end else if(!selected)held<=0;
    else held<=1;
 end
 kaneko_vmem #(.CHIPS(1)) u_real_m10k_memory(
   .clk(clk_sys),.cpu_addr(mem_addr),.cpu_din(mem_data),
   .we_vram0(wv),.we_vram1(1'b0),.we_spr(ws),.we_pal(wp),
   .uds(hi),.lds(lo),
   .q_vram0(vr),.q_vram1(),.q_spr(sr),.q_pal(pr),
   .c0_t0_addr(layer0_tile_index),.c0_t0_q(layer0_tile_pair),
   .c0_t1_addr(layer1_tile_index),.c0_t1_q(layer1_tile_pair),
   .c0_s0_addr(layer0_scroll_index),.c0_s0_q(layer0_scroll_word),
   .c0_s1_addr(layer1_scroll_index),.c0_s1_q(layer1_scroll_word),
   .c1_t0_addr(10'b0),.c1_t0_q(),.c1_t1_addr(10'b0),.c1_t1_q(),
   .c1_s0_addr(11'b0),.c1_s0_q(),.c1_s1_addr(11'b0),.c1_s1_q(),
   .spr_addr(sprite_live_video_word_addr),.spr_q(sprite_live_video_data),
   .pal_addr(palette_video_word_addr),.pal_q(palette_video_word_data)
 );
endmodule
