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
 input wire sprite_capture,sprite_render_busy,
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
 // MAME captures at scanline 224, before IRQ5, and displays that
 // snapshot after one additional frame. The existing renderer produces
 // the frame starting at next y=0 and exposes it on the following y=0.
 // Capture the current stage now to account for that renderer latency.
 // The bank serving the renderer is immutable for the whole pass.
 wire [15:0] sprite_live_q;
 reg stage=0,render_bank=1;
 reg copying=0,copy_valid=0;
 reg [11:0] copy_addr=0;
 wire sprite_wr=memwrite&&ssel;
 wire capture_ok=sprite_capture&&!copying&&!sprite_render_busy&&initialized;
 wire stage_cpu=sprite_wr&&!capture_ok;
 wire copy_commit=copying&&copy_valid&&!sprite_wr;
 wire [11:0] refresh_addr=copy_addr;
 wire [11:0] snapshot_wa=clearing?clear_addr[11:0]:stage_cpu?mem_addr[11:0]:copy_addr;
 wire [15:0] snapshot_wd=clearing?16'd0:stage_cpu?mem_data:sprite_live_q;
 wire snapshot_hi=clearing||(stage_cpu&&hi)||copy_commit;
 wire snapshot_lo=clearing||(stage_cpu&&lo)||copy_commit;
 wire snapshot_we0=(clearing&&clear_addr<4096)||(!stage&&(stage_cpu||copy_commit));
 wire snapshot_we1=(clearing&&clear_addr<4096)||(stage&&(stage_cpu||copy_commit));
 // Independent byte arrays preserve masked writes and M10K inference.
 (* ramstyle="M10K" *) reg [7:0] snap0h[0:4095],snap0l[0:4095];
 (* ramstyle="M10K" *) reg [7:0] snap1h[0:4095],snap1l[0:4095];
 reg [15:0] snap0_q,snap1_q;
 always @(posedge clk_sys) begin
   if(snapshot_we0&&snapshot_hi)snap0h[snapshot_wa]<=snapshot_wd[15:8];
   if(snapshot_we0&&snapshot_lo)snap0l[snapshot_wa]<=snapshot_wd[7:0];
   if(snapshot_we1&&snapshot_hi)snap1h[snapshot_wa]<=snapshot_wd[15:8];
   if(snapshot_we1&&snapshot_lo)snap1l[snapshot_wa]<=snapshot_wd[7:0];
   snap0_q<={snap0h[sprite_video_word_addr],snap0l[sprite_video_word_addr]};
   snap1_q<={snap1h[sprite_video_word_addr],snap1l[sprite_video_word_addr]};
 end
 assign sprite_video_word_data=render_bank?snap1_q:snap0_q;
 always @(posedge clk_sys) begin
   if(reset||!initialized)begin
     stage<=0;render_bank<=1;
     copying<=0;copy_valid<=0;copy_addr<=0;
   end else if(capture_ok)begin
     render_bank<=stage;stage<=render_bank;
     // Released old bank is refreshed immediately while the new bank
     // stays immutable. No parser or drawing deadline is changed.
     copying<=1;copy_valid<=0;copy_addr<=0;
   end else if(copying)begin
     // CPU writes always win and are mirrored as they occur. Retry live
     // reads after writes so there is no stale read-during-write hazard.
     if(sprite_wr)copy_valid<=0;
     else if(!copy_valid)copy_valid<=1;
     else begin
       copy_valid<=0;copy_addr<=copy_addr+1'b1;
       if(copy_addr==12'hfff)copying<=0;
     end
   end
 end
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
   .spr_addr(refresh_addr),.spr_q(sprite_live_q),
   .pal_addr(palette_video_word_addr),.pal_q(palette_video_word_data)
 );
endmodule
