// T808 ORIGINAL WORLD T419 synced MLAB with oneclock valid mask invalidation. SOURCE ONLY.
// Copyright (c) 2026 BAZSET. Original TAD World 1989.
// T330 two-bank original MAME sprite row RGB-ahead compositor.
// Original T295 single-bank cleared line_ready for row V+1 while
// BG/FG text was still rendering row V. THIS CAUSES SPRITE DROPOUT.
// Two independent 256px banks preserve row V until next row V+1
// fully published, while rendering V+2 into alternating bank.
// No fake ROM data and no borrowed third party core RTL.
module toki_sprite_linebuffer_T330 #(parameter integer WIDE_DRAW=0) (
 input wire clk_sys,reset,
 input wire begin_fill,
 input wire [8:0] fill_line,
 output reg clear_done,
 output reg clearing,
 input wire write_pixel,
 input wire [7:0] write_x,
 input wire [3:0] write_pen,write_bank,
 input wire complete_fill,
 output wire line_ready,
 output wire [8:0] completed_line,
 input wire [8:0] display_line,
 input wire [7:0] read_x,
 output wire sprite_present,
 output wire [3:0] sprite_pixel,sprite_bank,
 input wire [3:0] group_write_valid,
 input wire [7:0] group_write_x,
 input wire [15:0] group_write_pens,
 input wire [3:0] group_write_bank,
 output reg [15:0] dropped_during_clear
);

 // Original World sprite pixel presentation validity: only 512 bits
 // of independent banked flip-flops, not a framebuffer/ROM memory.
 // Single clock clears newly selected INACTIVE bank, old bank stays.

 reg ready_a=0,ready_b=0;
 reg [8:0] line_a=0,line_b=0;
 reg fill_bank=0;
 assign line_ready=fill_bank?ready_b:ready_a;
 assign completed_line=fill_bank?line_b:line_a;
 wire match_a=ready_a && (line_a==display_line);
 wire match_b=ready_b && (line_b==display_line);
 wire sel_a=match_a;
 wire sel_b=!match_a && match_b;
 // Stage one sysclock (1/10 of 6MHz pixel time) as Quartus MLAB read.
 // The renderer pixel_x is stable for ten sysclocks at each CE_PIXEL.
 // Current-display-bank qualification remains the original line match.
 wire [7:0] rgb_a_q,rgb_b_q;
 wire valid_a_q,valid_b_q;
 wire [7:0] sample=sel_a?rgb_a_q:rgb_b_q;
 wire valid_sample=(sel_a && valid_a_q) ||
                   (sel_b && valid_b_q);
 assign sprite_present=(sel_a||sel_b) && valid_sample &&
                       sample[3:0]!=4'hf;
 assign sprite_pixel=sprite_present?sample[3:0]:4'hf;
 assign sprite_bank=sprite_present?sample[7:4]:4'h0;
 // T412: The line RAM's pixel writes have NO combinational reset/status
 // dependency. The parent renderer and line_ready flags still reset.
 // After reset, *every* valid bit is cleared by the existing mandatory
 // 256-cycle begin_fill pass before either bank can be marked ready.
 // This allows a stale write during reset, but it cannot ever display.
 // T411 worst intra-60MHz path was status[0] -> rgb_a MLAB pixel cell,
 // not the pen decoding; remove this replicated write-enable dependency.
 // Fast original World validity invalidation keeps the registered MLAB
 // pixel data path unchanged: no reset or status on rgb_a/rgb_b writes.
 // fill_bank is old bank at begin_fill, so we clear the OPPOSITE bank.
 genvar lane;
 generate if(WIDE_DRAW==0)begin : narrow
   (* ramstyle="MLAB" *) reg [7:0] rgb_a[0:255],rgb_b[0:255];
   reg [255:0] valid_a=0,valid_b=0;
   reg [7:0] qa,qb;
   reg va,vb;
   assign rgb_a_q=qa;assign rgb_b_q=qb;assign valid_a_q=va;assign valid_b_q=vb;
   always @(posedge clk_sys)begin
     qa<=rgb_a[read_x];qb<=rgb_b[read_x];va<=valid_a[read_x];vb<=valid_b[read_x];
     if(begin_fill)begin if(fill_bank)valid_a<=0;else valid_b<=0;end
     else if(!clearing && write_pixel && write_pen!=4'hf)begin
       if(fill_bank)begin rgb_b[write_x]<={write_bank,write_pen};valid_b[write_x]<=1;end
       else begin rgb_a[write_x]<={write_bank,write_pen};valid_a[write_x]<=1;end
     end
   end
 end else begin : wide
   wire [31:0] qa,qb;wire [3:0] va,vb;
   reg [1:0] read_lane;
   always @(posedge clk_sys)read_lane<=read_x[1:0];
   assign rgb_a_q=qa[8*read_lane+:8];assign rgb_b_q=qb[8*read_lane+:8];
   assign valid_a_q=va[read_lane];assign valid_b_q=vb[read_lane];
   for(lane=0;lane<4;lane=lane+1)begin : pixels
     localparam [1:0] LANE=lane;
     // Consecutive group pixels always address distinct modulo-4 banks.
     wire [1:0] offset=LANE-group_write_x[1:0];
     wire [7:0] wx=group_write_x+{6'b0,offset};
     wire [3:0] pen=group_write_pens[4*offset+:4];

     reg [63:0] valid_a=0,valid_b=0;
     wire [7:0] a,b;reg v_a,v_b;
     wire lane_write=!begin_fill&&!clearing&&group_write_valid[offset]&&pen!=4'hf;
     toki_sprite_line_ram_T1138 bank_a(.clk(clk_sys),.rd_addr(read_x[7:2]),.rd_data(a),
       .wr_en(lane_write&&!fill_bank),.wr_addr(wx[7:2]),.wr_data({group_write_bank,pen}));
     toki_sprite_line_ram_T1138 bank_b(.clk(clk_sys),.rd_addr(read_x[7:2]),.rd_data(b),
       .wr_en(lane_write&&fill_bank),.wr_addr(wx[7:2]),.wr_data({group_write_bank,pen}));
     assign qa[8*lane+:8]=a;assign qb[8*lane+:8]=b;assign va[lane]=v_a;assign vb[lane]=v_b;
     always @(posedge clk_sys)begin

       v_a<=valid_a[read_x[7:2]];v_b<=valid_b[read_x[7:2]];
       if(begin_fill)begin if(fill_bank)valid_a<=0;else valid_b<=0;end
       else if(!clearing&&group_write_valid[offset]&&pen!=4'hf)begin
         if(fill_bank)begin valid_b[wx[7:2]]<=1;end
         else begin valid_a[wx[7:2]]<=1;end
       end
     end
   end
 end endgenerate
 always @(posedge clk_sys)begin
  if(reset)begin
   ready_a<=0;ready_b<=0;
   line_a<=0;line_b<=0;
   fill_bank<=0;
   clear_done<=0;clearing<=0;
   dropped_during_clear<=0;
  end else begin
   clear_done<=0;
   if(begin_fill)begin
    fill_bank<=~fill_bank;
    clearing<=1;
    if(fill_bank)begin
     ready_a<=0;line_a<=fill_line;
    end else begin
     ready_b<=0;line_b<=fill_line;
    end
   end else if(clearing)begin
    // All 256 inactive-bank valid bits were cleared in the begin_fill
    // launch clock; one full 60MHz cycle for registered clear_done.
    if((WIDE_DRAW!=0)?(|group_write_valid):write_pixel)dropped_during_clear<=dropped_during_clear+1'b1;
    clearing<=0;clear_done<=1;
   end else begin
   // T412 storage writes are in the independent always block above.
    if(complete_fill)begin
     if(fill_bank)ready_b<=1;
     else ready_a<=1;
    end
   end
  end
 end
endmodule

module toki_sprite_line_ram_T1138(input wire clk,input wire [5:0] rd_addr,
 output reg [7:0] rd_data,input wire wr_en,input wire [5:0] wr_addr,input wire [7:0] wr_data);
 (* ramstyle="MLAB" *) reg [7:0] mem[0:63];
 always @(posedge clk)rd_data<=mem[rd_addr];
 always @(posedge clk)if(wr_en)mem[wr_addr]<=wr_data;
endmodule
