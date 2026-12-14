module bazset_profile_memory_bus #(
 parameter integer OPCODE_SEPARATE=0, SCRUB_ON_HOLD=0, EXTERNAL_MAIN=0
, parameter integer EXTERNAL_BOARD_RAM=0, EXTERNAL_OBJECT_RAM=0)(
 input wire clk,execution_hold,
 input wire [2:0] profile,input wire [7:0] variant,
 input wire opcode_separate,
 input wire [15:0] addr,
 input wire mreq_n,iorq_n,rd_n,wr_n,m1_n,cpu_ce,
 input wire [7:0] cpu_dout,
 input wire [7:0] in0,in1,in2,ppi0_read,ppi1_read,protection_read,psg_read,
 input wire load_valid,input wire load_opcode,input wire [15:0] load_addr,input wire [7:0] load_data,
 output reg [7:0] cpu_din,
 output reg load_accepted,
 output wire [11:0] rs,
 output wire [23:0] ws,
 output wire [2:0] io_offset,
 output wire [1:0] ppi_index,
 input wire [9:0] tile_probe,input wire [7:0] object_probe,input wire [4:0] attr_col,
 output wire [7:0] tile_data,object_data,output wire [15:0] attr_data,input wire [1:0] program_bank,input wire zigzag_swap,output wire [7:0] row_attr,input wire [1:0] four_bank,input wire [2:0] v8_rombank,input wire alt_rom_select,input wire [15:0] alt_rom_addr,output wire [7:0] alt_rom_data,output wire [16:0] external_main_addr,output wire external_main_ce,input wire [7:0] external_main_data
,
 output wire [33:0] board_work_req, output wire [39:0] board_video_req, input wire [23:0] board_mem_resp
,
 output wire [39:0] object_req,output wire [27:0] attr_req,input wire [31:0] object_rsp
);
 wire [11:0] work_offset;wire [9:0] video_offset;wire [9:0] object_offset;
 wire [11:0] r;wire [23:0] w;
 bazset_board_profile_decode dec(profile,variant,addr,mreq_n,iorq_n,rd_n,wr_n,r,w,work_offset,video_offset,object_offset,io_offset,ppi_index);
 assign rs=execution_hold?12'd0:r;
 assign ws=execution_hold?24'd0:w;

 wire [7:0] pq,wq,vq,oq;reg [12:0] scrub=0;
 wire read_enable=1'b1;
 wire clean_work=SCRUB_ON_HOLD!=0&&execution_hold&&scrub<4096;
 wire clean_video=clean_work&&scrub<1024;
 wire cpu_write=!execution_hold&&cpu_ce;
 wire [11:0] work_wa=clean_work?scrub[11:0]:work_offset;
 wire [9:0] video_wa=clean_video?scrub[9:0]:video_offset;
 wire [9:0] obj_wa=clean_video?scrub[9:0]:object_offset;
 wire [7:0] wr_data=execution_hold?8'd0:cpu_dout;
 wire work_we=clean_work||(cpu_write&&w[0]);
 wire video_we=clean_video||(cpu_write&&w[1]);
 wire obj_we=clean_video||(cpu_write&&w[2]);
 assign board_work_req={work_we,read_enable,work_wa,work_offset,wr_data};
 assign board_video_req={video_we,read_enable,video_wa,video_offset,tile_probe,wr_data};
 generate if(EXTERNAL_BOARD_RAM) begin:g_shared_board_ram
   assign {wq,vq,tile_data}=board_mem_resp;
 end else begin:g_local_board_ram
 bazset_m10k_sdp8 #(12) work_store(clk,work_we,read_enable,work_wa,work_offset,wr_data,wq);
 bazset_m10k_sdp8 #(10) video_cpu_store(clk,video_we,read_enable,video_wa,video_offset,wr_data,vq);
 bazset_m10k_sdp8 #(10) video_render_store(clk,video_we,1'b1,video_wa,tile_probe,wr_data,tile_data);
 end endgenerate
 assign object_req={obj_we,read_enable,obj_wa,object_offset,2'b00,object_probe,wr_data};
 generate if(EXTERNAL_OBJECT_RAM)begin:g_shared_object
 assign {oq,object_data}=object_rsp[31:16];
 end else begin:g_local_object
 bazset_m10k_sdp8 #(10) obj_cpu_store(clk,obj_we,read_enable,obj_wa,object_offset,wr_data,oq);
 bazset_m10k_sdp8 #(10) obj_render_store(clk,obj_we,1'b1,obj_wa,{2'b00,object_probe},wr_data,object_data);
 end endgenerate
 // Attribute mirrors are independent synchronous reads, with identical
 // scrub/write/address priority and OLD_DATA as the original arrays.
 wire attr_scrub=SCRUB_ON_HOLD!=0&&execution_hold&&scrub<32;
 wire attr_write=cpu_write&&w[2]&&object_offset<64;
 wire [1:0] attr_be=attr_scrub?2'b11:!attr_write?2'b00:object_offset[0]?2'b10:2'b01;
 wire [4:0] attr_wa=attr_scrub?scrub[4:0]:object_offset[5:1];
 wire [15:0] attr_wd=attr_scrub?16'd0:{cpu_dout,cpu_dout};
 assign attr_req={attr_be,attr_wa,attr_col,attr_wd};
 generate if(EXTERNAL_OBJECT_RAM)begin:g_shared_attr assign attr_data=object_rsp[15:0];end
 else begin:g_local_attr
 bazset_profile_attr_sdp16 attr_store(clk,attr_be,attr_wa,attr_col,attr_wd,attr_data);
 end endgenerate

 // All admitted boards use an ordinary 16-bit ROM address, no daughterboard
 // remapping, no separate row-attribute planes and no 6502 read pipeline.
 assign row_attr=8'd0;
 assign alt_rom_data=pq;
 assign external_main_addr={1'b0,(alt_rom_select===1'b1)?alt_rom_addr:addr};
 assign external_main_ce=1'b1;
 generate if(EXTERNAL_MAIN==0) begin:g_main
   reg [7:0] main_rom[0:65535];reg [7:0] q;
   always @(posedge clk) begin
     if(execution_hold&&load_valid&&!load_opcode) main_rom[load_addr]<=load_data;
     q<=main_rom[external_main_addr[15:0]];
   end
   assign pq=q;
 end else begin:g_ext_main assign pq=external_main_data;end endgenerate
 // Preserve the optional separate opcode port for local fixtures. The
 // lean production endpoint uses the ordinary external data ROM.
 wire [7:0] opq;
 generate if(OPCODE_SEPARATE!=0)begin:g_op
   reg [7:0] opcode_rom[0:65535];reg [7:0] q;
   always @(posedge clk)begin
     q<=opcode_rom[addr];
     if(execution_hold&&load_valid&&load_opcode)opcode_rom[load_addr]<=load_data;
   end
   assign opq=q;
 end else begin:g_no_op assign opq=pq;end endgenerate
 always @(posedge clk)begin
   load_accepted<=execution_hold&&load_valid&&(!load_opcode||OPCODE_SEPARATE!=0);
   if(SCRUB_ON_HOLD!=0)begin
     if(!execution_hold)scrub<=0;
     else if(scrub<4096)scrub<=scrub+1;
   end
 end
 always @* begin
   cpu_din=8'hff;
   if(rs[0])cpu_din=(opcode_separate&&!m1_n)?opq:pq;
   else if(rs[1])cpu_din=wq;
   else if(rs[2])cpu_din=vq;
   else if(rs[3])cpu_din=oq;
   else if(rs[4])cpu_din=in0;
   else if(rs[5])cpu_din=in1;
   else if(rs[6])cpu_din=in2;
 end
