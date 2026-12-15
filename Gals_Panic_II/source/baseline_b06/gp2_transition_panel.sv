`default_nettype none
// Passive panel: 7 rows, 16 cells per row, bit 15 on the left.
module gp2_transition_panel(
 input wire clk, reset, enable,
 input wire [9:0] sx, sy,
 input wire [31:0] live_flags,
 input wire [15:0] event_pulses, words, population, not_ready, invalid,
 output reg covered,
 output reg [23:0] rgb
);
 reg [15:0] sticky;
 reg [15:0] selected;
 reg [3:0] bit_index;
 reg [2:0] row;
 integer i;
 reg cell_x, cell_y;
 always @(posedge clk) begin
   if (reset) sticky <= 16'b0;
   else sticky <= sticky | event_pulses;
 end
 always @* begin
   covered=0; rgb=24'h000000; selected=0; bit_index=0; row=0; cell_x=0; cell_y=0;
   if(enable && sx>=40 && sx<216 && sy>=40 && sy<110) begin
     covered=1;
     for (i=0; i<7; i=i+1) begin
       if (sy >= 40+10*i && sy < 50+10*i) begin row=i; cell_y=(sy < 48+10*i); end
     end
     case(row)
       0:selected=live_flags[15:0]; 1:selected=live_flags[31:16];
       2:selected=sticky; 3:selected=words; 4:selected=population;
       5:selected=not_ready; 6:selected=invalid; default:selected=0;
     endcase
     if(sx<56) begin
       case(row)
         0:rgb=24'hff4040; 1:rgb=24'hffb040; 2:rgb=24'hffe040;
         3:rgb=24'h40ff40; 4:rgb=24'h40ffff; 5:rgb=24'h4080ff;
         6:rgb=24'hd040ff; default:rgb=0;
       endcase
     end else begin
       for (i=0; i<16; i=i+1) begin
         if (sx >= 56+10*i && sx < 66+10*i) begin bit_index=15-i; cell_x=(sx < 64+10*i); end
       end
       if(cell_x && cell_y)
         rgb=selected[bit_index]?24'hffffff:24'h303030;
       else rgb=24'h000000;
     end
   end
 end
endmodule
`default_nettype wire
