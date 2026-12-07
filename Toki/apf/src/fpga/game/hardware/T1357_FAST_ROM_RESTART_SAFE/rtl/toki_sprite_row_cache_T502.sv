// T766 SOURCE-ONLY CORRECTION, NOT COMPILED INTO FROZEN T618 RBF.
// Copyright (c) 2026 BAZSET. Independent 4-word/sprite-row cache.
// Original Toki 16x16 four-plane packed graphics use exactly FOUR 16-bit
// ROM words per sprite scanline (x groups 0..3,4..7,8..11,12..15).
// 64 descriptors x 4 words x 16 bits = 4096 bits, small local FPGA storage.
// Stage the four words while OAM for the NEXT line is being scanned.
// During HBlank the renderer can draw 16 pixels with NO external ROM stalls.
// Prefetch/SDRAM request scheduling is NOT connected in this source prototype.
// An atomic per-line valid-clear prevents stale words from being mistaken as
// current sprite pixels. Caller must not begin a line while still rendering.
// Palette bank, tile Y flip and OAM order remain separate subsystems.
module toki_sprite_row_cache_T502 #(
    // Original sprites use MAME's same toki_tilelayout as BG/FG.
    // Both native options must be set=1 after MAME pixel verification.
    parameter integer SWAP_PLANE_PAIRS=1,
    parameter integer REVERSE_NIBBLE_BITS=1,
    parameter integer SYNC_BANKS=0,
    parameter integer SEQUENTIAL_FILL=0
)(
    input  wire        clk_sys,reset,
    input  wire        begin_new_line,
    input  wire        fill_valid,
    input  wire [7:0]  fill_slot,
    input  wire [1:0]  fill_word_select,
    input  wire [15:0] fill_word,
    input  wire [7:0]  read_slot,
    input wire [7:0] read_ahead_slot,
    input  wire [3:0]  read_local_x,
    output wire        pixel_valid,
    output wire [3:0]  pixel_pen,
    output reg  [15:0] fill_count,
    output wire [15:0] group_pens,
    output reg  [15:0] invalid_reads
);

    wire word_is_valid;
    wire [1:0] selected=read_local_x[3:2];
    wire [9:0] loc={read_slot,selected};
    wire [15:0] selected_word;
    wire slot_match;
    genvar bank_no;
    generate if(SYNC_BANKS==0)begin : old
      reg [15:0] words[0:1023];
      assign selected_word=words[loc];
      assign slot_match=1'b1;
      always @(posedge clk_sys)if(fill_valid)words[{fill_slot,fill_word_select}]<=fill_word;
    end else begin : sync
      wire [63:0] row_q;
      reg [7:0] slot_q;
      always @(posedge clk_sys)slot_q<=read_ahead_slot;
      assign selected_word=row_q[16*selected+:16];
      assign slot_match=slot_q==read_slot;
      for(bank_no=0;bank_no<4;bank_no=bank_no+1)begin : bank
        toki_sprite_row_ram_T1141 ram(.clk(clk_sys),.rd_addr(read_ahead_slot),.rd_data(row_q[16*bank_no+:16]),
          .wr_en(fill_valid&&fill_word_select==bank_no),.wr_addr(fill_slot),.wr_data(fill_word));
      end
    end endgenerate
    wire [3:0] b=(REVERSE_NIBBLE_BITS!=0) ?
        {2'b0,read_local_x[1:0]} :
        {2'b0,(2'd3-read_local_x[1:0])};
    assign pixel_valid=slot_match&&word_is_valid;
    wire [3:0] legacy_pen={selected_word[b+4],selected_word[b+0],
         selected_word[b+12],selected_word[b+8]};
    assign pixel_pen=pixel_valid ? ((SWAP_PLANE_PAIRS!=0) ?
        {legacy_pen[1:0],legacy_pen[3:2]} : legacy_pen) : 4'hf;
    // Four pens from the same fetched ROM word, in source X order.
    genvar k;
    generate
    for(k=0;k<4;k=k+1)begin : group_decode
      localparam integer B=(REVERSE_NIBBLE_BITS!=0)?k:3-k;
      wire [3:0] lp={selected_word[B+4],selected_word[B],selected_word[B+12],selected_word[B+8]};
      assign group_pens[4*k+:4]=pixel_valid?((SWAP_PLANE_PAIRS!=0)?{lp[1:0],lp[3:2]}:lp):4'hf;
    end
    endgenerate
    generate if(SEQUENTIAL_FILL!=0) begin : sequential_validity
      // Native T312 always writes slot0/word0 .. slot255/word3 in order.
      // The already maintained fill counter is the validity frontier.
      // Fail closed on any unexpected hole, duplicate or out-of-order fill.
      reg sequence_error=0;
      wire [9:0] fill_loc={fill_slot,fill_word_select};
      assign word_is_valid=!sequence_error&&({6'd0,loc}<fill_count);
      always @(posedge clk_sys)begin
        if(reset||begin_new_line)sequence_error<=0;
        else if(fill_valid&&(fill_count>=16'd1024||{6'd0,fill_loc}!=fill_count))
          sequence_error<=1;
      end
    end else begin : arbitrary_validity
      reg [3:0] word_valid[0:255];
      integer i;
      assign word_is_valid=word_valid[read_slot][selected];
      always @(posedge clk_sys)begin
        if(reset||begin_new_line)
          for(i=0;i<256;i=i+1)word_valid[i]<=0;
        else if(fill_valid)word_valid[fill_slot][fill_word_select]<=1;
      end
    end endgenerate
    always @(posedge clk_sys)begin
      if(reset)begin fill_count<=0;invalid_reads<=0;end
      else begin
        if(begin_new_line)fill_count<=0;
        else if(fill_valid)fill_count<=fill_count+16'd1;
        if(!pixel_valid)invalid_reads<=invalid_reads+16'd1;
      end
    end
endmodule

module toki_sprite_row_ram_T1141(input wire clk,input wire [7:0] rd_addr,
 output reg [15:0] rd_data,input wire wr_en,input wire [7:0] wr_addr,input wire [15:0] wr_data);
 (* ramstyle="M10K" *) reg [15:0] mem[0:255];
 always @(posedge clk)rd_data<=mem[rd_addr];
 always @(posedge clk)if(wr_en)mem[wr_addr]<=wr_data;
endmodule
