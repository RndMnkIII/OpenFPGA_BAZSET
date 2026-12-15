// DR-B183 actual selected Diamond Run original sprite scanline renderer.
// Runtime ROM-free compressed MRA index0 0x44000..0x63fff -> two 16K M10Ks.
// MAME sprite ROM region halves 0x00000..0x03fff and 0x10000..0x13fff
// have bytes, all remaining bytes are 0xff. Checked byte-perfect in B182.
// MAME: CPU sprite area 1e00..1fff, 3c00 DMA, 128 desc reverse priority.
// Pipeline draws y+2 while line y is displayed. 48MHz / 6MHz x 384
// gives 3072 clocks per line; guaranteed worst case 256+128*18 <3072.
// Does not generate ANY embedded original ROM data.
module diamrun_native_sprite_line_sync_exp(
 input wire clk,reset,pxl_cen,
 input wire [8:0] hpos,vpos,
 input wire [15:0] cpu_addr,
 input wire [7:0] cpu_wdata,
 input wire live_write,copy_request,
 input wire ioctl_rom,ioctl_wr,
 input wire [25:0] ioctl_addr,
 input wire [7:0] ioctl_dout,
 output wire [7:0] palette_index,
 output wire opaque,
 output reg copy_busy,
 output wire sprite_rom_valid,
 output reg overrun,
 output reg [31:0] snapshot_count
);
 localparam [25:0] SPR_FIRST=26'h44000,SPR_LAST=26'h63fff;
 (* ramstyle="M10K" *) reg [7:0] rom_lo [0:16383];
 (* ramstyle="M10K" *) reg [7:0] rom_hi [0:16383];
 reg [7:0] rlo,rhi;
 reg [25:0] expected_addr=26'd0;
 reg rom_loading=1'b0,rom_error=1'b0,rom_complete=1'b0;
 wire spr_wr=ioctl_rom && ioctl_wr && ioctl_addr>=SPR_FIRST && ioctl_addr<=SPR_LAST;
 wire [16:0] rom_rel=ioctl_addr[16:0]-SPR_FIRST[16:0];
 // io host may continue downloading other ROM regions after sprite copy.
 assign sprite_rom_valid=rom_complete && !rom_error && !ioctl_rom;
 // DR-B184: unconditional registered read in the SAME always block as
 // synchronous write. Quartus 17 rejected B183's read buried in the
 // state machine as "asynchronous ROM" (276003 register overflow).
 // Pending coordinates/bit selectors are registered alongside this read.
 always @(posedge clk) begin
   rlo<=rom_lo[next_byte_addr[13:0]];
   rhi<=rom_hi[next_byte_addr[13:0]];
   if(spr_wr) begin
     if(ioctl_addr>=26'h44000 && ioctl_addr<=26'h47fff)
       rom_lo[ioctl_addr[13:0]]<=ioctl_dout;
     if(ioctl_addr>=26'h54000 && ioctl_addr<=26'h57fff)
       rom_hi[ioctl_addr[13:0]]<=ioctl_dout;
     if(ioctl_addr==SPR_FIRST) begin
       rom_loading<=1'b1;
       rom_error<=1'b0;
       rom_complete<=1'b0;
       expected_addr<=SPR_FIRST+26'd1;
     end else if(!rom_loading || rom_error || ioctl_addr!=expected_addr) begin
       rom_error<=1'b1;
       rom_complete<=1'b0;
     end else if(ioctl_addr==SPR_LAST) begin
       rom_loading<=1'b0;
       rom_complete<=1'b1;
     end else expected_addr<=expected_addr+26'd1;
   end
 end

 // Experimental Pocket synchronous live RAM and packed descriptor RAM.
 // Preserve B183 exact DMA 512-cycle semantics and pixel FSM schedule.
 // 512x8 live RAM, two 128x32 snapshot banks. Always one displayed,
 // one written; each descriptor assembled one byte per original DMA cycle.
 (* ramstyle="M10K" *) reg [7:0] live [0:511];
 (* ramstyle="M10K" *) reg [31:0] snap0 [0:127];
 (* ramstyle="M10K" *) reg [31:0] snap1 [0:127];
 reg [8:0] dma_idx;
 reg displayed_bank=1'b0,publish_pending=1'b0,snapshot_valid=1'b0;
 wire line_wrap=pxl_cen && hpos==9'd383;
 reg [6:0] object_index;
 // Live RAM prefetch exactly one DMA byte ahead. Explicit forwarding
 // makes previous-edge writes visible at the next copy edge, matching
 // B183 asynchronous old-value same-edge behavior without RAM RDW dependence.
 wire [8:0] live_read_addr=copy_busy ? dma_idx+9'd1 : 9'd0;
 reg [7:0] live_q, live_forward_data;
 reg live_forward_valid;
 wire live_we=!reset && live_write && cpu_addr[15:9]==7'h0f;
 always @(posedge clk) begin
   live_q <= live[live_read_addr];
   live_forward_valid <= live_we && cpu_addr[8:0]==live_read_addr;
   live_forward_data <= cpu_wdata;
   if(live_we) live[cpu_addr[8:0]]<=cpu_wdata;
 end
 wire [7:0] copy_byte=live_forward_valid ? live_forward_data : live_q;
 reg [7:0] copy_code,copy_attr,copy_sy;
 wire desc_we=!reset && copy_busy && dma_idx[1:0]==2'd3;
 wire [31:0] copy_word={copy_byte,copy_sy,copy_attr,copy_code};
 // Address lookahead at all three predecessors of SELECT: last CLEAR,
 // skipped descriptor in SELECT, and final FLUSH. Zero added FSM cycles.
 wire take_sprite=sprite_row_intersects && snapshot_valid && sprite_rom_valid;
 wire next_desc=(state==SELECT && !take_sprite && object_index!=7'd0) ||
                (state==FLUSH && object_index!=7'd0);
 wire [6:0] desc_read_addr=(state==CLEAR && clear_x==8'd255) ? 7'd127 :
                           next_desc ? object_index-7'd1 : object_index;
 reg [31:0] snap0_q,snap1_q;
 always @(posedge clk) begin
   snap0_q <= snap0[desc_read_addr];
   if(desc_we && displayed_bank) snap0[dma_idx[8:2]]<=copy_word;
 end
 always @(posedge clk) begin
   snap1_q <= snap1[desc_read_addr];
   if(desc_we && !displayed_bank) snap1[dma_idx[8:2]]<=copy_word;
 end
 wire [31:0] desc=displayed_bank ? snap1_q : snap0_q;
 wire [7:0] code_live=desc[7:0],attr_live=desc[15:8];
 wire [7:0] sy_live=desc[23:16],sx_live=desc[31:24];
 always @(posedge clk) begin
   if(reset) begin
     copy_busy<=1'b0;
     dma_idx<=0;
     publish_pending<=1'b0;
     displayed_bank<=1'b0;
     snapshot_valid<=1'b0;
     snapshot_count<=0;
   end else begin
     if(copy_request && !copy_busy && !publish_pending) begin
       copy_busy<=1'b1;
       dma_idx<=0;
     end
     if(copy_busy) begin
       case(dma_idx[1:0])
          2'd0:copy_code<=copy_byte;
          2'd1:copy_attr<=copy_byte;
          2'd2:copy_sy<=copy_byte;
          default: ;
       endcase
       if(dma_idx==9'd511) begin
         copy_busy<=1'b0;
         publish_pending<=1'b1;
       end else dma_idx<=dma_idx+9'd1;
     end
     if(line_wrap && publish_pending) begin
       displayed_bank<=!displayed_bank;
       publish_pending<=1'b0;
       snapshot_valid<=1'b1;
       snapshot_count<=snapshot_count+32'd1;
     end
   end
 end

 // Alternate 256 pixel palette-index scanline buffers. Transparent=00.
 reg [7:0] pix0 [0:255],pix1 [0:255];
 reg present0=1'b0,present1=1'b0;
 reg display_bank=1'b0;
 wire [7:0] readpix=display_bank ? pix1[hpos[7:0]] : pix0[hpos[7:0]];
 assign palette_index=readpix;
 assign opaque=snapshot_valid && sprite_rom_valid &&
               (display_bank ? present1:present0) && readpix!=8'h00 &&
               hpos < 9'd256;
 reg [8:0] target_y;
 localparam [2:0] IDLE=3'd0,CLEAR=3'd1,SELECT=3'd2,
                  PIXEL=3'd3,FLUSH=3'd4,DONE=3'd5;
 reg [2:0] state=IDLE;
 reg [7:0] clear_x;
 reg [3:0] pixel_col,req_bit_x;
 reg [7:0] sprite_attr;
 reg [9:0] sprite_index;
 reg [3:0] sprite_row;
 reg signed [10:0] sprite_origin_x;
 reg signed [10:0] pending_x;
 reg [1:0] pending_color;
 reg pending_valid=1'b0;
 wire signed [10:0] cur_x=sprite_origin_x+$signed({7'd0,pixel_col});
 wire [3:0] req_x=sprite_attr[2] ? ~pixel_col:pixel_col;
 wire [15:0] next_byte_addr={sprite_index[9:0],6'b0}+
             {11'b0,sprite_row,1'b0}+
             (req_x[3] ? 16'd32:16'd0)+(req_x[2] ? 16'd1:16'd0);
 wire [2:0] bit_hi=3'd7-{1'b0,req_bit_x[1:0]};
 wire [2:0] bit_lo=3'd3-{1'b0,req_bit_x[1:0]};
 reg absent_delayed=1'b0;
 wire [7:0] use_hi=absent_delayed ? 8'hff : rhi;
 wire [7:0] use_lo=absent_delayed ? 8'hff : rlo;
 wire [3:0] rom_pen={use_hi[bit_lo],use_hi[bit_hi],
                     use_lo[bit_lo],use_lo[bit_hi]};
 wire signed [10:0] origin_y=$signed({3'b0,sy_live});
 wire signed [10:0] rel_y=$signed({2'b0,target_y})-origin_y;
 wire sprite_row_intersects=(rel_y>=11'sd0 && rel_y<11'sd16);
 wire signed [10:0] native_x=$signed({3'b0,sx_live})-
                          (attr_live[0] ? 11'sd256:11'sd0);
 // State transitions and painter. Every PIXEL cycle writes previous
 // registered ROM read while launching next pixel's synchronous ROM read.
 always @(posedge clk) begin
   if(reset) begin
     state<=IDLE;present0<=1'b0;present1<=1'b0;
     display_bank<=1'b0;clear_x<=0;target_y<=0;
     object_index<=7'd127;pending_valid<=1'b0;
     overrun<=1'b0;
   end else begin
     if(line_wrap) begin
       // The just completed painter buffer becomes the line being displayed.
       display_bank<=!display_bank;
       // New work buffer after swap is the previous display buffer.
       if(display_bank)present1<=1'b0;
       else present0<=1'b0;
       // Draw two lines beyond old vpos: now showing y+1, prepare y+2.
       target_y<=vpos>=9'd260 ? vpos-9'd260 : vpos+9'd2;
       clear_x<=0;
       state<=CLEAR;
       pending_valid<=1'b0;
       if(state!=DONE && state!=IDLE)overrun<=1'b1;
     end else case(state)
       IDLE: ;
       CLEAR: begin
         // Work bank is OPPOSITE the line currently displayed.
         if(display_bank)pix0[clear_x]<=0;
         else pix1[clear_x]<=0;
         if(clear_x==8'd255)begin
           object_index<=7'd127;
           state<=SELECT;
         end else clear_x<=clear_x+8'd1;
       end
       SELECT: begin
         if(sprite_row_intersects && snapshot_valid && sprite_rom_valid) begin
           sprite_index<={attr_live[7:6],code_live};
           sprite_attr<=attr_live;
           sprite_row<=attr_live[3] ? ~rel_y[3:0] : rel_y[3:0];
           sprite_origin_x<=native_x;
           pixel_col<=0;
           pending_valid<=1'b0;
           state<=PIXEL;
         end else if(object_index==7'd0) state<=DONE;
         else object_index<=object_index-7'd1;
       end
       PIXEL: begin
         if(pending_valid && rom_pen!=4'hf &&
            pending_x>=11'sd0 && pending_x<11'sd256) begin
           if(display_bank)
             pix0[pending_x[7:0]]<={2'b01,pending_color,rom_pen};
           else pix1[pending_x[7:0]]<={2'b01,pending_color,rom_pen};
         end
         // One synchronous M10K cycle: read current request, commit
         // the previous pixel on the following PIXEL/FLUSH clock.
         absent_delayed<=|sprite_index[9:8];
         req_bit_x<=req_x;
         pending_x<=cur_x;
         pending_color<=sprite_attr[5:4];
         pending_valid<=1'b1;
         if(pixel_col==4'd15)state<=FLUSH;
         else pixel_col<=pixel_col+4'd1;
       end
       FLUSH: begin
         if(pending_valid && rom_pen!=4'hf &&
            pending_x>=11'sd0 && pending_x<11'sd256) begin
           if(display_bank)
             pix0[pending_x[7:0]]<={2'b01,pending_color,rom_pen};
           else pix1[pending_x[7:0]]<={2'b01,pending_color,rom_pen};
         end
         pending_valid<=1'b0;
         if(object_index==7'd0)state<=DONE;
         else begin object_index<=object_index-7'd1;state<=SELECT;end
       end
       DONE:begin
         if(display_bank)present0<=1'b1;
         else present1<=1'b1;
         state<=IDLE;
       end
       default:state<=IDLE;
     endcase
   end
 end
endmodule
