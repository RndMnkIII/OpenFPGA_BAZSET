// T832 original World MAME 1989 genuine T359 1clk BRAM lookahead: isolated source candidate.
// Copyright (c) 2026 BAZSET, original World 1989 TAD.
// T311 synthesized OAM 68000 VBlank bank -> 256 descending sprite
// records per scanline, four registered 16bit words each.
// Reads original T303 dualbank 0x06D800..0x06DFFF through 1clk
// BRAM display port (one word address/read per 2sys clocks).
// No synthetic OAM or generated original World ROM set.
// Scan 256 real descriptors on <= 256*(4*2+1)=2304 sys cycles.
// Source compositor needs separate prefetch+draw scheduling and
// full maximum sprite count bandwidth check.
module toki_world_oam_sdram_row_scanner_T318 #(parameter integer WIDE_OAM=0) (
 input wire clk_sys,reset,
 input wire scan_start,
 input wire [8:0] target_line,
 input wire oam_frame_valid,
 output reg [9:0] oam_display_index,
 input wire [15:0] oam_display_word,
 output reg descriptor_valid,
 output reg [7:0] descriptor_index,
 output reg [8:0] descriptor_line,
 output reg [15:0] descriptor_word0,
 output reg [15:0] descriptor_word1,
 output reg [15:0] descriptor_word2,
 output reg [15:0] descriptor_word3,
 output reg busy,
 output reg done,
 output reg [31:0] scan_clocks,
 output reg [15:0] completed_scans,
 output reg [15:0] rejected_scans,
 output reg error,
 input wire [63:0] oam_display_wide
);
 localparam [2:0] IDLE=0,WAIT_READ=1,SAMPLE=2;
 reg [2:0] state=IDLE;
 reg [1:0] wordsel;
 reg [7:0] sprite_n;
 always @(posedge clk_sys)begin
  if(reset)begin
    state<=IDLE;wordsel<=0;sprite_n<=0;
    oam_display_index<=0;descriptor_valid<=0;
    descriptor_index<=0;descriptor_line<=0;
    descriptor_word0<=0;descriptor_word1<=0;
    descriptor_word2<=0;descriptor_word3<=0;
    busy<=0;done<=0;scan_clocks<=0;
    completed_scans<=0;rejected_scans<=0;error<=0;
  end else begin
    descriptor_valid<=0;done<=0;
    if(busy)scan_clocks<=scan_clocks+1'b1;
    if(scan_start && busy)rejected_scans<=rejected_scans+1'b1;
    case(state)
     IDLE:if(scan_start)begin
       if(!oam_frame_valid)error<=1;
       else begin
         descriptor_line<=target_line;
         sprite_n<=8'd255;wordsel<=0;
         oam_display_index<={8'd255,2'b00};
         busy<=1;scan_clocks<=0;
         state<=WAIT_READ;
       end
     end
     // T832: registered T359 BRAM reads word0 at this edge. We
     // advertise word1 so M10K can fetch it on the very next edge.
     WAIT_READ:begin
       oam_display_index<=WIDE_OAM?{sprite_n-8'd1,2'd0}:{sprite_n,2'd1};
       state<=SAMPLE;
     end
     SAMPLE:if(!oam_frame_valid)begin
       error<=1;busy<=0;state<=IDLE;
     end else if(WIDE_OAM)begin
       {descriptor_word3,descriptor_word2,descriptor_word1,descriptor_word0}<=oam_display_wide;
       descriptor_index<=sprite_n;descriptor_valid<=1;
       if(sprite_n==0)begin
         busy<=0;done<=1;state<=IDLE;completed_scans<=completed_scans+1'b1;
       end else begin
         sprite_n<=sprite_n-8'd1;
         oam_display_index<={sprite_n-8'd2,2'd0};
       end
     end else begin
       case(wordsel)
        0:descriptor_word0<=oam_display_word;
        1:descriptor_word1<=oam_display_word;
        2:descriptor_word2<=oam_display_word;
        3:descriptor_word3<=oam_display_word;
       endcase
       if(wordsel==2'd3)begin
         // T318: data word3 and descriptor-valid registered together.
         // MAME rowlist T294 samples word3 on FOLLOWING posedge,
         // after NBA has published the full 64-bit descriptor.
         // No ninth idle EMIT clock needed for any of 256 sprites.
         descriptor_index<=sprite_n;
         descriptor_valid<=1;
         if(sprite_n==0)begin
           busy<=0;done<=1;state<=IDLE;
           completed_scans<=completed_scans+1'b1;
         end else begin
           sprite_n<=sprite_n-1'b1;wordsel<=0;
           // T359 read at this clock edge gets next sprite word0
           // (set in wordsel2 case). Advertise next sprite word1,
           // allowing the next SAMPLE edge to capture word0.
           oam_display_index<={sprite_n-1'b1,2'd1};
           state<=SAMPLE;
         end
       end else begin
         wordsel<=wordsel+1'b1;
         // Lookahead 1 word into synchronous original OAM bank:
         // wordsel0 sample captures word0, read word1; request word2.
         // wordsel1 sample captures word1, read word2; request word3.
         // wordsel2 sample captures word2, read word3; request next
         // descending sprite word0 (ready for wordsel3 SAMPLE).
         if(wordsel==2'd0) oam_display_index<={sprite_n,2'd2};
         else if(wordsel==2'd1) oam_display_index<={sprite_n,2'd3};
         else oam_display_index<={sprite_n-8'd1,2'd0};
         state<=SAMPLE;
       end
     end

     default:begin
       state<=IDLE;busy<=0;error<=1;
     end
    endcase
  end
 end
endmodule
