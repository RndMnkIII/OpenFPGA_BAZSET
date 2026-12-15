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
module kaneko_tilerom_all16_shared #(
    parameter int unsigned NREQ   = 4,
    parameter int unsigned SDR_AW = 25,
    parameter int unsigned LINES  = 1,  // per-port cache
    parameter int unsigned REQ_W = 24 // 25 for Blood Warrior 30MiB KC002 sprite data
) (
    input  wire gp2_mode,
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
    genvar g,v;
    typedef enum logic {S_IDLE,S_WAIT} state_t;
    generate for(g=0;g<NREQ;g=g+1) begin:g_cache
      // Tile data storage is in dedicated synchronous inferred RAM module.
      wire cvalid_at_idx;
      wire [REQ_W-4:0] want = req_addr[g][REQ_W-1:3];
      wire [CW-1:0] idx = (LINES==1)?'0:want[CW-1:0];
      wire [TW-1:0] tag = (LINES==1) ? want : want[REQ_W-4:CW];
      wire tagged_hit,tag_lookup_ready,lookup_stable,l0hit;
      if(LINES>=64) begin : g_bram_cache
        // U997: CPU/VIEW2 byte fetch stable until port_ready. Store the
        // 256-entry TAG ARRAY in synchronous M10K, not thousands of ALMs.
        (* ramstyle = "M10K, no_rw_check" *)
        logic [TW-1:0] ctag_mem [0:LINES-1];
        logic [TW-1:0] read_tag_q;
        always_ff @(posedge clk) begin
          if(st==S_WAIT && sdr_ack[g]) ctag_mem[fill_idx]<=fill_tag;
`ifdef U997_MUTANT_BAD_TAG_LOOKUP
          read_tag_q<=ctag_mem[0]; // NEGATIVE CONTROL: wrong cache index
`else
          read_tag_q<=ctag_mem[idx];
`endif
        end
        assign tag_lookup_ready=(read_idx_q==idx);
        assign lookup_stable=tag_lookup_ready && !fill_wait_q;
        assign tagged_hit=cvalid_at_idx&&(read_tag_q==tag)&&tag_lookup_ready;
        wire [63:0] read_word_q;
        wire cache_ram_we=(st==S_WAIT) && sdr_ack[g];
        kaneko_cache_line_bram #(.AW(CW),.DEPTH(LINES)) u_data_ram(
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
        // GP2 needs two recent, actual addressed 8-byte blocks for alternate sprite rows.
        logic [REQ_W-4:0] l0block0,l0block1,l0fill_addr;
        logic [63:0] l0data0,l0data1;
        logic [1:0] l0valid;
        logic l0victim;
        wire l0hit0=gp2_mode&&l0valid[0]&&l0block0==want;
        wire l0hit1=gp2_mode&&l0valid[1]&&l0block1==want;
        assign l0hit=l0hit0||l0hit1;
        wire bram_hit=tagged_hit && (read_idx_q==idx) && !fill_wait_q;
        wire [5:0] byte_shift={req_addr[g][2:0],3'b000};
        wire [7:0] byte_l0=l0data0[byte_shift+:8];
        wire [7:0] byte_l1=l0data1[byte_shift+:8];
        wire [7:0] byte_ram=read_word_q[byte_shift+:8];
        always_ff @(posedge clk) begin
         if(rst)begin l0valid<=0;l0victim<=0;l0fill_addr<=0;end
         else if(gp2_mode)begin
          if(st==S_IDLE && lookup_stable && !tagged_hit && !l0hit)
             l0fill_addr<=want;
          if(cache_ram_we)begin
            l0valid[l0victim]<=1;
            if(l0victim)begin l0block1<=l0fill_addr;l0data1<=sdr_dout[g];end
            else begin l0block0<=l0fill_addr;l0data0<=sdr_dout[g];end
            l0victim<=~l0victim;
          end else if(bram_hit && !l0hit)begin
            l0valid[l0victim]<=1;
            if(l0victim)begin l0block1<=want;l0data1<=read_word_q;end
            else begin l0block0<=want;l0data0<=read_word_q;end
            l0victim<=~l0victim;
          end
         end else l0valid<=0;
        end
        assign port_ready[g] = l0hit || bram_hit;
        assign req_data[g] = l0hit0?byte_l0:l0hit1?byte_l1:byte_ram;
      end else begin : g_async_cache
        assign l0hit=1'b0;
        logic [TW-1:0] ctag [0:LINES-1];
        assign tag_lookup_ready=1'b1;
        assign lookup_stable=1'b1;
        assign tagged_hit=cvalid_at_idx&&ctag[idx]==tag;
        always_ff @(posedge clk) if(st==S_WAIT && sdr_ack[g])
          ctag[fill_idx]<=fill_tag;
        logic [63:0] cdata [0:LINES-1];
        always_ff @(posedge clk) if(st==S_WAIT && sdr_ack[g])
          cdata[fill_idx]<=sdr_dout[g];
        assign port_ready[g]=tagged_hit;
        assign req_data[g]=cdata[idx][{req_addr[g][2:0],3'b000} +: 8];
      end
      state_t st; logic [CW-1:0] fill_idx; logic [TW-1:0] fill_tag;
      // P003 lazy validity groups. Read and fill indices are independent,
      // and reset immediately invalidates every group. No lookup or L0 latency.
      if(LINES>=64 && LINES%16==0)begin:valid_group_ram
        localparam GROUPS=LINES/16;
        localparam GW=CW-4;
        reg[GROUPS-1:0] group_valid=0;
        wire[GW-1:0] rg=idx[CW-1:4],wg=fill_idx[CW-1:4];
        wire[15:0] rd_q,wr_q;
        wire[15:0] read_bits=group_valid[rg]?rd_q:16'd0;
        wire[15:0] old_write=group_valid[wg]?wr_q:16'd0;
        wire[15:0] new_write=old_write|(16'd1<<fill_idx[3:0]);
        wire map_we=!rst && st==S_WAIT&&sdr_ack[g];
        // P011: two independent asynchronous lookup ports, one write.
        // Explicit MLABs avoid the P008 16:1 fabric muxes and 512 bit maps.
        // Recent write forwarding covers DONT_CARE mixed-port collision.
        if(GW<=5)begin:physical_maps
          gp2_validity_mlab_tile_p011 #(.AW(GW)) maps(
            .clk(clk),.rst(rst),.we(map_we),.write_addr(wg),.read_addr(rg),
            .wdata(new_write),.read_data(rd_q),.write_data(wr_q));
        end else begin:generic_maps
          (* ramstyle="MLAB" *) reg[15:0] read_map[0:GROUPS-1],write_map[0:GROUPS-1];
          assign rd_q=read_map[rg];
          assign wr_q=write_map[wg];
          always @(posedge clk)if(map_we)begin
            read_map[wg]<=new_write;
            write_map[wg]<=new_write;
          end
        end
        assign cvalid_at_idx=read_bits[idx[3:0]];
        always @(posedge clk)begin
          if(rst)group_valid<=0;
          else if(map_we)group_valid[wg]<=1'b1;
        end
      end else begin:valid_small
        reg[LINES-1:0] bits;
        assign cvalid_at_idx=bits[idx];
        always @(posedge clk)begin
          if(rst)bits<=0;
          else if(st==S_WAIT && sdr_ack[g])bits[fill_idx]<=1;
        end
      end

      always_ff @(posedge clk) begin
       if(rst) begin st<=S_IDLE;sdr_req[g]<=0;fill_idx<='0;fill_tag<='0; end
       else case(st)
        S_IDLE:if(lookup_stable&&!tagged_hit && !(gp2_mode && l0hit))begin sdr_addr[g]<=SDR_AW'(base_addr[g]+SDR_AW'({req_addr[g][REQ_W-1:3],2'b00}));fill_idx<=idx;fill_tag<=tag;sdr_req[g]<=1;st<=S_WAIT;end
        S_WAIT:if(sdr_ack[g])begin sdr_req[g]<=0;st<=S_IDLE;end
       endcase
      end
    end endgenerate

endmodule

`default_nettype wire

// One common forwarding register serves both physical copies. For each lookup,
// only the newest write can be ambiguous. Any older entry reads normally.
module gp2_validity_mlab_tile_p011 #(parameter AW=4)(
 input wire clk,rst,we,
 input wire [AW-1:0] write_addr,read_addr,
 input wire [15:0] wdata,
 output wire [15:0] read_data,write_data);
 wire [15:0] ram_q[0:1];
 reg [15:0] last_data;
 reg [AW-1:0] last_addr;
 reg last_valid=0;
 always @(posedge clk)begin
   if(rst)last_valid<=0;
   else if(we)begin last_data<=wdata;last_addr<=write_addr;last_valid<=1;end
 end
 assign read_data=last_valid&&last_addr==read_addr?last_data:ram_q[0];
 assign write_data=last_valid&&last_addr==write_addr?last_data:ram_q[1];
 genvar i;
 generate for(i=0;i<2;i=i+1)begin:map_copy
   wire [AW-1:0] addr=i==0?read_addr:write_addr;
   altdpram #(.width(16),.widthad(5),.numwords(32),.intended_device_family("Cyclone V"),
      .ram_block_type("MLAB"),.lpm_type("altdpram"),.use_eab("ON"),
      .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
      .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),.outdata_reg("UNREGISTERED"),
      .read_during_write_mode_mixed_ports("DONT_CARE"),.width_byteena(1)) ram(
      .wren(we&&!rst),.data(wdata),.wraddress({{(5-AW){1'b0}},write_addr}),.inclock(clk),
      .inclocken(1'b1),.rden(1'b1),.rdaddress({{(5-AW){1'b0}},addr}),.wraddressstall(1'b0),
      .rdaddressstall(1'b0),.byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),
      .q(ram_q[i]));
 end endgenerate
endmodule
