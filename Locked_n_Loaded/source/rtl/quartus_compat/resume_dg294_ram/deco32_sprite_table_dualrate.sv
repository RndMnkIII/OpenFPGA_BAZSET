// Explicit true dual port for renderer-visible bytes. CPU read/write are
// mutually exclusive in board decoder; related-clock qualification required.
module deco32_sprite_table_dualrate #(parameter AW=10,parameter RENDER_BYTES=2)(
 input wire clk,render_clk,cpu_rd,cpu_wr,
 input wire [AW-1:0] cpu_addr,render_addr,
 input wire [31:0] cpu_wdata,input wire [3:0] cpu_mask,
 output wire [31:0] cpu_rdata,output wire [31:0] render_data
);
 genvar j;generate for(j=0;j<4;j=j+1)begin:lane
 if(AW==13)begin:packed_lane
  dg531_table_lane #(.SHARED(j<RENDER_BYTES)) packed_ram(
   .clk(clk),.render_clk(render_clk),.cpu_rd(cpu_rd),.cpu_wr(cpu_wr&&cpu_mask[j]),
   .cpu_addr(cpu_addr),.render_addr(render_addr),.cpu_wdata(cpu_wdata[j*8+:8]),
   .cpu_rdata(cpu_rdata[j*8+:8]),.render_data(render_data[j*8+:8]));
 end else if(j<RENDER_BYTES)begin:shared_ram
  altsyncram #(
   .operation_mode("BIDIR_DUAL_PORT"),.width_a(8),.widthad_a(AW),.numwords_a(1<<AW),
   .width_b(8),.widthad_b(AW),.numwords_b(1<<AW),
   .width_byteena_a(1),.width_byteena_b(1),
   .address_reg_b("CLOCK1"),.rdcontrol_reg_b("CLOCK1"),.indata_reg_b("CLOCK1"),.wrcontrol_wraddress_reg_b("CLOCK1"),
   .outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),
   .clock_enable_input_a("NORMAL"),.clock_enable_input_b("NORMAL"),
   .clock_enable_output_a("NORMAL"),.clock_enable_output_b("NORMAL"),
   .read_during_write_mode_port_a("DONT_CARE"),.read_during_write_mode_port_b("DONT_CARE"),
   .read_during_write_mode_mixed_ports("DONT_CARE"),
   .intended_device_family("Cyclone V"),.ram_block_type("M10K"),
   .power_up_uninitialized("FALSE")
  ) ram(.clock0(clk),.clock1(render_clk),.clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),
   .address_a(cpu_addr),.data_a(cpu_wdata[j*8+:8]),.wren_a(cpu_wr&&cpu_mask[j]),.rden_a(cpu_rd),.q_a(cpu_rdata[j*8+:8]),
   .address_b(render_addr),.data_b(8'b0),.wren_b(1'b0),.rden_b(1'b1),.q_b(render_data[j*8+:8]),
   .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 end else begin:cpu_only
  (* ramstyle="M10K" *) reg [7:0] mem[0:(1<<AW)-1],q;
  // Quartus 17 limits individual constant loops to 5000 iterations.
  // Split initialization into two disjoint halves (AW<=13 in this board).
  initial begin
   for(integer i=0;i<(1<<(AW-1));i=i+1)mem[i]=0;
   for(integer i=(1<<(AW-1));i<(1<<AW);i=i+1)mem[i]=0;
  end
  always @(posedge clk)begin
   if(cpu_wr&&cpu_mask[j])mem[cpu_addr]<=cpu_wdata[j*8+:8];
   if(cpu_rd)q<=mem[cpu_addr];
  end
  assign cpu_rdata[j*8+:8]=q;assign render_data[j*8+:8]=0;
 end
 end endgenerate
endmodule


module dg531_table_lane #(parameter SHARED=1)(
 input wire clk,render_clk,cpu_rd,cpu_wr,input wire [12:0] cpu_addr,render_addr,
 input wire [7:0] cpu_wdata,output wire [7:0] cpu_rdata,render_data);
 dg531_table_slice #(.DW(5),.BA(11),.SHARED(SHARED)) p5(.clk(clk),.render_clk(render_clk),.cpu_rd(cpu_rd),.cpu_wr(cpu_wr),.cpu_addr(cpu_addr),.render_addr(render_addr),.cpu_wdata(cpu_wdata[4:0]),.cpu_rdata(cpu_rdata[4:0]),.render_data(render_data[4:0]));
 dg531_table_slice #(.DW(2),.BA(12),.SHARED(SHARED)) p2(.clk(clk),.render_clk(render_clk),.cpu_rd(cpu_rd),.cpu_wr(cpu_wr),.cpu_addr(cpu_addr),.render_addr(render_addr),.cpu_wdata(cpu_wdata[6:5]),.cpu_rdata(cpu_rdata[6:5]),.render_data(render_data[6:5]));
 dg531_table_slice #(.DW(1),.BA(13),.SHARED(SHARED)) p1(.clk(clk),.render_clk(render_clk),.cpu_rd(cpu_rd),.cpu_wr(cpu_wr),.cpu_addr(cpu_addr),.render_addr(render_addr),.cpu_wdata(cpu_wdata[7]),.cpu_rdata(cpu_rdata[7]),.render_data(render_data[7]));
