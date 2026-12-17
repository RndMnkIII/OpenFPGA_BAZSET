// SPDX-License-Identifier: GPL-3.0-or-later
// CPU-visible gun interface prototype; accepted 32-bit bus transactions.
// profile: 0 Dragon Gun, 1 US conversion, 2 revised World/Japan.
// Gun coordinates are already calibrated board-domain values.
module deco32_gun_io(
 input wire clk, reset,
 input wire [1:0] profile,
 input wire rd, wr,
 input wire [24:0] addr,
 input wire [8:0] x1,x2,input wire [7:0] y1,y2,
 input wire native_calibration,input wire [1:0] beam_valid,input wire [8:0] shot_x1,shot_x2,
 input wire [15:0] inputs_n,
 output reg selected,
 output reg [31:0] rdata
);
 reg [2:0] port_sel;
 wire conversion = profile == 2'd1;
 wire revised = profile == 2'd2;
 always @(posedge clk) begin
   if (reset) port_sel <= 3'd0;
   else if (wr && !revised && addr >= 25'h0430000 && addr <= 25'h043001f)
     port_sel <= addr[4:2];
 end
 always @* begin
   selected = 1'b0;
   rdata = 32'hffffffff;
   if (wr && !revised && addr >= 25'h0430000 && addr <= 25'h043001f)
     selected = 1'b1;
   if (rd && !revised && addr >= 25'h0438000 && addr <= 25'h0438003) begin
     selected = 1'b1;
     case (port_sel)
       3'd4: rdata = {23'b0,x1};
       3'd5: rdata = {23'b0,x2};
       3'd6: rdata = {24'b0,y1};
       3'd7: rdata = {24'b0,y2};
       default: rdata = 32'b0;
     endcase
   end
   if (rd && (conversion || revised) && addr >= 25'h0170000 && addr <= 25'h0170007) begin
     selected = 1'b1;
     // ROM records ONLY samples with bit 11 set and selects the median.
     // Native mode asserts it only while that player's shot latch is valid.
     // Legacy MAME mode deliberately retains the reference constant bit.
     rdata = 32'h0ffff000 | (addr[2] ?
       {20'b0,(!native_calibration||beam_valid[1]),inputs_n[13:12],(native_calibration&&beam_valid[1]?shot_x2:x2)} :
       {20'b0,(!native_calibration||beam_valid[0]),inputs_n[5:4],(native_calibration&&beam_valid[0]?shot_x1:x1)});
   end
 end
endmodule

