// Byte-stream ingress for metadata-validated upstream container.
// Native sinks acknowledge every byte. No staging DDR or game data stored here.
module f2_stream_router(
 input wire clk,reset,load_begin,load_end,
 input wire in_valid,input wire [7:0] in_data,output wire in_ready,
 output wire out_valid,input wire out_ready,
 output wire [24:0] out_addr,output wire [7:0] out_data,
 output wire out_bram,
 output reg [7:0] game_mode,
 output reg active,complete,error
);
 `include "f2_profiles.vh"
 localparam MODE=0,RESERVED=1,INDEX=2,SIZE_HI=3,SIZE_MID=4,SIZE_LO=5,PAYLOAD=6;
 reg [2:0] state;
 reg [3:0] region;
 reg [8:0] seen;
 reg [23:0] size,offset,remaining;
 wire [8:0] expected=profile_mask(game_mode);
 wire [7:0] next_index=(in_data == 8'hff) ? {4'b0,region}+8'd1 : in_data;
 function [24:0] base(input [3:0] i);
 begin case(i)
  0:base=25'h0000000;1:base=25'h0900000;
  2:base=25'h1580000;3:base=25'h0100000;
  4:base=25'h0b00000;5:base=25'h0d00000;
  6:base=25'h1000000;7:base=25'h1200000;
  8:base=25'h1400000;default:base=0;
 endcase end endfunction
 assign out_bram=region==3;
 assign out_addr=base(region)+offset;
 assign out_data=in_data;
 assign out_valid=active&&!error&&!load_end&&state==PAYLOAD&&in_valid;
 assign in_ready=active&&!error&&!load_end&&(state!=PAYLOAD||out_ready);
 always @(posedge clk) begin
  if(reset || load_begin) begin
   state<=MODE;region<=0;seen<=0;size<=0;offset<=0;remaining<=0;
   game_mode<=0;active<=!reset;complete<=0;error<=0;
  end else if(active&&!error) begin
   if(load_end) begin
    active<=0;
    if(state==INDEX&&seen==expected&&expected!=0&&!in_valid) complete<=1;
    else error<=1;
   end else if(in_valid&&in_ready) begin
    case(state)
     MODE:begin game_mode<=in_data;state<=RESERVED;if(profile_mask(in_data)==0) error<=1;end
     RESERVED:begin if(in_data!=0) error<=1;else state<=INDEX;end
     INDEX:begin
      if(next_index>8) error<=1;
      else if(!expected[next_index[3:0]]||seen[next_index[3:0]]) error<=1;
      else begin region<=next_index[3:0];state<=SIZE_HI;end
     end
     SIZE_HI:begin size[23:16]<=in_data;state<=SIZE_MID;end
     SIZE_MID:begin size[15:8]<=in_data;state<=SIZE_LO;end
     SIZE_LO:begin
      if({size[23:8],in_data}!=profile_size(game_mode,region)||profile_size(game_mode,region)==0) error<=1;
      else begin remaining<={size[23:8],in_data};offset<=0;state<=PAYLOAD;end
     end
     PAYLOAD:begin
      remaining<=remaining-1'b1;offset<=offset+1'b1;
      if(remaining==1) begin seen[region]<=1;state<=INDEX;end
     end
     default:error<=1;
    endcase
   end
  end
 end
endmodule
