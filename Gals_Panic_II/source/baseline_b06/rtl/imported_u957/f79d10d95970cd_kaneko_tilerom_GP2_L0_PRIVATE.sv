// SPDX-License-Identifier: GPL-3.0-only
// Kaneko 16-bit arcade core for MiSTer FPGA — Copyright (C) 2026 alphanu1
//
// Tile ROM feeder: N byte-wide read ports served from one SDRAM port.
//
// kaneko_tmap_fetch wants a byte of tile ROM per pixel per layer, with the
// data one clock after the address — a ROM-like port. There are four layers
// and one SDRAM port, and SDRAM answers in eight-byte bursts after an
// arbitrated round trip, so something has to sit in between.
//
// ONE EIGHT-BYTE BLOCK PER LAYER, AND WHY NOT SIXTEEN
//
// Tiles are 16x16 at 4bpp, so one row of one tile is 16 pixels x 4 bits =
// exactly eight bytes: one block, one miss per tile, about seventeen per layer
// across a 256-pixel line allowing for a straddle.
//
// A sixteen-byte line was tried, on the reasoning that it covers two tile rows
// so the next scanline would hit. It made things materially worse, and the
// reason is worth keeping: the cache holds ONE entry per layer, and a scanline
// walks seventeen different tiles, so the entry is replaced long before the
// next line revisits that tile. Misses per line were unchanged while each one
// now cost two bursts — about twice the traffic. On hardware the line fetch
// ran out of time and the right-hand eighth of the screen stopped being
// written at all.
//
// The vertical reuse is real but only pays with enough entries to hold a whole
// line of tiles, which is a different change: ~17 entries per layer, or 32 for
// a power of two, at 128 bits each. Worth doing if the bandwidth is still
// short — not worth doing halfway.
//
// A miss stalls every layer, not just the one that missed. They advance in
// lockstep on the same screen_x, so stalling one and not the others would
// shear the picture; kaneko_tmap_fetch's `ce` is verified to freeze the
// pipeline without losing or duplicating a pixel, which is exactly what is
// wanted here.
//
// BYTE ORDER
//
// SDRAM word n holds file byte 2n in its low half — hps_io packs it that way
// and the graphics path is built around it (D7). So byte k of an aligned
// eight-byte block is simply dout[8*k +: 8], with no swap. The 68000's ROM
// reads are the exception, not this.
`timescale 1ns/1ps
`default_nettype none

