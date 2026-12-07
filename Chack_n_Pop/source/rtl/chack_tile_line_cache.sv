// SPDX-License-Identifier: GPL-3.0-or-later
// Chack'n Pop tile line prefetch, genuine MAME 0.289 tile lookup.
// Builds next 256-pixel raw scanline into opposite bank.
// Char ROM lane service only one byte per 8x48MHz cycles.
// Two drain strobes after changing char_addr avoid stale TDM reads.
// 32 tiles x (6 ROM slots * 8 + 8 paint) = ~1792 clocks/line,
// under provisional 3168 system clocks/line. No gameplay clock changes.
module chack_tile_line_cache #(parameter bit SYNC_TILE_RAM=0)(
 input logic clk_sys,
 input logic reset,
 input logic line_start,
 input logic [7:0] target_raw_y,
 input logic [7:0] gfxmode,
 output logic [9:0] tile_ram_addr,
 input logic [7:0] tile_ram_data,
 input logic [7:0] attr_color1,attr_color2,
 output logic [13:0] char_rom_addr,
 input logic [7:0] char_rom_data,
 input logic char_rom_strobe,
 input logic [7:0] query_x,query_raw_y,
 output logic [4:0] query_tile, // {color[2:0],pixel_pen[1:0]}
 output logic line_ready,
 input logic tile_ram_data_valid // used only when SYNC_TILE_RAM=1
);
 localparam [2:0] IDLE=0,LOAD=1,FETCH0=2,FETCH1=3,PAINT=4,DONE=5;
 logic [2:0] state=IDLE;
 logic [4:0] tile_idx=0;
 logic [2:0] wait_strobes=0,paint_px=0;
 logic [9:0] code_reg;
 logic [2:0] color_reg;
 logic [7:0] plane0=0,plane1=0;
 logic plane_sel=0;
 logic [7:0] row_y;
 // Flattened dual-bank storage: infer M10K for synchronous output reads.
 (* ramstyle="M10K" *) logic [4:0] tile_line [0:511];
 assign row_y=gfxmode[1] ? ~target_raw_y : target_raw_y;
 // Prefetch at the preceding edge before the original LOAD consumes data.
 // Async default retains the exact original interface address timing.
 wire [4:0] read_idx = !SYNC_TILE_RAM ? tile_idx :
     line_start ? 5'd0 :
     (state==PAINT && paint_px==3'd7 && tile_idx!=5'd31) ?
        tile_idx+5'd1 : tile_idx;
 wire [4:0] physical_tile_col=gfxmode[0] ? ~read_idx : read_idx;
 assign tile_ram_addr={row_y[7:3],physical_tile_col};
 wire [9:0] tile_code=(gfxmode[7] ? 10'h200 : 10'h000)
     | ((gfxmode[5] && tile_ram_data>=8'hc0)
          ? ({2'd0,tile_ram_data}+10'h0c0)
          : {2'd0,tile_ram_data});
 wire [2:0] tile_color=(tile_ram_data==8'h74 ? attr_color1 : attr_color2)&8'h07;
 assign char_rom_addr={plane_sel,code_reg,3'b000}+{11'd0,row_y[2:0]};
 // Synchronous output query; verify native CE pixel timing.
 always_ff @(posedge clk_sys) query_tile<=tile_line[{query_raw_y[0],query_x}];
 wire [2:0] bit_sel=gfxmode[0] ? paint_px : ~paint_px;
 wire [1:0] pixel_pen={plane0[bit_sel],plane1[bit_sel]};
 wire [7:0] output_x={tile_idx,paint_px};
 always_ff @(posedge clk_sys) begin
   if(reset)begin
     state<=IDLE;tile_idx<=0;wait_strobes<=0;paint_px<=0;
     code_reg<=0;color_reg<=0;plane_sel<=0;
     plane0<=0;plane1<=0;line_ready<=0;
   end else if(line_start)begin
     state<=LOAD;tile_idx<=0;line_ready<=0;
   end else case(state)
     IDLE:;
     LOAD:if(!SYNC_TILE_RAM || tile_ram_data_valid)begin
       code_reg<=tile_code;
       color_reg<=tile_color;
       plane_sel<=0;
       wait_strobes<=0;
       state<=FETCH0;
     end
     FETCH0:if(char_rom_strobe)begin
       if(wait_strobes==3'd2)begin
         plane0<=char_rom_data;plane_sel<=1;
         wait_strobes<=0;state<=FETCH1;
       end else wait_strobes<=wait_strobes+3'd1;
     end
     FETCH1:if(char_rom_strobe)begin
       if(wait_strobes==3'd2)begin
         plane1<=char_rom_data;paint_px<=0;state<=PAINT;
       end else wait_strobes<=wait_strobes+3'd1;
     end
     PAINT:begin
       tile_line[{target_raw_y[0],output_x}]<={color_reg,pixel_pen};
       if(paint_px==3'd7)begin
         if(tile_idx==5'd31)begin state<=DONE;line_ready<=1;end
         else begin tile_idx<=tile_idx+5'd1;state<=LOAD;end
       end else paint_px<=paint_px+3'd1;
     end
     DONE:;
     default:state<=IDLE;
   endcase
 end
endmodule
