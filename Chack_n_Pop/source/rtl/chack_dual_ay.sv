// SPDX-License-Identifier: GPL-3.0-or-later
// Dual AY-3-8910 (JT49) island, original Taito Z80 memory mapped bus.
// AY1 parallel ports read DSWA/DSWB; AY2 outputs not yet reverse engineered.
// MAME original attenuation AY1 .15 AY2 .10 => proxy 3:2; NOT full audio parity.
module chack_dual_ay #(parameter integer POCKET_AUDIO_PIPELINE=0)(
  input logic clk_sys,
  input logic rst,
  input logic ce_ay,
  input logic cpu_wr,
  input logic [1:0] cpu_addr, // 0=AY1 address,1=AY1 data,2=AY2 address,3=AY2 data
  input logic [7:0] cpu_dout,
  input logic [7:0] dswa,dswb,
  output logic [7:0] cpu_din,
  output logic [11:0] audio_mono,
  output logic [9:0] ay1_sound,ay2_sound
);
  logic [3:0] sel1,sel2;
  wire [7:0] ay1_data,ay2_data;
  wire [7:0] unused_oa1,unused_ob1,unused_oa2,unused_ob2;
  wire unused_oea1,unused_oeb1,unused_oea2,unused_oeb2;
  wire [7:0] unused_a1,unused_b1,unused_c1,unused_a2,unused_b2,unused_c2;
  wire unused_sample1,unused_sample2;
  wire wr1=cpu_wr && cpu_addr==2'b01;
  wire wr2=cpu_wr && cpu_addr==2'b11;
  always_ff @(posedge clk_sys) begin
    if(rst)begin sel1<=0;sel2<=0;end
    else if(cpu_wr)begin
      if(cpu_addr==2'b00)sel1<=cpu_dout[3:0];
      if(cpu_addr==2'b10)sel2<=cpu_dout[3:0];
    end
  end
  jt49 #(.COMP(3'b000)) u_ay1(
    .rst_n(~rst),.clk(clk_sys),.clk_en(ce_ay),
    .addr(sel1),.cs_n(~wr1),.wr_n(~wr1),.din(cpu_dout),.sel(1'b1),
    .dout(ay1_data),.sound(ay1_sound),
    .A(unused_a1),.B(unused_b1),.C(unused_c1),.sample(unused_sample1),
    .IOA_in(dswa),.IOA_out(unused_oa1),.IOA_oe(unused_oea1),
    .IOB_in(dswb),.IOB_out(unused_ob1),.IOB_oe(unused_oeb1)
  );
  jt49 #(.COMP(3'b000)) u_ay2(
    .rst_n(~rst),.clk(clk_sys),.clk_en(ce_ay),
    .addr(sel2),.cs_n(~wr2),.wr_n(~wr2),.din(cpu_dout),.sel(1'b1),
    .dout(ay2_data),.sound(ay2_sound),
    .A(unused_a2),.B(unused_b2),.C(unused_c2),.sample(unused_sample2),
    .IOA_in(8'hff),.IOA_out(unused_oa2),.IOA_oe(unused_oea2),
    .IOB_in(8'hff),.IOB_out(unused_ob2),.IOB_oe(unused_oeb2)
  );
  assign cpu_din = (cpu_addr[1] ? ay2_data : ay1_data);
  generate if (POCKET_AUDIO_PIPELINE) begin : pocket_mix
    // x=3*a+2*b is 0..5115. floor(x*6554/32768)=floor(x/5).
    // Two local system-clock pipeline stages; exact amplitude, 42 ns latency.
    reg [12:0] weighted=0;
    reg [25:0] scaled=0;
    always @(posedge clk_sys) begin
      if (rst) begin weighted<=0; scaled<=0; end
      else begin
        weighted <= {3'b0,ay1_sound}+{2'b0,ay1_sound,1'b0}+{2'b0,ay2_sound,1'b0};
        scaled <= weighted * 13'd6554;
      end
    end
    assign audio_mono={1'b0,scaled[25:15]};
  end else begin : original_mix
    assign audio_mono = ({2'b00,ay1_sound}*3 + {2'b00,ay2_sound}*2)/5;
  end endgenerate
endmodule