// TWO ENTRIES FOR SPRITES, ONE FOR TILES, AND THE REASON IS THE WALK ORDER
//
// A sprite's ROM address is {py[3], px[3], py[2:0], px[2:1]}, so the eight-byte
// block index is {py3, px3, py2, py1} and the byte within it is {py[0],
// px[2:1]}. One block therefore covers TWO ROWS of eight pixels — but the
// renderer walks x inside y, so row 0 uses blocks A then B, and row 1 wants A
// again after B has already evicted it. Sixteen misses per sprite where eight
// would do, and the misses are the cost: about 750 of the ~1,015 clocks a
// sprite takes.
//
// A second entry per port halves that, which is the same win as doubling the
// SDRAM clock and costs a parameter instead of a PLL, a second clock domain
// and a retimed design.
//
// Tiles stay at one deliberately. A scanline there walks seventeen DIFFERENT
// tiles and never revisits one, so extra entries buy nothing — measured, and
// recorded in the note above about the sixteen-byte line making things worse.
// BONK-105 supersedes the historic single-entry VIEW2 assumption above.
// Measured against MAME frame900, four simultaneous production layers with
// 64 direct-mapped 8-byte blocks per layer reduce SDRAM bursts dramatically,
// retain exact pixels and meet 3072-clock line deadlines in the tested model.
// The older cache discussion overlooked vertical reuse across scanlines.
// Hardware timing, behavior in other scenes and MiSTer testing remain gates.
module kaneko_tilerom_GP2_L0_PRIVATE #(
    parameter int unsigned NREQ   = 4,
    parameter int unsigned SDR_AW = 25,
    parameter int unsigned LINES  = 1,  // per-port cache
    parameter int unsigned REQ_W = 24 // 25 for Blood Warrior 30MiB KC002 sprite data
) (
    input  wire clk,
    input  wire rst,

    // One byte port per layer. Addresses are byte offsets within that layer's
    // region; base_addr moves them to where the loader put it.
    input  wire [NREQ-1:0][REQ_W-1:0] req_addr,
    input  wire [NREQ-1:0][SDR_AW:1] base_addr,   // region base, word address
    output wire [NREQ-1:0][7:0]      req_data,

    // Per-port hit. Each layer advances on its own, so a miss in one does not
    // hold up the other three — see the note in kaneko_tmap_line.
    output wire [NREQ-1:0] port_ready,

    // ONE SDRAM PORT PER LAYER, not one shared between them.
    //
    // Sharing serialised the misses: `ready` needs every port to hit, the four
    // layers cross tile boundaries at different x because their scroll differs,
    // and a pixel where two of them miss cost two full round trips back to
    // back. With a port each the controller's round-robin overlaps them, and
    // the two regions sit in different banks so the row activations overlap
    // too.
    //
    // This was the difference between a line fetch finishing inside its 3072
    // clocks and not: the line-overrun counter lit in step with the tearing,
    // and got worse as more distinct tiles appeared on screen.
    output logic [NREQ-1:0]            sdr_req,
    output logic [NREQ-1:0][SDR_AW:1]  sdr_addr,
    input  wire  [NREQ-1:0]            sdr_ack,
    input  wire  [NREQ-1:0][63:0]      sdr_dout
);

    // BONK-104: A one-entry cache has no index bits.  Previously CW=1
    // even with LINES=1, causing adjacent 8-byte blocks to share a tag.
    // Keep a one-bit physical index vector (SV cannot declare [-1:0]),
    // but compare ALL 21 block-address bits in single-entry mode.
    localparam int CW = (LINES <= 2) ? 1 : $clog2(LINES);
    localparam int TW = (LINES == 1) ? (REQ_W-3) : (REQ_W-3-CW);
    genvar g;
    typedef enum logic {S_IDLE,S_WAIT} state_t;
    generate for(g=0;g<NREQ;g=g+1) begin:g_cache
      // Tile data storage is in dedicated synchronous inferred RAM module.
      logic [TW-1:0] ctag [0:LINES-1];
      logic [LINES-1:0] cvalid;
      wire [REQ_W-4:0] want = req_addr[g][REQ_W-1:3];
      wire [CW-1:0] idx = (LINES==1)?'0:want[CW-1:0];
      wire [TW-1:0] tag = (LINES==1) ? want : want[REQ_W-4:CW];
      wire tagged_hit = cvalid[idx] && ctag[idx]==tag;
      if(LINES>=64) begin : g_bram_cache
        wire [63:0] read_word_q;
        wire cache_ram_we=(st==S_WAIT) && sdr_ack[g];
        kaneko_cache_line_bram_GP2_L0_PRIVATE #(.AW(CW),.DEPTH(LINES)) u_data_ram(
          .clk(clk),.we(cache_ram_we),.waddr(fill_idx),.wdata(sdr_dout[g]),
          .raddr(idx),.rdata(read_word_q));
        logic [CW-1:0] read_idx_q;
        logic fill_wait_q;
        // Synchronous full-width word read: required for Cyclone V M10K.
        // The async tag lookup only allows ready after the correct word has
        // arrived. A same-entry write suppresses one stale old-data cycle.
        always_ff @(posedge clk) begin
          if(rst) begin read_idx_q<='0;fill_wait_q<=1'b1;end
          else begin
            read_idx_q<=idx;
            fill_wait_q <= (st==S_WAIT && sdr_ack[g] && fill_idx==idx);
          end
        end
        // U925 PRIVATE GP2 L0: 2 tiny recent 8-byte sprite blocks.
        // Original 256x64b M10K data RAM and full original tag geometry
        // remain unchanged. Entries indexed by FULL byte-block address,
        // so eviction from direct-map M10K never creates a false hit.
        logic [REQ_W-4:0] fill_block_want;
        logic [REQ_W-4:0] l0block [0:1];
        logic [63:0] l0data [0:1];
        logic [1:0] l0valid;
        logic l0victim;
        wire l0hit0 = l0valid[0] && l0block[0]==want;
        wire l0hit1 = l0valid[1] && l0block[1]==want;
        wire l0hit=l0hit0 || l0hit1;
        wire bram_hit = tagged_hit && (read_idx_q==idx) && !fill_wait_q;
        wire [63:0] chosen_data = l0hit0 ? l0data[0] :
                                  l0hit1 ? l0data[1] : read_word_q;
        always_ff @(posedge clk) begin
          if(rst) begin
            l0valid<='0;
            l0victim<=1'b0;
            fill_block_want<='0;
          end else begin
            if(st==S_IDLE && !tagged_hit && !l0hit)
              fill_block_want<=want;
            if(st==S_WAIT && sdr_ack[g]) begin
              l0valid[l0victim]<=1'b1;
              l0block[l0victim]<=fill_block_want;
              l0data[l0victim]<=sdr_dout[g];
              l0victim<=~l0victim;
            end else if(bram_hit && !l0hit) begin
              l0valid[l0victim]<=1'b1;
              l0block[l0victim]<=want;
              l0data[l0victim]<=read_word_q;
              l0victim<=~l0victim;
            end
          end
        end
        assign port_ready[g] = l0hit || bram_hit;
        assign req_data[g] = chosen_data[{req_addr[g][2:0],3'b000} +: 8];
      end else begin : g_async_cache
        logic [63:0] cdata [0:LINES-1];
        always_ff @(posedge clk) if(st==S_WAIT && sdr_ack[g])
          cdata[fill_idx]<=sdr_dout[g];
        assign port_ready[g]=tagged_hit;
        assign req_data[g]=cdata[idx][{req_addr[g][2:0],3'b000} +: 8];
      end
      state_t st; logic [CW-1:0] fill_idx; logic [TW-1:0] fill_tag;
      always_ff @(posedge clk) begin
       if(rst) begin st<=S_IDLE;sdr_req[g]<=0;cvalid<='0;fill_idx<='0;fill_tag<='0; end
       else case(st)
        S_IDLE:if(!tagged_hit)begin sdr_addr[g]<=SDR_AW'(base_addr[g]+SDR_AW'({req_addr[g][REQ_W-1:3],2'b00}));fill_idx<=idx;fill_tag<=tag;sdr_req[g]<=1;st<=S_WAIT;end
        S_WAIT:if(sdr_ack[g])begin ctag[fill_idx]<=fill_tag;cvalid[fill_idx]<=1;sdr_req[g]<=0;st<=S_IDLE;end
       endcase
      end
    end endgenerate

endmodule

`default_nettype none
// Intel Cyclone V native M10K read: synchronous 64-bit full-word; byte mux
// is outside the RAM. The parent holds ready low for stale read-after-fill.
module kaneko_cache_line_bram_GP2_L0_PRIVATE #(parameter integer AW=8,DEPTH=256)(
 input wire clk,we,
 input wire [AW-1:0] waddr,raddr,
 input wire [63:0] wdata,
 output logic [63:0] rdata
);
 (* ramstyle = "M10K, no_rw_check" *) logic [63:0] mem[0:DEPTH-1];
 always_ff @(posedge clk) begin
    if(we)mem[waddr]<=wdata;
    rdata<=mem[raddr];
 end
endmodule
`default_nettype wire
