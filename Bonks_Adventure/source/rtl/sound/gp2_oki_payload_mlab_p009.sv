// P009 explicit async-read MLAB, recent-write forwarding avoids read/write ambiguity.
module gp2_oki_payload_mlab_p009(input wire clk,rst,write_en,
 input wire [4:0] write_addr,read_addr,input wire [63:0] write_data,
 output wire [63:0] read_data);
 wire [63:0] ram_q;
 reg [63:0] last_data;
 reg [4:0] last_addr;
 reg last_valid=0;
 always @(posedge clk)begin
  if(rst)last_valid<=0;
  else if(write_en)begin last_data<=write_data;last_addr<=write_addr;last_valid<=1;end
 end
 assign read_data=last_valid&&last_addr==read_addr?last_data:ram_q;
 genvar lane;
 generate for(lane=0;lane<4;lane=lane+1)begin: payload
  altdpram #(.width(16),.widthad(5),.numwords(32),.intended_device_family("Cyclone V"),
   .ram_block_type("MLAB"),.lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),.outdata_reg("UNREGISTERED"),
   .read_during_write_mode_mixed_ports("DONT_CARE"),.width_byteena(1)) ram(
   .wren(write_en&&!rst),.data(write_data[lane*16+:16]),.wraddress(write_addr),.inclock(clk),
   .inclocken(1'b1),.rden(1'b1),.rdaddress(read_addr),.wraddressstall(1'b0),
   .rdaddressstall(1'b0),.byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),
   .q(ram_q[lane*16+:16]));
 end endgenerate
endmodule