endmodule
module dg531_table_slice #(parameter DW=5,BA=11,SHARED=1)(
 input wire clk,render_clk,cpu_rd,cpu_wr,input wire [12:0] cpu_addr,render_addr,
 input wire [DW-1:0] cpu_wdata,output wire [DW-1:0] cpu_rdata,render_data);
 localparam NB=1<<(13-BA),BW=NB==1?1:$clog2(NB);
 wire [BW-1:0] cb=cpu_addr>>BA,rb=render_addr>>BA;
 reg [BW-1:0] cb_q,rb_q;
 wire [DW-1:0] cq[0:NB-1],rq[0:NB-1];
 always @(posedge clk)if(cpu_rd)cb_q<=cb;
 always @(posedge render_clk)rb_q<=rb;
 genvar b;
 generate for(b=0;b<NB;b=b+1)begin:bank
 if(SHARED)begin:shared_ram
  altsyncram #(
   .operation_mode("BIDIR_DUAL_PORT"),.width_a(DW),.widthad_a(BA),.numwords_a(1<<BA),
   .width_b(DW),.widthad_b(BA),.numwords_b(1<<BA),
   .width_byteena_a(1),.width_byteena_b(1),
   .address_reg_b("CLOCK1"),.rdcontrol_reg_b("CLOCK1"),.indata_reg_b("CLOCK1"),.wrcontrol_wraddress_reg_b("CLOCK1"),
   .outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),
   .clock_enable_input_a("NORMAL"),.clock_enable_input_b("NORMAL"),
   .clock_enable_output_a("NORMAL"),.clock_enable_output_b("NORMAL"),
   .read_during_write_mode_port_a("DONT_CARE"),.read_during_write_mode_port_b("DONT_CARE"),
   .read_during_write_mode_mixed_ports("DONT_CARE"),
   .intended_device_family("Cyclone V"),.ram_block_type("M10K"),.power_up_uninitialized("FALSE")
  ) ram(.clock0(clk),.clock1(render_clk),.clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),
   .address_a(cpu_addr[BA-1:0]),.data_a(cpu_wdata),.wren_a(cpu_wr&&cb==b),.rden_a(cpu_rd&&cb==b),.q_a(cq[b]),
   .address_b(render_addr[BA-1:0]),.data_b({DW{1'b0}}),.wren_b(1'b0),.rden_b(rb==b),.q_b(rq[b]),
   .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 end else begin:cpu_only
  (* ramstyle="M10K" *) reg [DW-1:0] mem[0:(1<<BA)-1],q;
  initial begin
   for(integer i=0;i<(1<<(BA-1));i=i+1)mem[i]=0;
   for(integer i=(1<<(BA-1));i<(1<<BA);i=i+1)mem[i]=0;
  end
  always @(posedge clk)begin
   if(cpu_wr&&cb==b)mem[cpu_addr[BA-1:0]]<=cpu_wdata;
   if(cpu_rd&&cb==b)q<=mem[cpu_addr[BA-1:0]];
  end
  assign cq[b]=q;assign rq[b]=0;
 end end endgenerate
 assign cpu_rdata=cq[cb_q];assign render_data=SHARED?rq[rb_q]:0;
endmodule
