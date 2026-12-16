// CPU-side immutable pair buffer. Full physical ROM line returned by existing
// 64-bit transport; RAM requests are still 32-bit, never cached here.
module deco32_arm_rom_pair(
 input wire clk,reset,flush,req,ram,write,input wire [20:0] addr,
 input wire [31:0] wdata,input wire [3:0] mask,
 output wire done,fault,output wire [31:0] data,
 output wire back_req,output wire [23:0] back_addr,
 output wire [2:0] back_words,output wire [63:0] back_wdata,
 output wire [7:0] back_mask,output wire back_write,
 input wire back_done,back_fault,input wire [63:0] back_data
);
 reg [1:0] valid;
 reg [17:0] tag[0:1];
 reg [63:0] line[0:1];
 reg recent;
 wire eligible=!ram&&!write&&addr[1:0]==0;
 // Q138: CPS3-inspired hot immutable program pages. 16 x 256B, tagless
 // resident cache. Fills on actual authenticated backend response, never
 // includes game content in HDL. Preserve original two-line LRU for all
 // nonresident accesses; only resident accesses pay one synchronous lookup.
 function automatic [4:0] hot_page(input [12:0] page);
 begin
  case(page)
   13'd4: hot_page=5'd16;
   13'd5: hot_page=5'd17;
   13'd16: hot_page=5'd18;
   13'd17: hot_page=5'd19;
   13'd19: hot_page=5'd20;
   13'd20: hot_page=5'd21;
   13'd32: hot_page=5'd22;
   13'd36: hot_page=5'd23;
   13'd41: hot_page=5'd24;
   13'd752: hot_page=5'd25;
   13'd753: hot_page=5'd26;
   13'd1576: hot_page=5'd27;
   13'd1577: hot_page=5'd28;
   13'd1578: hot_page=5'd29;
   13'd1677: hot_page=5'd30;
   13'd2052: hot_page=5'd31;
   default:hot_page=5'd0;
  endcase
 end endfunction
 wire [4:0] page_id=hot_page(addr[20:8]);
 wire resident=eligible&&!reset&&!flush&&page_id[4];
 wire [8:0] ridx={page_id[3:0],addr[7:3]};
 reg resident_active;
 reg [8:0] saved_ridx;
 reg [15:0] rgroup_valid;
 (* ramstyle="MLAB" *) reg [31:0] rvalid_masks[0:15];
 reg [31:0] rmask_read;
 reg rgroup_read_valid;
 wire [31:0] reffective=rgroup_read_valid?rmask_read:32'b0;
 wire rvalid=reffective[saved_ridx[4:0]];
 wire r_rd=req&&resident&&!resident_active;
 wire r_wr=req&&resident&&resident_active&&!rvalid&&back_done&&!back_fault;
 wire [63:0] rdata;
 `ifdef SIMULATION
 reg [63:0] rlines[0:511],rread;
 always @(posedge clk)begin
  if(r_wr)rlines[saved_ridx]<=back_data;
  if(r_rd)rread<=rlines[ridx];
 end
 assign rdata=rread;
 `else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(64),.widthad_a(9),.numwords_a(512),
   .width_b(64),.widthad_b(9),.numwords_b(512),.width_byteena_a(1),.width_byteena_b(1),
   .address_reg_b("CLOCK0"),.rdcontrol_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
   .read_during_write_mode_mixed_ports("OLD_DATA"),.ram_block_type("M10K"),
   .intended_device_family("Cyclone V"),.power_up_uninitialized("TRUE"))
 resident_ram(.clock0(clk),.clocken0(1'b1),.address_a(saved_ridx),.data_a(back_data),
   .wren_a(r_wr),.rden_a(1'b0),.q_a(),.address_b(ridx),.data_b(64'b0),
   .wren_b(1'b0),.rden_b(r_rd),.q_b(rdata),.byteena_a(1'b1),.byteena_b(1'b1),
   .addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif
 always @(posedge clk)begin
  if(r_rd)rmask_read<=rvalid_masks[ridx[8:5]];
  if(r_wr)rvalid_masks[saved_ridx[8:5]]<=reffective|(32'b1<<saved_ridx[4:0]);
  if(reset||flush)begin resident_active<=0;rgroup_valid<=0;rgroup_read_valid<=0;saved_ridx<=0;end
  else begin
   if(r_rd)begin resident_active<=1;saved_ridx<=ridx;rgroup_read_valid<=rgroup_valid[ridx[8:5]];end
   else if(resident_active&&(!req||!resident||rvalid||back_done))resident_active<=0;
   if(r_wr)rgroup_valid[saved_ridx[8:5]]<=1;
  end
 end

 wire hit0=!reset&&!flush&&eligible&&valid[0]&&tag[0]==addr[20:3];
 wire hit1=!reset&&!flush&&eligible&&valid[1]&&tag[1]==addr[20:3];
 wire hit=hit0||hit1;
 wire victim=!valid[0]?1'b0:!valid[1]?1'b1:!recent;
 wire [63:0] selected_line=resident?(rvalid?rdata:back_data):(hit0?line[0]:hit1?line[1]:back_data);
 assign back_req=req&&(resident?(resident_active&&!rvalid):!hit);
 assign back_addr={2'b0,ram,eligible?{addr[20:3],3'b000}:addr};
 assign back_words=eligible?3'd4:3'd2;
 assign back_wdata={32'b0,wdata};
 assign back_mask=eligible?8'hff:{4'b0,mask};
 assign back_write=write;
 assign done=req&&(resident?(resident_active&&(rvalid||back_done)):(hit||back_done));
 assign fault=done&&!(resident?rvalid:hit)&&back_fault;
 assign data=fault?32'b0:eligible&&addr[2]?selected_line[63:32]:selected_line[31:0];
 always @(posedge clk)begin
  if(reset||flush)begin valid<=0;recent<=0;end
  else if(req&&eligible&&!resident)begin
   if(hit)recent<=hit1;
   else if(back_done&&!back_fault)begin valid[victim]<=1;tag[victim]<=addr[20:3];line[victim]<=back_data;recent<=victim;end
  end
 end
endmodule
