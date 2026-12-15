// SPDX-License-Identifier: BSD-3-Clause
// Video priority and palette index selection, using the documented board order.
module licensed_upl_mix(
 input wire [1:0] profile,
 input wire [2:0] layer_enable,
 input wire [7:0] bg0,bg1,bg2,sprite,foreground,
 output reg [9:0] palette_index
);
 always @* begin
  palette_index=0;
  if(layer_enable[0] && (profile!=3 || bg0[3:0]!=15))palette_index={2'b00,bg0};
  if(profile>=2 && layer_enable[1] && bg1[3:0]!=15)palette_index={2'b00,bg1};
  if(profile==3 && layer_enable[2] && bg2[3:0]!=15)palette_index={2'b00,bg2};
  if(sprite!=8'h0f)palette_index={profile>=2?2'b10:2'b01,sprite};
  if(profile==2 && layer_enable[2] && bg2[3:0]!=15)palette_index={2'b00,bg2};
  if(foreground[3:0]!=15)palette_index={profile>=2?2'b11:2'b10,foreground};
 end
endmodule

