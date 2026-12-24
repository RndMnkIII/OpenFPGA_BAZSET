// One-word staging, clipped packed-4bpp row fetcher.
// Memory returns big-endian words: high byte at lower byte address.
// Packed low-nibble-first pixels: [11:8], [15:12], [3:0], [7:4].
// Transparent pen 0 suppresses the write unless opaque; no full tile cache.
// Memory read request valid/ready and reply are independent; 0-cycle reply supported.
module sprite_tile_row_fetch(
 input wire clk,reset,
 input wire cmd_valid,
 output wire cmd_ready,
 input wire [20:0] cmd_row_word_addr,
 input wire [3:0] cmd_first_col,cmd_last_col,
 input wire [8:0] cmd_first_x,
 input wire [5:0] cmd_palette_group,
 input wire cmd_opaque,cmd_zero,
 output wire mem_valid,
 output wire [20:0] mem_word_addr,
 input wire mem_ready,mem_reply,
 input wire [15:0] mem_rdata,
 output wire pixel_valid,
 input wire pixel_ready,
 output wire [8:0] pixel_x,
 output wire [9:0] pixel_palette_addr,
 output reg done
);
 localparam IDLE=2'd0,REQUEST=2'd1,WAIT_REPLY=2'd2,STREAM=2'd3;
 reg [1:0] state;
 reg [20:0] base_addr;
 reg [3:0] col,last_col;
 reg [8:0] x;
 reg [5:0] palette_group;
 reg opaque,zero_tile;
 reg [15:0] word_data;
 reg [3:0] pen;
 always_comb begin
  case(col[1:0])
   2'd0:pen=word_data[11:8];
   2'd1:pen=word_data[15:12];
   2'd2:pen=word_data[3:0];
   default:pen=word_data[7:4];
  endcase
 end
 assign cmd_ready=state==IDLE;
 assign mem_valid=state==REQUEST;
 assign mem_word_addr=base_addr+{19'b0,col[3:2]};
 assign pixel_valid=(state==STREAM)&&(opaque||pen!=0);
 assign pixel_x=x;
 assign pixel_palette_addr={palette_group,pen};
 always @(posedge clk)begin
  if(reset)begin
   state<=IDLE;base_addr<=0;col<=0;last_col<=0;x<=0;palette_group<=0;opaque<=0;zero_tile<=0;word_data<=0;done<=0;
  end else begin
   done<=0;
   case(state)
    IDLE:if(cmd_valid)begin
     if(cmd_first_col>cmd_last_col||(cmd_zero&&!cmd_opaque))done<=1;
     else begin
      base_addr<=cmd_row_word_addr;col<=cmd_first_col;last_col<=cmd_last_col;x<=cmd_first_x;
      palette_group<=cmd_palette_group;opaque<=cmd_opaque;zero_tile<=cmd_zero;
      if(cmd_zero)begin word_data<=0;state<=STREAM;end
      else state<=REQUEST;
     end
    end
    REQUEST:if(mem_ready)begin
     if(mem_reply)begin word_data<=mem_rdata;state<=STREAM;end
     else state<=WAIT_REPLY;
    end
    WAIT_REPLY:if(mem_reply)begin word_data<=mem_rdata;state<=STREAM;end
    STREAM:if(!pixel_valid||pixel_ready)begin
     if(col==last_col)begin state<=IDLE;done<=1;end
     else begin
      col<=col+1'b1;x<=x+1'b1;
      if(col[1:0]==2'd3&&!zero_tile)state<=REQUEST;
     end
    end
   endcase
  end
 end
endmodule
