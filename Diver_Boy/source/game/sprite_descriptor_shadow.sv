// D007 candidate: eight 1024x8 RAM banks and single muxed write per bank.
// Collision exclusion matches D006. No new payload storage beyond 8 KiB.
module sprite_descriptor_byte_ram(
 input wire clk,wren,input wire[9:0]waddr,raddr,
 input wire[7:0]wdata,input wire rden,output reg[7:0]rdata
);
 (* ramstyle="M10K, no_rw_check" *) reg[7:0] mem[0:1023];
 always @(posedge clk)begin
  if(wren)mem[waddr]<=wdata;
  if(rden)rdata<=mem[raddr];
 end
endmodule
module sprite_descriptor_shadow(
 input wire clk,reset,output reg init_done,
 input wire write_valid,output wire write_ready,input wire[12:0]write_word_addr,
 input wire[15:0]write_data,input wire[1:0]write_be,input wire scan_valid,
 output wire scan_ready,input wire[9:0]scan_desc,
 output reg scan_reply,output wire[15:0]scan_x,scan_attr,scan_tile,scan_y
);
 reg[9:0]clear_addr;reg read_seen;
 wire[9:0]write_desc=write_word_addr[12:3];
 wire[2:0]field=write_word_addr[2:0];
 wire live=field==0||field==1||field==3||field==4;
 assign write_ready=init_done&&!reset;
 wire write_live=write_valid&&write_ready&&live&&(|write_be);
 assign scan_ready=init_done&&!reset&&!(write_live&&(write_desc==scan_desc));
 wire clear=!reset&&!init_done;
 wire[9:0]waddr=clear?clear_addr:write_desc;
 wire[15:0]wdata=clear?16'd0:write_data;
 wire rden=scan_valid&&scan_ready;
 wire[63:0]rdata;
 genvar g;
 generate for(g=0;g<4;g=g+1)begin: fields
  localparam[2:0] F=(g<2?g:g+1);
  wire sel=write_live&&field==F;
  sprite_descriptor_byte_ram low(.clk(clk),.wren(clear||(sel&&write_be[0])),.waddr(waddr),.raddr(scan_desc),.wdata(wdata[7:0]),.rden(rden),.rdata(rdata[g*16+:8]));
  sprite_descriptor_byte_ram high(.clk(clk),.wren(clear||(sel&&write_be[1])),.waddr(waddr),.raddr(scan_desc),.wdata(wdata[15:8]),.rden(rden),.rdata(rdata[g*16+8+:8]));
 end endgenerate
 assign {scan_y,scan_tile,scan_attr,scan_x}=read_seen?rdata:64'd0;
 always @(posedge clk)begin
  if(reset)begin init_done<=0;clear_addr<=0;scan_reply<=0;read_seen<=0;end
  else begin
   scan_reply<=rden;
   if(clear)begin
    if(clear_addr==10'd1023)init_done<=1;
    else clear_addr<=clear_addr+1'b1;
   end
   if(rden)read_seen<=1;
  end
 end
endmodule