endmodule

// Same-clock, synchronous read-first memory, one independent write and read port.
module bazset_profile_attr_sdp16(
 input wire clk, input wire [1:0] be, input wire [4:0] wa,ra,
 input wire [15:0] wd, output wire [15:0] q
);
`ifdef GALAXIAN_EXPLICIT_M10K
 altsyncram #(
  .operation_mode("DUAL_PORT"), .width_a(16), .widthad_a(5),
  .numwords_a(32), .width_b(16), .widthad_b(5), .numwords_b(32),
  .address_reg_b("CLOCK0"), .outdata_reg_b("UNREGISTERED"),
  .read_during_write_mode_mixed_ports("OLD_DATA"),
  .ram_block_type("M10K"), .intended_device_family("Cyclone V"),
  .power_up_uninitialized("TRUE"), .clock_enable_input_a("BYPASS"),
  .clock_enable_input_b("BYPASS"), .clock_enable_output_b("BYPASS"),
  .width_byteena_a(2), .byte_size(8)
 ) bank(.clock0(clk),.clock1(1'b0),.clocken0(1'b1),.clocken1(1'b1),
 .clocken2(1'b1),.clocken3(1'b1),.aclr0(1'b0),.aclr1(1'b0),
 .address_a(wa),.address_b(ra),.addressstall_a(1'b0),.addressstall_b(1'b0),
 .data_a(wd),.data_b(16'd0),.byteena_a(be),.byteena_b(1'b1),
 .wren_a(|be),.wren_b(1'b0),.rden_a(1'b0),.rden_b(1'b1),.q_a(),.q_b(q),.eccstatus());
`else
 (* ramstyle="M10K" *) reg [15:0] contents[0:(32)-1];
 reg [15:0] read_q;
 always @(posedge clk) begin
  if(be[0]) contents[wa][7:0]<=wd[7:0];
  if(be[1]) contents[wa][15:8]<=wd[15:8];
  read_q<=contents[ra];
 end
 assign q=read_q;
`endif
endmodule
