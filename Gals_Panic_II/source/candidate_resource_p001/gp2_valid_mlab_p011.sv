// Explicit 32x16 MLAB slices, independent asynchronous views, shared forwarding.
module gp2_p011_valid_mlab #(parameter WIDTH=16, parameter VIEWS=1)(
 input wire clk,clear,we,input wire[4:0] wa,
 input wire[WIDTH-1:0] wd,input wire[VIEWS*5-1:0] ra,
 output wire[VIEWS*WIDTH-1:0] rd);
 reg last_valid=0;
 reg[4:0] last_addr;
 reg[WIDTH-1:0] last_data;
 always @(posedge clk)begin
  if(clear)last_valid<=0;
  else if(we)begin last_valid<=1;last_addr<=wa;last_data<=wd;end
 end
 genvar v,l;
 generate for(v=0;v<VIEWS;v=v+1)begin:view
  wire[WIDTH-1:0] raw;
  wire[4:0] addr=ra[v*5+:5];
  assign rd[v*WIDTH+:WIDTH]=last_valid&&last_addr==addr?last_data:raw;
  for(l=0;l<WIDTH/16;l=l+1)begin:lane
   altdpram #(.width(16),.widthad(5),.numwords(32),.intended_device_family("Cyclone V"),
   .ram_block_type("MLAB"),.lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),.outdata_reg("UNREGISTERED"),
   .read_during_write_mode_mixed_ports("DONT_CARE"),.width_byteena(1)) ram(
    .wren(we&&!clear),.data(wd[l*16+:16]),.wraddress(wa),.inclock(clk),.inclocken(1'b1),
    .rden(1'b1),.rdaddress(addr),.wraddressstall(1'b0),.rdaddressstall(1'b0),
    .byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(raw[l*16+:16]));
  end
 end endgenerate
endmodule
