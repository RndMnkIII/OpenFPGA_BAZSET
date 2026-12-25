// D007 candidate: two-word queue overlaps next immutable row read with
// current four-pixel emission. Only one outstanding external request.
// Extra storage relative to D006: one 16-bit word plus queue control.
// Identical public command, pixel and memory handshake as D006 row fetcher.
module sprite_tile_row_fetch_prefetch(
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
 reg active,outstanding,zero_tile,opaque;
 reg [15:0] queue[0:1];
 reg rd_ptr;
 reg [1:0] count;
 // The ring write pointer is read pointer plus queue occupancy mod 2.
 wire wr_ptr=rd_ptr^count[0];
 reg [20:0] base_addr;
 reg [2:0] next_req;
 reg [3:0] col,last_col;
 wire [2:0] last_req={1'b0,last_col[3:2]};
 reg [8:0] x;
 reg [5:0] palette_group;
 wire [15:0] current_word=zero_tile?16'd0:queue[rd_ptr];
 reg [3:0] pen;
 always_comb begin
  case(col[1:0])
   2'd0:pen=current_word[11:8];
   2'd1:pen=current_word[15:12];
   2'd2:pen=current_word[3:0];
   default:pen=current_word[7:4];
  endcase
 end
 wire word_ready=zero_tile||(count!=0);
 assign cmd_ready=!active;
 assign pixel_valid=active&&word_ready&&(opaque||pen!=0);
 assign pixel_x=x;
 assign pixel_palette_addr={palette_group,pen};
 wire advance=active&&word_ready&&(!pixel_valid||pixel_ready);
 wire pop=advance&&!zero_tile&&((col==last_col)||(col[1:0]==3));
 // Do not make request valid depend on pixel_ready when already full. A
 // ready-deasserting sink must never retract an unaccepted memory request.
 assign mem_valid=active&&!zero_tile&&!outstanding&&(count<2)&&(next_req<=last_req);
 assign mem_word_addr=base_addr+{18'b0,next_req};
 wire issue=mem_valid&&mem_ready;
 wire push=mem_reply&&(outstanding||issue);
 always @(posedge clk)begin
  if(reset)begin
   active<=0;outstanding<=0;zero_tile<=0;opaque<=0;rd_ptr<=0;count<=0;
   base_addr<=0;next_req<=0;col<=0;last_col<=0;x<=0;palette_group<=0;done<=0;
  end else begin
   done<=0;
   if(!active)begin
    if(cmd_valid)begin
     if(cmd_first_col>cmd_last_col||(cmd_zero&&!cmd_opaque))done<=1;
     else begin
      active<=1;outstanding<=0;zero_tile<=cmd_zero;opaque<=cmd_opaque;
      rd_ptr<=0;count<=0;base_addr<=cmd_row_word_addr;
      next_req<={1'b0,cmd_first_col[3:2]};
      col<=cmd_first_col;last_col<=cmd_last_col;x<=cmd_first_x;palette_group<=cmd_palette_group;
     end
    end
   end else begin
    if(issue)begin
     next_req<=next_req+1'b1;
     outstanding<=!mem_reply;
    end else if(push)outstanding<=0;
    if(push)queue[wr_ptr]<=mem_rdata;
    if(pop)rd_ptr<=~rd_ptr;
    case({push,pop})
     2'b10:count<=count+1'b1;
     2'b01:count<=count-1'b1;
     default:;
    endcase
    if(advance)begin
     if(col==last_col)begin active<=0;done<=1;end
     else begin col<=col+1'b1;x<=x+1'b1;end
    end
   end
  end
 end
endmodule
