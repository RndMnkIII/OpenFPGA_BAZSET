// B228 Diamond Run only: suppress JT03's artificial FM idle DAC
// baseline until the FIRST real YM2203 FM key-on per chip.
// Once armed, NEVER truncate FM release tails on later key-off.
// Consume the exact 1.5MHz committed bus, not 3MHz Z80 enqueue timing.
// Does not alter independent PSG A/B/C, YM programming or JT03 output itself.
// Original MAME no-credit game is exactly silent; JT03 raw idles near -24504.
module diamrun_ym2203_fm_boot_gate_b228 (
    input wire clk_sys,
    input wire reset,
    input wire cen_ym_1p5,
    input wire [7:0] ym_data,
    input wire ym_addr,
    input wire ym_wr_n,
    input wire ym0_cs_n,
    input wire ym1_cs_n,
    input wire signed [15:0] raw_fm0,
    input wire signed [15:0] raw_fm1,
    output wire signed [15:0] fm0,
    output wire signed [15:0] fm1,
    output reg armed0,
    output reg armed1
);
  reg [7:0] regsel0,regsel1;
  wire wr0 = !ym_wr_n && !ym0_cs_n && cen_ym_1p5;
  wire wr1 = !ym_wr_n && !ym1_cs_n && cen_ym_1p5;
  always @(posedge clk_sys) begin
    if(reset)begin
      regsel0<=8'h00;
      regsel1<=8'h00;
      armed0<=1'b0;
      armed1<=1'b0;
    end else begin
      if(wr0)begin
        if(!ym_addr) regsel0<=ym_data;
        else if(regsel0==8'h28 && (|ym_data[7:4]) && ym_data[1:0]!=2'b11)
          armed0<=1'b1;
      end
      if(wr1)begin
        if(!ym_addr) regsel1<=ym_data;
        else if(regsel1==8'h28 && (|ym_data[7:4]) && ym_data[1:0]!=2'b11)
          armed1<=1'b1;
      end
    end
  end
  // B448 experimental original MAME-measured first-key-on FM attack.
  localparam integer CNTW = $clog2(187500 < 2 ? 2 : 187500);
    reg [CNTW-1:0] tick0=0,tick1=0;
    reg [7:0] level0=0,level1=0;
    always @(posedge clk_sys) begin
        if(reset || !armed0) begin
            tick0 <= 0;level0 <= 0;
        end else if(level0!=8'hff) begin
            if(tick0==187500-1) begin
                tick0<=0;level0<=level0+8'd1;
            end else tick0<=tick0+1'b1;
        end
        if(reset || !armed1) begin
            tick1 <= 0;level1 <= 0;
        end else if(level1!=8'hff) begin
            if(tick1==187500-1) begin
                tick1<=0;level1<=level1+8'd1;
            end else tick1<=tick1+1'b1;
        end
    end
    // Signed audio multiplied by a positive 0..216/256 gain. Headroom
    // prevents saturation; no extra unrelated clock or CDC introduced.
    wire [16:0] gain0 = ({9'd0,level0}*216)>>8;
    wire [16:0] gain1 = ({9'd0,level1}*216)>>8;
    wire signed [33:0] p0 = $signed(raw_fm0)*$signed({1'b0,gain0});
    wire signed [33:0] p1 = $signed(raw_fm1)*$signed({1'b0,gain1});
    assign fm0 = armed0 ? $signed(p0>>>8) : 16'sd0;
    assign fm1 = armed1 ? $signed(p1>>>8) : 16'sd0;
endmodule
