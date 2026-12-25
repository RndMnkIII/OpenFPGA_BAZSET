// Q013 isolated candidate: shared endpoint enable and compact read selection.
// P005 isolated chip1 span-buffer candidate. Four 40-bit SDP M10Ks.
// A span crosses at most one 8-pixel boundary; the two adjacent rows always
// have opposite parity. Partition rows, not lanes, for one write address per
// parity. 10-bit independently enabled lanes use byte_size=10 (8+2 parity).
// Chip1's 4/8bpp mode is invariant in one rendered line (ctrl1 latched).
module dg_pocket_tile_span10_fused_q009 #(parameter bit DISJOINT_BANK=0,parameter bit NATIVE_BOUNDS=0) (
 input wire clk,wr,wr_bank,input wire [8:0] wr_x,input wire [3:0] wr_count,
 input wire [63:0] wr_pens,input wire [10:0] wr_palette,input wire [2:0] wr_rotation,
 input wire rd_bank,input wire [8:0] rd_x,output wire [11:0] rd_pixel
);
 wire [63:0] rot1=wr_rotation[0]?{wr_pens[55:0],wr_pens[63:56]}:wr_pens;
 wire [63:0] rot2=wr_rotation[1]?{rot1[47:0],rot1[63:48]}:rot1;
 wire [63:0] rotated=wr_rotation[2]?{rot2[31:0],rot2[63:32]}:rot2;
 wire [5:0] group0=wr_x[8:3];
 // The next 8-pixel group always toggles parity. If current group is
 // even, both parities use the same paired row. If odd, only even
 // advances, modulo 32 (preserve generic wrap even for invalid wr_x).
 wire [4:0] paired_odd=group0[5:1];
 wire [4:0] paired_even=paired_odd+{4'b0,group0[0]};
 // 20 groups per parity per line bank, 40 used rows per parity.
 // Production valid x<320: put line banks in disjoint 32-row halves; generic default unchanged.
 wire [5:0] ra=DISJOINT_BANK?{rd_bank,rd_x[8:4]}:({1'b0,rd_x[8:4]}+(rd_bank?6'd20:6'd0));
 wire [5:0] wa_even=DISJOINT_BANK?{wr_bank,paired_even}:({1'b0,paired_even}+(wr_bank?6'd20:6'd0));
 wire [5:0] wa_odd=DISJOINT_BANK?{wr_bank,paired_odd}:({1'b0,paired_odd}+(wr_bank?6'd20:6'd0));
 wire [4:0] end_pos={2'b00,wr_x[2:0]}+{1'b0,wr_count};
 // Preserve the original 6-bit group1 increment wrap at group0=63.
 wire group0_valid=group0<6'd40,group1_valid=(group0<6'd39)||(group0==6'd63);
 wire [79:0] wd;
 wire [7:0] we_even,we_odd;
 // We retain only pen + colour, with 0 as transparent. Wide colour is
 // 2b at palette[9:8]; small colour is 2b at palette[5:4].
 wire wide=wr_palette[10];
 genvar l;
 generate for(l=0;l<8;l=l+1)begin:lanes
   localparam [2:0] L=l;
   wire cross_group=L<wr_x[2:0];
   wire parity=group0[0]^cross_group;
   wire in_group=NATIVE_BOUNDS||(cross_group?group1_valid:group0_valid);
   wire [7:0] pen=rotated[l*8+:8];
   wire lane_we=wr&&{1'b0,cross_group,L}<end_pos&&in_group;
   assign wd[l*10+:10]=!pen?10'b0:(wide?{wr_palette[9:8],pen}:{4'b0,wr_palette[5:4],pen[3:0]});
   assign we_even[l]=lane_we&&!parity;
   assign we_odd[l]=lane_we&&parity;
 end endgenerate
 wire [19:0] q_even,q_odd;
 wire [7:0] pixel_ra={ra,rd_x[1:0]};
 genvar h;
 generate for(h=0;h<2;h=h+1)begin:halves
 dg_pocket_tile_ram40_read10_q013 e(.clk(clk),.wa(wa_even),.ra(pixel_ra),.be(we_even[h*4+:4]),.wd(wd[h*40+:40]),.q(q_even[h*10+:10]));
 dg_pocket_tile_ram40_read10_q013 o(.clk(clk),.wa(wa_odd),.ra(pixel_ra),.be(we_odd[h*4+:4]),.wd(wd[h*40+:40]),.q(q_odd[h*10+:10]));
 end endgenerate
 reg [1:0] bankwide=0;
 reg wide_q=0, parity_q=0;
 reg half_q=0;
 always @(posedge clk)begin
   // Writes into the back bank only. Disabled line emits transparent spans
   // with all-zero palette, which is indistinguishable for either mode.
   if(wr&&wr_count!=0)bankwide[wr_bank]<=wide;
   wide_q<=bankwide[rd_bank];parity_q<=rd_x[3];half_q<=rd_x[2];
 end
 wire [19:0] q=parity_q?q_odd:q_even;
 wire [9:0] selected=half_q?q[19:10]:q[9:0];
 assign rd_pixel=!selected?12'b0:wide_q?{2'b11,selected}:{1'b1,4'b0,1'b1,selected[5:0]};
endmodule

module dg_pocket_tile_ram40_read10_q013(input wire clk,input wire [5:0] wa,input wire [7:0] ra,
 input wire [3:0] be,input wire [39:0] wd,output wire [9:0] q);
`ifdef SIMULATION
 reg [39:0] mem[0:63];
 reg [9:0] qr=0;
 initial for(integer i=0;i<64;i=i+1)mem[i]=0;
 always @(posedge clk)begin
   for(integer i=0;i<4;i=i+1)if(be[i])mem[wa][i*10+:10]<=wd[i*10+:10];
   qr<=mem[ra[7:2]][ra[1:0]*10+:10];
 end
 assign q=qr;
`else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(40),.widthad_a(6),.numwords_a(64),
 .width_b(10),.widthad_b(8),.numwords_b(256),.width_byteena_a(4),.width_byteena_b(1),
 .byte_size(10),.address_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
 .read_during_write_mode_mixed_ports("OLD_DATA"),.ram_block_type("M10K"),
 .intended_device_family("Cyclone V"),.power_up_uninitialized("FALSE")
 ) ram(.clock0(clk),.clocken0(1'b1),.address_a(wa),.data_a(wd),.wren_a(|be),.rden_a(1'b0),.q_a(),
 .address_b(ra),.data_b(10'b0),.wren_b(1'b0),.rden_b(1'b1),.q_b(q),
 .byteena_a(be),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
`endif
endmodule
