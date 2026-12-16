// DGP011 Pocket DVI subsystem boundary: local i750 PB/DB and ARM RAM
// semantics retained. Raw ARM and predecoded PB ROM requests go directly
// to memory-stage DVI frontend; mutable RAM uses legacy runtime fabric.
// All interfaces below share clk. If stage PHY runs in another domain,
// cross stage backing transactions in an explicit qualified CDC bridge.
// Caller must drain dvi_idle before game reset/reload; no cancellation
// of already-admitted mutable or ROM transactions.
// Runtime LUT and shared raw-ROM/RAM backend mux removed from this leaf.
// Original locality cache can be independently assessed with workload
// profiling if added backing latency proves unacceptable.
module dg_pocket_dvi_subsystem #(parameter HOT_PAGE_CACHE=0)(
 input wire clk,reset,quiesce,output wire dvi_idle,
 input wire arm_ram_req,arm_ram_write,input wire [17:0] arm_ram_addr,
 input wire [31:0] arm_ram_wdata,input wire [3:0] arm_ram_mask,
 output wire arm_ram_ready,arm_ram_done,arm_ram_fault,output wire [31:0] arm_ram_data,
 input wire arm_rom_req,input wire [23:0] arm_rom_offset,
 output wire arm_rom_ready,arm_rom_done,arm_rom_fault,output wire [31:0] arm_rom_data,
 input wire pb_req,pb_write,pb_byte,input wire [31:0] pb_addr,input wire [15:0] pb_wdata,
 output wire pb_done,pb_fault,output wire [15:0] pb_data,
 input wire db_reset,db_load,input wire [31:0] db_ptr,
 output wire db_busy,db_done,db_enabled,db_shutdown,db_needs,
 input wire [6:0] db_reg_index,output wire [23:0] db_reg_data,
 input wire [7:0] index_y,index_v,index_u,output wire [7:0] clut_y,clut_v,clut_u,
 // memory stage direct DVI raw ARM port. Hold request to ready.
 output wire stage_arm_req,output wire [23:0] stage_arm_offset,
 input wire stage_arm_ready,stage_arm_done,stage_arm_fault,input wire [31:0] stage_arm_data,
 // memory stage direct predecoded PB port. Hold request to ready.
 output wire stage_pb_req,stage_pb_byte,output wire [31:0] stage_pb_addr,
 input wire stage_pb_ready,stage_pb_done,stage_pb_fault,input wire [15:0] stage_pb_data,
 // Legacy mutable DVI RAM endpoint to dg_pocket_runtime_fabric.
 // Word address is original local 32-bit 0..0x3ffff, not logical backend.
 output wire mutable_req,mutable_write,output wire [21:0] mutable_addr,
 output wire [31:0] mutable_wdata,output wire [3:0] mutable_mask,
 input wire mutable_done,mutable_fault,input wire [31:0] mutable_rdata
);
 reg arm_ram_pending,arm_rom_pending,stage_pb_pending;
 always @(posedge clk)if(reset)begin arm_ram_pending<=0;arm_rom_pending<=0;stage_pb_pending<=0;end else begin
  if(arm_ram_done)arm_ram_pending<=0;else if(arm_ram_ready&&arm_ram_req)arm_ram_pending<=1;
  if(arm_rom_done)arm_rom_pending<=0;else if(stage_arm_req&&stage_arm_ready)arm_rom_pending<=1;
  if(stage_pb_done)stage_pb_pending<=0;else if(stage_pb_req&&stage_pb_ready)stage_pb_pending<=1;
 end
 assign stage_arm_req=arm_rom_req&&!arm_rom_pending&&!reset;
 assign stage_arm_offset=arm_rom_offset;
 assign arm_rom_ready=stage_arm_ready&&stage_arm_req;
 assign arm_rom_done=stage_arm_done;
 assign arm_rom_fault=stage_arm_fault;
 assign arm_rom_data=stage_arm_data;
 wire video_valid,video_write;wire [17:0] video_addr;wire [31:0] video_wdata,video_rdata;wire [3:0] video_mask;
 wire video_ready,video_done,video_fault,pb_rom_req;
 assign stage_pb_req=pb_rom_req&&!reset;
 deco32_i750_mem_router_v2 pb(.clk(clk),.reset(reset),.req(pb_req),.wr(pb_write),.byte_access(pb_byte),.addr(pb_addr),.wdata(pb_wdata),
 .done(pb_done),.fault(pb_fault),.rdata(pb_data),.video_valid(video_valid),.video_write(video_write),.video_addr(video_addr),
 .video_wdata(video_wdata),.video_mask(video_mask),.video_ready(video_ready),.video_done(video_done),.video_fault(video_fault),.video_rdata(video_rdata),
 .rom_req(pb_rom_req),.rom_byte(stage_pb_byte),.rom_addr(stage_pb_addr),.rom_ready(stage_pb_ready&&!reset),
 .rom_done(stage_pb_done),.rom_fault(stage_pb_fault),.rom_data(stage_pb_data));
 wire db_req;wire [31:0] db_addr,db_data;wire db_ready,db_response,db_read_fault;
 reg db_pending;
 wire db_bad=db_addr>=32'h100000||db_addr[1:0]!=0;
 wire db_local_fault=db_req&&db_bad&&!db_pending;
 always @(posedge clk)if(reset)db_pending<=0;else if(db_response)db_pending<=0;else if(db_req&&!db_bad&&db_ready)db_pending<=1;
 dg_pocket_db_loader_fixed_p006 db(.clk(clk),.reset(reset),.display_reset(db_reset),.load_req(db_load&&!quiesce),.table_ptr(db_ptr),
 .mem_req(db_req),.mem_addr(db_addr),.mem_valid(db_response||db_local_fault),.mem_fault(db_read_fault||db_local_fault),.mem_data(db_data),
 .busy(db_busy),.done(db_done),.enabled(db_enabled),.shutdown(db_shutdown),.needs_load(db_needs),
 .reg_index(db_reg_index),.reg_data(db_reg_data),.index_y(index_y),.index_v(index_v),.index_u(index_u),.clut_y(clut_y),.clut_v(clut_v),.clut_u(clut_u));
 wire [17:0] mutable_word,local_word;
 wire local_req,local_write,local_done,local_fault;wire [31:0] local_wdata,local_data;wire [3:0] local_mask;
 assign mutable_addr={4'b0,mutable_word};
 deco32_dvi_ram_bridge3_v2 ram(.clk(clk),.reset(reset),.valid({db_req&&!db_bad&&!db_pending,video_valid,arm_ram_req&&!arm_ram_pending}),
 .write_req({1'b0,video_write,arm_ram_write}),.addr({db_addr[19:2],video_addr,arm_ram_addr}),
 .wdata({32'b0,video_wdata,arm_ram_wdata}),.mask({4'hf,video_mask,arm_ram_mask}),
 .ready({db_ready,video_ready,arm_ram_ready}),.done({db_response,video_done,arm_ram_done}),.fault({db_read_fault,video_fault,arm_ram_fault}),
 .rdata({db_data,video_rdata,arm_ram_data}),.mem_req(local_req),.mem_write(local_write),
 .mem_addr(local_word),.mem_wdata(local_wdata),.mem_mask(local_mask),
 .mem_done(local_done),.mem_fault(local_fault),.mem_rdata(local_data));
 generate if(HOT_PAGE_CACHE==2)begin:g_local
  dg_pocket_dvi_bootstrap_ram hot(.clk(clk),.reset(reset),.req(local_req),.write_req(local_write),.addr(local_word),.wdata(local_wdata),.mask(local_mask),
   .done(local_done),.fault(local_fault),.rdata(local_data),.mem_req(mutable_req),.mem_write(mutable_write),
   .mem_addr(mutable_word),.mem_wdata(mutable_wdata),.mem_mask(mutable_mask),.mem_done(mutable_done),.mem_fault(mutable_fault),.mem_rdata(mutable_rdata));
 end else if(HOT_PAGE_CACHE==1)begin:g_hot
  dg_pocket_dvi_hot_page hot(.clk(clk),.reset(reset),.req(local_req),.write_req(local_write),.addr(local_word),.wdata(local_wdata),.mask(local_mask),
   .done(local_done),.fault(local_fault),.rdata(local_data),.mem_req(mutable_req),.mem_write(mutable_write),
   .mem_addr(mutable_word),.mem_wdata(mutable_wdata),.mem_mask(mutable_mask),.mem_done(mutable_done),.mem_fault(mutable_fault),.mem_rdata(mutable_rdata));
 end else begin:g_bypass
  assign mutable_req=local_req;assign mutable_write=local_write;assign mutable_word=local_word;assign mutable_wdata=local_wdata;assign mutable_mask=local_mask;
  assign local_done=mutable_done;assign local_fault=mutable_fault;assign local_data=mutable_rdata;
 end endgenerate
 assign dvi_idle=quiesce&&!arm_ram_req&&!arm_rom_req&&!pb_req&&!arm_ram_pending&&!arm_rom_pending&&!stage_pb_pending&&!db_pending&&
                 (reset||!db_busy)&&!local_req&&!mutable_req&&!video_valid&&!stage_arm_req&&!stage_pb_req;
endmodule


// Selected by HOT_PAGE_CACHE only. One shared client has exclusive ownership
// of the mutable backing. A synchronous read register allows block RAM.
// Reset invalidates tags, not data, and requires upstream to drain first.
module dg_pocket_dvi_hot_page(
 input wire clk,reset,
 input wire req,write_req,input wire [17:0] addr,input wire [31:0] wdata,input wire [3:0] mask,
 output wire done,fault,output wire [31:0] rdata,
 output wire mem_req,mem_write,output wire [17:0] mem_addr,
 output wire [31:0] mem_wdata,output wire [3:0] mem_mask,
 input wire mem_done,mem_fault,input wire [31:0] mem_rdata
);
 (* ramstyle="M10K" *) reg [31:0] page [0:255];
 reg [255:0] valid;
 reg hit_done;
 reg [31:0] hit_q;
 wire selected = addr[17:8]==10'h020;
 wire hit = selected && !write_req && valid[addr[7:0]];
 assign mem_req = req && !hit && !hit_done && !reset;
 assign mem_write = write_req;
 assign mem_addr = addr;
 assign mem_wdata = wdata;
 assign mem_mask = mask;
 assign done = hit_done || (mem_req && mem_done);
 assign fault = !hit_done && mem_req && mem_done && mem_fault;
 assign rdata = hit_done ? hit_q : mem_rdata;
 always @(posedge clk) begin
  if(reset) begin valid<=0;hit_done<=0;end
  else begin
   hit_done<=0;
   if(req&&hit&&!hit_done)begin hit_q<=page[addr[7:0]];hit_done<=1;end
   if(mem_req&&mem_done&&selected)begin
    if(mem_fault||(write_req&&mask!=4'hf)) valid[addr[7:0]]<=0;
    else begin valid[addr[7:0]]<=1;page[addr[7:0]]<=write_req?wdata:mem_rdata;end
   end
  end
 end
endmodule


// Optional canonical 1 KiB DVI bootstrap page. All ARM/PB/DB mutable
// transactions share the bridge upstream; no external copy of this page.
// Scrub after every game reset. Unselected requests bypass during scrub.
module dg_pocket_dvi_bootstrap_ram(
 input wire clk,reset,
 input wire req,write_req,input wire [17:0] addr,input wire [31:0] wdata,input wire [3:0] mask,
 output wire done,fault,output wire [31:0] rdata,
 output wire mem_req,mem_write,output wire [17:0] mem_addr,
 output wire [31:0] mem_wdata,output wire [3:0] mem_mask,
 input wire mem_done,mem_fault,input wire [31:0] mem_rdata
);
 // Explicit native M10K, 4 x 10-bit write lanes with two unused bits per byte.
 // Keep local completion and the cycle-visible read response on the same clock edge.
 // No read in a write or scrub cycle; RAM q retains the previous read.
 reg [7:0] scrub_addr;
 reg scrub_done,local_done;
 wire selected = addr[17:8]==10'h020;
 wire local_fire=!reset&&scrub_done&&req&&selected&&!local_done;
 wire local_read=local_fire&&!write_req;
 wire scrub_write=!reset&&!scrub_done;
 wire [3:0] wr_mask=scrub_write?4'hf:(local_fire&&write_req?mask:4'b0);
 wire [7:0] wr_addr=scrub_write?scrub_addr:addr[7:0];
 wire [39:0] packed_wdata=scrub_write?40'b0:{2'b0,wdata[31:24],2'b0,wdata[23:16],2'b0,wdata[15:8],2'b0,wdata[7:0]};
 wire [39:0] packed_q;
 wire [31:0] local_q={packed_q[37:30],packed_q[27:20],packed_q[17:10],packed_q[7:0]};
 assign mem_req = req && !selected && !local_done && !reset;
 assign mem_write = write_req;
 assign mem_addr = addr;
 assign mem_wdata = wdata;
 assign mem_mask = mask;
 assign done = local_done || (mem_req && mem_done);
 assign fault = !local_done && mem_req && mem_done && mem_fault;
 assign rdata = local_done ? local_q : mem_rdata;
 always @(posedge clk) begin
  if(reset)begin scrub_addr<=0;scrub_done<=0;local_done<=0;end
  else begin
   local_done<=local_fire;
   if(!scrub_done)begin
    scrub_addr<=scrub_addr+1'b1;
    if(&scrub_addr)scrub_done<=1;
   end
  end
 end
 `ifdef SIMULATION
 reg [39:0] page[0:255],read_q;
 integer lane;
 always @(posedge clk)begin
   if(local_read)read_q<=page[addr[7:0]];
   for(lane=0;lane<4;lane=lane+1)if(wr_mask[lane])page[wr_addr][lane*10+:10]<=packed_wdata[lane*10+:10];
 end
 assign packed_q=read_q;
 `else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(40),.widthad_a(8),.numwords_a(256),
 .width_b(40),.widthad_b(8),.numwords_b(256),.width_byteena_a(4),.width_byteena_b(1),.byte_size(10),
 .address_reg_b("CLOCK0"),.rdcontrol_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),.read_during_write_mode_mixed_ports("OLD_DATA"),
 .ram_block_type("M10K"),.intended_device_family("Cyclone V"),.power_up_uninitialized("FALSE"))
 page(.clock0(clk),.clocken0(1'b1),.address_a(wr_addr),.data_a(packed_wdata),
 .wren_a(|wr_mask),.rden_a(1'b0),.q_a(),.byteena_a(wr_mask),.addressstall_a(1'b0),
 .address_b(addr[7:0]),.data_b(40'b0),.wren_b(1'b0),.rden_b(local_read),.q_b(packed_q),
 .byteena_b(1'b1),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif
endmodule
