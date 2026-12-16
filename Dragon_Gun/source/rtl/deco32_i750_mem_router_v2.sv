// PB requests are held stable until done. RAM and ROM are disjoint.
// Invalid accesses fail closed. ROM writes are never forwarded.
module deco32_i750_mem_router_v2(
 input wire clk,reset,req,wr,byte_access,
 input wire [31:0] addr,input wire [15:0] wdata,
 output wire done,fault,output wire [15:0] rdata,
 output wire video_valid,video_write,output wire [17:0] video_addr,
 output wire [31:0] video_wdata,output wire [3:0] video_mask,
 input wire video_ready,video_done,video_fault,input wire [31:0] video_rdata,
 output wire rom_req,rom_byte,output wire [31:0] rom_addr,
 input wire rom_ready,rom_done,rom_fault,input wire [15:0] rom_data
);
 wire ram_sel=addr<32'h100000;
 wire rom_sel=addr>=32'h400000&&addr<32'h1000000&&!wr;
 wire bad=!ram_sel&&!rom_sel;
 wire ram_done,ram_fault;wire [15:0] ram_data;
 reg rom_pending;
 deco32_i750_mem_adapter_v2 ram_port(.clk(clk),.reset(reset),.req(req&&ram_sel),.wr(wr),.byte_access(byte_access),
 .addr(addr),.wdata(wdata),.done(ram_done),.fault(ram_fault),.rdata(ram_data),
 .video_valid(video_valid),.video_write(video_write),.video_addr(video_addr),.video_wdata(video_wdata),.video_mask(video_mask),
 .video_ready(video_ready),.video_done(video_done),.video_fault(video_fault),.video_rdata(video_rdata));
 assign rom_req=req&&rom_sel&&!rom_pending;
 assign rom_byte=byte_access;assign rom_addr=addr;
 assign done=req&&bad||ram_done||rom_done;
 assign fault=req&&bad||ram_fault||rom_done&&rom_fault;
 assign rdata=fault?16'b0:rom_sel?rom_data:ram_data;
 always @(posedge clk)begin
 if(reset)rom_pending<=0;
 else if(rom_done)rom_pending<=0;
 else if(rom_req&&rom_ready)rom_pending<=1;
 end
endmodule
