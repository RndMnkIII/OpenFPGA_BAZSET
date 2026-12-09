// SPDX-License-Identifier: GPL-3.0-only
// BW-002 original MAME BG15 next-line 64bit SDRAM prefetch.
// ORIGINAL ROM0 bitmap 0x1e0000..0x5dffff (32 pages*256*256*16bit).
// Downloads stored HPS LITTLE byte-order in 64bit SDRAM bursts;
// convert each pair into MAME 68000 big-endian bitmap word.
// Real SDRAM delay is absorbed off the pixel clock. 64 bursts/scanline,
// 4 native 16bit pixel words/burst -> exactly 256 source Xs.
// Two individual 256x16 synchronous block RAM buffers, previous line
// DISPLAY while filling NEXT scanline; physically inferred simple ports.
// No test picture; `berlinwall_bg15_pixel_stage` uses this real raw word.
// First frame warmup lines are blank; visible screen starts at row16.
// This does not prove actual Quartus memory fit or worst-case contention.
module berlinwall_bg15_sdram_line_prefetch #(
 parameter integer SDR_AW=25
)(
 input wire clk_sys,reset,rom_loaded,
 input wire line_start,
 input wire [7:0] raster_y,
 input wire [7:0] bg_select,
 input wire [15:0]bg_scroll,
 input wire [20:0] display_bitmap_word_addr,
 output wire [15:0] display_bitmap_word,
 output wire sdr_req,
 output wire [SDR_AW:1] sdr_word_addr,
 input wire sdr_ack,
 input wire [63:0] sdr_burst,
 output wire busy,
 output reg [15:0]line_overruns=0,
 output reg [15:0]prefetched_lines=0
);
 reg bank=0,read_bank_q=0;
 reg[15:0] buf0[0:255],buf1[0:255];
 reg[15:0] read0=0,read1=0;
 reg[5:0]block=0;
 reg[1:0]lane=0;
 reg[63:0]burst_q=0;
 reg[20:0]start_word=0;
 reg[1:0]state=0;
 localparam S_IDLE=2'd0,S_REQUEST=2'd1,S_WAIT=2'd2,S_WRITE=2'd3;
 wire flip=bg_select[5];
 wire[7:0] next_y=raster_y+8'd1;
 wire[7:0] yr=next_y-bg_scroll[15:8]+(flip?8'd247:8'd8);
 wire[7:0] py=flip?~yr:yr;
 wire[20:0]next_word={bg_select[4:0],py,8'd0};
 assign busy=state!=S_IDLE;
 // SDRAM sends 16bit word addresses, aligned 4 words/64bit burst.
 assign sdr_word_addr=SDR_AW'(25'h0f0000+start_word+(21'(block)<<2));
 assign sdr_req=state==S_WAIT;
 wire[15:0]part_word=burst_q[{lane,4'd0}+:16];
 wire[15:0]unswapped_word={part_word[7:0],part_word[15:8]};
 wire[7:0]write_addr={block,lane};
 wire [7:0]source_x=display_bitmap_word_addr[7:0];
 assign display_bitmap_word=read_bank_q?read1:read0;
 always @(posedge clk_sys)begin
  if(reset)begin
    state<=S_IDLE;bank<=0;block<=0;lane<=0;burst_q<=0;
    start_word<=0;line_overruns<=0;prefetched_lines<=0;
    read_bank_q<=0;
  end else begin
    read0<=buf0[source_x];
    read1<=buf1[source_x];
    // This synchronous read is sampled on the SAME edge as bank toggles.
    // At successful line_start the current scanline lives in the old fill
    // bank, not ~old_bank. Select it on x=0 as well as all following pixels.
    // Preserve the old display bank when an overrun prevents a toggle.
    read_bank_q<=(line_start && rom_loaded && state==S_IDLE)?bank:~bank;
    if(state==S_WRITE)begin
      if(bank)buf1[write_addr]<=unswapped_word;
      else buf0[write_addr]<=unswapped_word;
    end
    if(line_start && busy && line_overruns!=16'hffff)
      line_overruns<=line_overruns+16'd1;
    if(state==S_IDLE)begin
      if(line_start && rom_loaded)begin
        bank<=~bank;
          // With D005 corrected x0 bank selection, target row 15 need not be
          // prefetched as a guard; current row 15 launches target row 16.
          // Keep existing unconditional line-start bank alternation.
          if(next_y>=8'd16 && next_y<8'd240)begin
            start_word<=next_word;
            block<=0;lane<=0;
            state<=S_REQUEST;
          end
      end
    end else if(state==S_REQUEST)state<=S_WAIT;
    else if(state==S_WAIT)begin
      if(sdr_ack)begin
        burst_q<=sdr_burst;
        lane<=0;
        state<=S_WRITE;
      end
    end else if(state==S_WRITE)begin
      if(lane==2'd3)begin
        lane<=0;
        if(block==6'd63)begin
          state<=S_IDLE;
          prefetched_lines<=prefetched_lines+16'd1;
        end else begin
          block<=block+6'd1;
          state<=S_REQUEST;
        end
      end else lane<=lane+2'd1;
    end
  end
 end
endmodule
