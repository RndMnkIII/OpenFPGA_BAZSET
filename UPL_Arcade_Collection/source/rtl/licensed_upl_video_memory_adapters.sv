// SPDX-License-Identifier: BSD-3-Clause
// Adapter from the board's synchronous word-wide sprite RAM to a five-byte
// descriptor stream. The descriptor's initial byte address is always odd.
module licensed_upl_sprite_descriptor(
 input wire clk,reset,
 input wire descriptor_ready,
 input wire [10:0] descriptor_address,
 output wire descriptor_valid,
 output reg [7:0] sy,sx,attr,code_lo,color,
 output reg [10:0] memory_address,
 input wire [15:0] memory_data
);
 localparam IDLE=0,A0=1,A1=2,A2=3,CAPTURE=4,RESULT=5;
 reg [2:0] state;
 reg [10:0] base;
 assign descriptor_valid=state==RESULT;
 always @*begin
  case(state)
   A0:memory_address=base;
   A1:memory_address=base+2;
   A2:memory_address=base+4;
   default:memory_address=base;
  endcase
 end
 always @(posedge clk)begin
  if(reset)begin state<=IDLE;base<=0;sy<=0;sx<=0;attr<=0;code_lo<=0;color<=0;end
  else case(state)
   IDLE:if(descriptor_ready)begin base<={descriptor_address[10:1],1'b0};state<=A0;end
   A0:state<=A1;
   A1:begin sy<=memory_data[15:8];state<=A2;end
   A2:begin sx<=memory_data[7:0];attr<=memory_data[15:8];state<=CAPTURE;end
   CAPTURE:begin code_lo<=memory_data[7:0];color<=memory_data[15:8];state<=RESULT;end
   RESULT:if(descriptor_ready)state<=IDLE;
   default:state<=IDLE;
  endcase
 end
endmodule

// Registered line/sprite pixels -> palette RAM -> RGB. The two-cycle visible
// path is separate from the source memory fetches.
module licensed_upl_video_composite(
 input wire clk,reset,valid,
 input wire [1:0] profile,
 input wire [2:0] layer_enable,
 input wire [7:0] bg0,bg1,bg2,sprite,foreground,
 output wire [10:0] palette_address,
 input wire [15:0] palette_ram_word,
 output reg rgb_valid,
 output wire [7:0] red,green,blue
);
 wire [9:0] idx;
 reg [1:0] profile_d;
 licensed_upl_mix mix(profile,layer_enable,bg0,bg1,bg2,sprite,foreground,idx);
 assign palette_address={idx,1'b0};
 licensed_upl_palette palette(profile_d,{palette_ram_word[7:0],palette_ram_word[15:8]},red,green,blue);
 always @(posedge clk)begin
  if(reset)begin rgb_valid<=0;profile_d<=0;end
  else begin rgb_valid<=valid;profile_d<=profile;end
 end
endmodule

