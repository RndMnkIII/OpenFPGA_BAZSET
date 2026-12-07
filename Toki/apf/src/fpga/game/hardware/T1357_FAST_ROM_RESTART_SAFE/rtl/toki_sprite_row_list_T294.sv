// T294 original 1989 TAD World MAME sprite descriptor parity.
 // Replaces wrong legacy word0[9] vertical-flip interpretation; source
 // isolated from running T264/T284/T292 fitters.
// Copyright (c) 2026 BAZSET. Independent scanline OAM hit-list builder.
// Input: 256 real MAME-format OAM descriptors in descending index order,
// one valid every 6MHz pixel from toki_video_pipeline's spare RAM slots.
// Output: up to MAX_SPRITES compact, ordered hits for HBlank pixel rasterization.
// This is a source-only bandwidth prototype, NOT guaranteed physical PCB logic.
// Does not render pixels. Under overflow, reports dropped sprites explicitly.
module toki_sprite_row_list_T294 #(
    parameter integer MAX_SPRITES=256,
    parameter integer SYNC_STORAGE=0
)(
    input  wire        clk_sys,reset,
    input  wire        descriptor_valid,
    input  wire [7:0]  descriptor_index,
    input  wire [8:0]  descriptor_target_line,
    input  wire        screen_flip,
    input  wire [15:0] descriptor_word0,descriptor_word1,
                       descriptor_word2,descriptor_word3,
    output reg         row_ready,
    output reg  [8:0]  row_line,
    output reg  [8:0]  row_count,
    output reg  [8:0]  detected_hits,dropped_hits,
    output reg  [8:0]  order_errors,
    input  wire [8:0]  read_line,
    input  wire [8:0]  read_index,
    input wire [8:0] read_ahead_index,
    output wire        read_valid,
    output wire [7:0]  read_sprite_index,
    output wire [15:0] read_word0,read_word1,read_word2,read_word3
);
    reg [7:0] expected_index;
    wire attribute_valid;
    wire [12:0] unused_tile;
    wire [3:0] unused_bank;
    wire signed [9:0] sx,sy;
    wire flipx,flipy;
    toki_sprite_attributes_T277 attrs(
        .w0(descriptor_word0),.w1(descriptor_word1),
        .w2(descriptor_word2),.w3(descriptor_word3),
        .screen_flip(screen_flip),.valid(attribute_valid),
        .tile_index(unused_tile),.palette_bank(unused_bank),
        .sprite_x(sx),.sprite_y(sy),.flip_x(flipx),.flip_y(flipy)
    );
    wire signed [10:0] dy=$signed({2'b00,descriptor_target_line})-$signed({sy[9],sy});
    // A 16-pixel sprite outside the horizontal viewport cannot write any visible pen.
    wire x_intersects=(sx >= -10'sd15) && (sx <= 10'sd255);
    wire line_hit=attribute_valid && dy>=0 && dy<11'sd16 && x_intersects;
    always @(posedge clk_sys)begin
        if(reset)begin
            row_ready<=1'b0;row_line<=9'd0;row_count<=9'd0;
            detected_hits<=9'd0;dropped_hits<=9'd0;
            order_errors<=9'd0;expected_index<=8'd255;
        end else if(descriptor_valid)begin
            if(descriptor_index==8'd255)begin
                row_line<=descriptor_target_line;
                row_count<=line_hit ? 9'd1 : 9'd0;
                detected_hits<=line_hit ? 9'd1 : 9'd0;
                dropped_hits<=9'd0;
                order_errors<=9'd0;
                row_ready<=1'b0;
                expected_index<=8'd254;
            end else begin
                if(descriptor_index!=expected_index ||
                    descriptor_target_line!=row_line) order_errors<=order_errors+9'd1;
                expected_index<=descriptor_index-8'd1;
                if(line_hit)begin
                    detected_hits<=detected_hits+9'd1;
                    if(row_count<MAX_SPRITES)begin
                        row_count<=row_count+9'd1;
                    end else dropped_hits<=dropped_hits+9'd1;
                end
                if(descriptor_index==8'd0)row_ready<=1'b1;
            end
        end
    end
    localparam AW=$clog2(MAX_SPRITES);
    wire write_enable=!reset&&descriptor_valid&&line_hit&&(descriptor_index==255||row_count<MAX_SPRITES);
    wire [AW-1:0] write_index=descriptor_index==255 ? {AW{1'b0}} : row_count[AW-1:0];
    wire [71:0] write_record={descriptor_index,descriptor_word0,descriptor_word1,descriptor_word2,descriptor_word3};
    wire [71:0] read_record;
    wire address_match;
    generate if(SYNC_STORAGE==0)begin : old
      reg [71:0] mem[0:MAX_SPRITES-1];
      always @(posedge clk_sys)if(write_enable)mem[write_index]<=write_record;
      assign read_record=mem[read_index];
      assign address_match=1'b1;
    end else begin : sync
      reg [8:0] addr_q;
      always @(posedge clk_sys)addr_q<=read_ahead_index;
      toki_sprite_descriptor_ram_T1147 #(.DEPTH(MAX_SPRITES),.AW(AW)) ram(
        .clk(clk_sys),.wr_en(write_enable),.wr_addr(write_index),.wr_data(write_record),
        .rd_addr(read_ahead_index[AW-1:0]),.rd_data(read_record));
      assign address_match=addr_q==read_index;
    end endgenerate
    assign read_valid=row_ready&&row_line==read_line&&read_index<row_count&&address_match;
    assign {read_sprite_index,read_word0,read_word1,read_word2,read_word3}=read_valid?read_record:72'd0;
endmodule
module toki_sprite_descriptor_ram_T1147 #(parameter DEPTH=64,AW=6)(
 input wire clk,wr_en,input wire [AW-1:0] wr_addr,rd_addr,
 input wire [71:0] wr_data,output reg [71:0] rd_data);
 (* ramstyle="M10K" *) reg [71:0] mem[0:DEPTH-1];
 always @(posedge clk)rd_data<=mem[rd_addr];
 always @(posedge clk)if(wr_en)mem[wr_addr]<=wr_data;
endmodule
