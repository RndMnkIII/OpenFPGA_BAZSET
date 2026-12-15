// Diamond Run MAME gng.cpp palette-device RGBx_444 (256 entries).
// Accepted main-6809 writes 3800..38ff = high/ext byte (R,G),
// 3900..39ff = low/base byte (B,unused). Async palette lookup.
// 4-bit -> 8-bit by nibble replication, RGB output only.
// Standalone source candidate; no live RAM arbitration/pixel DAC proven.
module diamrun_palette_rgbx444 (
    input wire clk,
    input wire reset,
    input wire ext_write_accepted,
    input wire base_write_accepted,
    input wire [7:0] cpu_addr_low,
    input wire [7:0] cpu_write_data,
    input wire [7:0] pixel_palette_index,
    output wire [7:0] red,green,blue,
    output wire [11:0] rgb444,
    output wire [15:0] rgb888_hi16,
    output reg [31:0] ext_count,base_count
);
  reg [7:0] ext_ram[0:255];
  reg [7:0] base_ram[0:255];
  integer idx;
  always @(posedge clk) begin
    if(reset) begin
      ext_count<=0;
      base_count<=0;
      // DR-B188: reproduce pinned MAME gng_state::machine_reset()
      // exact repeated 00,55,aa,ff grey ramp for all 256 palette pens.
      // B187 was proven incorrect by an independent MAME-vs-RTL
      // simulation: index 1 expected RGB 55/55/55, actual 00/00/00.
      // Leave subsequent original CPU palette writes unchanged.
      for(idx=0;idx<256;idx=idx+1) begin
        case(idx%4)
          0: begin ext_ram[idx]<=8'h00; base_ram[idx]<=8'h00; end
          1: begin ext_ram[idx]<=8'h55; base_ram[idx]<=8'h55; end
          2: begin ext_ram[idx]<=8'haa; base_ram[idx]<=8'haa; end
          3: begin ext_ram[idx]<=8'hff; base_ram[idx]<=8'hff; end
        endcase
      end
    end else begin
      if(ext_write_accepted) begin
        ext_ram[cpu_addr_low]<=cpu_write_data;
        ext_count<=ext_count+1'b1;
      end
      if(base_write_accepted) begin
        base_ram[cpu_addr_low]<=cpu_write_data;
        base_count<=base_count+1'b1;
      end
    end
  end
  wire [7:0] ext_byte=ext_ram[pixel_palette_index];
  wire [7:0] base_byte=base_ram[pixel_palette_index];
  wire [3:0] red4=ext_byte[7:4];
  wire [3:0] green4=ext_byte[3:0];
  wire [3:0] blue4=base_byte[7:4];
  assign rgb444={red4,green4,blue4};
  assign red={red4,red4};
  assign green={green4,green4};
  assign blue={blue4,blue4};
  assign rgb888_hi16={red,green};
endmodule
