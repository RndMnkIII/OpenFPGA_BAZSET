// Q009 isolated candidate: fused span alignment; original files unchanged.
// P006 chip0 parity-packed MLAB spans. Two independently enabled 8bit pixels
// in each 32x20 MLAB. A <=8-pixel span crosses at most one adjacent group;
// write each group parity to independent storage. Line bank also independent.
// Preserve old invalid read_x alias for exact leaf semantics.
module dg_pocket_tile_span4_fused_q009 #(parameter integer PLANE=0,parameter bit NATIVE_BOUNDS=0)(
 input wire clk,wr,wr_bank,input wire [8:0] wr_x,input wire [3:0] wr_count,
 input wire [63:0] wr_pens,input wire [10:0] wr_palette,input wire [2:0] wr_rotation,
 input wire rd_bank,input wire [8:0] rd_x,output wire [11:0] rd_pixel
);
 localparam [2:0] PREFIX=(PLANE==0)?3'd2:3'd3;
 wire [31:0] pens4={wr_pens[59:56],wr_pens[51:48],wr_pens[43:40],wr_pens[35:32],
                    wr_pens[27:24],wr_pens[19:16],wr_pens[11:8],wr_pens[3:0]};
 wire [31:0] rot1=wr_rotation[0]?{pens4[27:0],pens4[31:28]}:pens4;
 wire [31:0] rot2=wr_rotation[1]?{rot1[23:0],rot1[31:24]}:rot1;
 wire [31:0] rotated=wr_rotation[2]?{rot2[15:0],rot2[31:16]}:rot2;
 wire [5:0] group0=wr_x[8:3];
 // The next 8-pixel group always toggles parity. If current group is
 // even, both parities use the same paired row. If odd, only even
 // advances, modulo 32 (preserve generic wrap even for invalid wr_x).
 wire [4:0] paired_odd=group0[5:1];
 wire [4:0] paired_even=paired_odd+{4'b0,group0[0]};
 wire [4:0] wa_even=paired_even;
 wire [4:0] wa_odd =paired_odd;
 wire invalid=!NATIVE_BOUNDS&&rd_x>=9'd320;
 wire [4:0] ra=invalid?rd_x[8:4]-5'd20:rd_x[8:4];
 // Q089: same shared endpoint convention as Q070's 10-bit span.
 wire [4:0] end_pos={2'b00,wr_x[2:0]}+{1'b0,wr_count};
 // Preserve the original 6-bit group1 increment wrap at group0=63.
 wire group0_valid=group0<6'd40,group1_valid=(group0<6'd39)||(group0==6'd63);
 wire [79:0] wd;
 wire [7:0] we_even,we_odd;
 genvar l;
 generate for(l=0;l<8;l=l+1)begin:lanes
  localparam [2:0] L=l;
  wire cross_group=L<wr_x[2:0];
  wire parity=group0[0]^cross_group;
  wire in_group=NATIVE_BOUNDS||(cross_group?group1_valid:group0_valid);
  wire [3:0] pen=rotated[l*4+:4];
  wire lane_we=wr&&{1'b0,cross_group,L}<end_pos&&in_group;
  assign wd[l*10+:10]={2'b0,wr_palette[7:4],pen};
  assign we_even[l]=lane_we&&!parity;
  assign we_odd[l]=lane_we&&parity;
 end endgenerate
 wire [79:0] q[0:3];
 genvar b,h;
 generate for(b=0;b<2;b=b+1)begin:banks
  for(h=0;h<4;h=h+1)begin:pairs
   dg_pocket_tile_mlab20_p006_q009 e(.clk(clk),.wa(wa_even),.ra(ra),.be(wr_bank==b?we_even[h*2+:2]:2'b0),
      .wd(wd[h*20+:20]),.q(q[b*2][h*20+:20]));
   dg_pocket_tile_mlab20_p006_q009 o(.clk(clk),.wa(wa_odd),.ra(ra),.be(wr_bank==b?we_odd[h*2+:2]:2'b0),
      .wd(wd[h*20+:20]),.q(q[b*2+1][h*20+:20]));
  end
 end endgenerate
 reg [1:0] sel=0;
 reg [2:0] lane=0;
 reg zero_q=0;
 always @(posedge clk)begin
  sel<={rd_bank||invalid,rd_x[3]};lane<=rd_x[2:0];zero_q<=rd_bank&&invalid;
 end
 wire [79:0] group_data=q[sel];
 wire [7:0] selected=group_data[lane*10+:8];
 assign rd_pixel=(!zero_q&&|selected[3:0])?{1'b1,PREFIX,selected}:12'b0;
endmodule

module dg_pocket_tile_mlab20_p006_q009(input wire clk,input wire [4:0] wa,ra,
 input wire [1:0] be,input wire [19:0] wd,output wire [19:0] q);
`ifdef SIMULATION
 reg [19:0] mem[0:31],qr=0;
 initial for(integer i=0;i<32;i=i+1)mem[i]=0;
 always @(posedge clk)begin
   if(be[0])mem[wa][9:0]<=wd[9:0];
   if(be[1])mem[wa][19:10]<=wd[19:10];
   qr<=mem[ra];
 end
 assign q=qr;
`else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(20),.widthad_a(5),.numwords_a(32),
 .width_b(20),.widthad_b(5),.numwords_b(32),.width_byteena_a(2),.width_byteena_b(1),
 .byte_size(10),.address_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
 .read_during_write_mode_mixed_ports("OLD_DATA"),.ram_block_type("MLAB"),
 .intended_device_family("Cyclone V"),.power_up_uninitialized("FALSE")
 ) ram(.clock0(clk),.clocken0(1'b1),.address_a(wa),.data_a(wd),.wren_a(|be),.rden_a(1'b0),.q_a(),
 .address_b(ra),.data_b(20'b0),.wren_b(1'b0),.rden_b(1'b1),.q_b(q),
 .byteena_a(be),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
`endif
endmodule
// Q160: one production plane uses historically disjoint-bank qualified Q014 M10K span.
module dg_pocket_tile_span4_m10k_q160 #(parameter integer PLANE=0,parameter bit NATIVE_BOUNDS=0)(
 input wire clk,wr,wr_bank,input wire [8:0] wr_x,input wire [3:0] wr_count,
 input wire [63:0] wr_pens,input wire [10:0] wr_palette,input wire [2:0] wr_rotation,
 input wire rd_bank,input wire [8:0] rd_x,output wire [11:0] rd_pixel
);
 localparam [2:0] PREFIX=(PLANE==0)?3'd2:3'd3;
 wire [31:0] pens4={wr_pens[59:56],wr_pens[51:48],wr_pens[43:40],wr_pens[35:32],
                    wr_pens[27:24],wr_pens[19:16],wr_pens[11:8],wr_pens[3:0]};
 wire [31:0] rot1=wr_rotation[0]?{pens4[27:0],pens4[31:28]}:pens4;
 wire [31:0] rot2=wr_rotation[1]?{rot1[23:0],rot1[31:24]}:rot1;
 wire [31:0] rotated=wr_rotation[2]?{rot2[15:0],rot2[31:16]}:rot2;
 wire [5:0] group0=wr_x[8:3];
 // The next 8-pixel group always toggles parity. If current group is
 // even, both parities use the same paired row. If odd, only even
 // advances, modulo 32 (preserve generic wrap even for invalid wr_x).
 wire [4:0] paired_odd=group0[5:1];
 wire [4:0] paired_even=paired_odd+{4'b0,group0[0]};
 wire [4:0] wa_even=paired_even;
 wire [4:0] wa_odd =paired_odd;
 wire invalid=!NATIVE_BOUNDS&&rd_x>=9'd320;
 wire [4:0] ra=invalid?rd_x[8:4]-5'd20:rd_x[8:4];
 wire [4:0] end_pos={2'b00,wr_x[2:0]}+{1'b0,wr_count};
 // Preserve the original 6-bit group1 increment wrap at group0=63.
 wire group0_valid=group0<6'd40,group1_valid=(group0<6'd39)||(group0==6'd63);
 wire [79:0] wd;
 wire [7:0] we_even,we_odd;
 genvar l;
 generate for(l=0;l<8;l=l+1)begin:lanes
  localparam [2:0] L=l;
  wire cross_group=L<wr_x[2:0];
  wire parity=group0[0]^cross_group;
  wire in_group=NATIVE_BOUNDS||(cross_group?group1_valid:group0_valid);
  wire [3:0] pen=rotated[l*4+:4];
  wire lane_we=wr&&{1'b0,cross_group,L}<end_pos&&in_group;
  assign wd[l*10+:10]={2'b0,wr_palette[7:4],pen};
  assign we_even[l]=lane_we&&!parity;
  assign we_odd[l]=lane_we&&parity;
 end endgenerate
 wire [19:0] q_even,q_odd;
 wire [7:0] pixel_ra={rd_bank||invalid,ra,rd_x[1:0]};
 genvar h;
 generate for(h=0;h<2;h=h+1)begin:halves
   dg_pocket_tile_ram40_read10_4_q014 e(.clk(clk),.wa({wr_bank,wa_even}),.ra(pixel_ra),.be(we_even[h*4+:4]),.wd(wd[h*40+:40]),.q(q_even[h*10+:10]));
   dg_pocket_tile_ram40_read10_4_q014 o(.clk(clk),.wa({wr_bank,wa_odd}),.ra(pixel_ra),.be(we_odd[h*4+:4]),.wd(wd[h*40+:40]),.q(q_odd[h*10+:10]));
 end endgenerate
 reg parity_q=0,half_q=0,zero_q=0;
 always @(posedge clk)begin
  parity_q<=rd_x[3];half_q<=rd_x[2];zero_q<=rd_bank&&invalid;
 end
 wire [19:0] group_data=parity_q?q_odd:q_even;
 wire [7:0] selected=half_q?group_data[17:10]:group_data[7:0];
 assign rd_pixel=(!zero_q&&|selected[3:0])?{1'b1,PREFIX,selected}:12'b0;
endmodule

module dg_pocket_tile_ram40_read10_4_q014(input wire clk,input wire [5:0] wa,input wire [7:0] ra,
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
