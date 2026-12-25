// GENERATED CANDIDATE; not selected by production QSF.
// Pocket-native runtime: preserves original CPU/GFX client CDCs and uses
// independent authenticated DVI ROM endpoints. No MiSTer physical controller.
module dg_pocket_native_runtime_resource_p006 #(
 parameter integer TEST_SLOT_BYTES=0,TEST_ARM_WORDS=0,TEST_DVI_WORDS=0
)(
 input wire clk,reset,cpu_clk,cpu_reset,start_safe,soft_reset,japan,
  input wire load_request,session_begin,session_abort,session_commit,
 input wire slot_begin,slot_end,input wire [3:0] slot_id,input wire [24:0] slot_size_bytes,
 input wire in_valid,input wire [24:0] in_byte_offset,input wire [15:0] in_word,
 output wire load_ready,in_ready,slot_done,begin_rejected,asset_commit_ready,
 output wire [8:0] loaded_slots,auth_slots,
 output wire load_busy,load_fault,assets_loaded,boot_ready,

 input wire cpu_idle,gfx_idle,output wire cpu_quiesce,cpu_game_reset,quiesce,game_reset,game_ready,fault,
 input wire upper_req,upper_write,input wire [5:0] upper_dev,
 input wire [23:0] upper_offset,input wire [31:0] upper_wdata,input wire [3:0] upper_mask,
 output wire upper_ready,upper_idle,upper_done,upper_fault,output wire [31:0] upper_rdata,
 input wire gfx_urgent,
 input wire arm_req,arm_ram,arm_write,input wire [20:0] arm_addr,input wire [31:0] arm_wdata,input wire [3:0] arm_mask,
 output wire arm_done,arm_fault,output wire [31:0] arm_data,
 input wire dvi_req,dvi_write,input wire [21:0] dvi_addr,input wire [31:0] dvi_wdata,input wire [3:0] dvi_mask,
 output wire dvi_done,dvi_fault,output wire [31:0] dvi_data,
 input wire raw_req,input wire [23:0] raw_offset,output wire raw_ready,raw_done,raw_fault,output wire [31:0] raw_data,
 input wire pb_req,pb_byte,input wire [31:0] pb_addr,output wire pb_ready,pb_done,pb_fault,output wire [15:0] pb_data,
 input wire gfx_req,input wire [23:0] gfx_addr,input wire [2:0] gfx_words,input wire gfx_extra_tile,
 output wire gfx_done,gfx_fault,output wire [63:0] gfx_data,
 input wire audio_req,input wire [1:0] audio_region,input wire [18:0] audio_addr,
 output wire audio_done,audio_fault,output wire [7:0] audio_data,
 output wire sound_rom_write,output wire [14:0] sound_rom_addr,output wire [15:0] sound_rom_word,
  output wire [3:0] phy_req,phy_write,output wire [99:0] phy_addr,
 output wire [11:0] phy_words,output wire [255:0] phy_wdata,output wire [31:0] phy_mask,
 input wire [3:0] phy_done,phy_fault,input wire [255:0] phy_rdata
);
 wire runtime_quiesced,clients_quiesced,fabric_idle,stage_idle,raw_idle,pb_idle;
 wire runtime_enable,load_enable,stage_ready,stage_load_ready,warm_clear,warm_clear_ready;
 wire ar_req,ar_write,ar_done,ar_fault,dv_req,dv_write,dv_done,dv_fault,au_req,au_done,au_fault;
 wire [23:0] ar_addr,dv_addr,au_addr;wire [63:0] ar_wdata,dv_wdata;wire [7:0] ar_mask,dv_mask;
 wire [31:0] ar_data32,dv_data32;wire [63:0] ar_line;wire [7:0] au_data;
 wire [3:0] runtime_req,runtime_write,runtime_done,runtime_fault;
 wire [99:0] runtime_addr;wire [11:0] runtime_words;wire [255:0] runtime_wdata,runtime_rdata;wire [31:0] runtime_mask;
 wire stage_arm_req,stage_arm_ready,stage_arm_done,stage_arm_fault;
 wire [23:0] stage_arm_offset;wire [31:0] stage_arm_data;
 wire stage_pb_req,stage_pb_byte,stage_pb_ready,stage_pb_done,stage_pb_fault;
 wire [31:0] stage_pb_addr;wire [15:0] stage_pb_data;
 // CPU idle includes actual DVI subsystem pending channels. Stage-idle
 // gates its own begin; never revoke runtime drain while loader owns PHYs.
 // Dedicated one-outstanding bridge carries bit24 of the logical address.
 wire clear_ready,upper_cpu_initialized,upper_cpu_clear_fault,upper_store_idle,upper_bridge_busy;
 wire um_req,um_write,um_done,um_fault;wire [24:0] um_addr;
 wire [2:0] um_words;wire [63:0] um_wdata,um_rdata;wire [7:0] um_mask;
 wire uf_req,uf_write,uf_done,uf_fault;wire [24:0] uf_addr;
 wire [2:0] uf_words;wire [63:0] uf_wdata,uf_rdata;wire [7:0] uf_mask;
 (* ASYNC_REG="TRUE" *) reg [1:0] upper_init_sync,upper_failure_sync;
 always @(posedge clk)begin
  if(reset)begin upper_init_sync<=0;upper_failure_sync<=0;end
  else begin upper_init_sync<={upper_init_sync[0],upper_cpu_initialized};
             upper_failure_sync<={upper_failure_sync[0],upper_cpu_clear_fault};end
 end
 assign upper_idle=upper_store_idle&&!upper_bridge_busy;
 dg_pocket_video_upper_store_rowtail_p005 upper_store(
 .clk(cpu_clk),.cold_reset(cpu_reset),.clear_start(clear_ready&&!upper_cpu_clear_fault),
 .clear_ready(clear_ready),.initialized(upper_cpu_initialized),.clear_fault(upper_cpu_clear_fault),
 .req(upper_req),.write(upper_write),.dev(upper_dev),.offset(upper_offset),
 .wdata(upper_wdata),.mask(upper_mask),.ready(upper_ready),.idle(upper_store_idle),
 .done(upper_done),.fault(upper_fault),.rdata(upper_rdata),
 .mem_req(um_req),.mem_write(um_write),.mem_addr(um_addr),.mem_words(um_words),
 .mem_wdata(um_wdata),.mem_mask(um_mask),.mem_done(um_done),.mem_fault(um_fault),.mem_rdata(um_rdata));
 dg_pocket_mem_cdc_upper upper_bridge(.sys_clk(cpu_clk),.sys_reset(cpu_reset),.fast_clk(clk),.fast_reset(reset),
 .sys_req(um_req),.sys_write(um_write),.sys_addr(um_addr),.sys_words(um_words),.sys_wdata(um_wdata),.sys_mask(um_mask),
 .sys_done(um_done),.sys_fault(um_fault),.sys_data(um_rdata),.sys_busy(upper_bridge_busy),
 .fast_req(uf_req),.fast_write(uf_write),.fast_addr(uf_addr),.fast_words(uf_words),.fast_wdata(uf_wdata),.fast_mask(uf_mask),
 .fast_done(uf_done),.fast_fault(uf_fault),.fast_data(uf_rdata));
 assign runtime_quiesced=clients_quiesced&&fabric_idle&&raw_idle&&pb_idle&&!uf_req;
 assign load_ready=load_enable&&stage_load_ready;
 assign fault=load_fault; assign boot_ready=stage_ready;
 dg_pocket_run_control supervisor(.clk(clk),.cold_reset(reset),.start_safe(start_safe),
 .soft_reset(soft_reset),.load_request(load_request),.drained(runtime_quiesced),.stage_ready(stage_ready),
 .stage_busy(load_busy),.stage_fault(load_fault),.warm_clear_ready(warm_clear_ready),.quiesce(quiesce),.game_reset(game_reset),
 .game_ready(game_ready),.runtime_enable(runtime_enable),.load_enable(load_enable),.warm_clear(warm_clear));
 dg_pocket_runtime_clients_p006 clients(.runtime_quiesced(clients_quiesced),.arm_hit_event(),.arm_miss_event(),.*);
 dg_pocket_runtime_fabric_split_audio6 #(.ARM_STAGE_CACHE_LINES(0)) fabric(.clk(clk),.cold_reset(reset),.game_ready(runtime_enable&&stage_ready),.quiesce(quiesce),
 .arm_req(ar_req),.arm_ram(ar_addr[21]),.arm_write(ar_write),.arm_addr(ar_addr[20:0]),.arm_wdata(ar_wdata[31:0]),.arm_mask(ar_mask[3:0]),
 .arm_done(ar_done),.arm_fault(ar_fault),.arm_data(ar_data32),.arm_line(ar_line),
 .dvi_req(dv_req),.dvi_write(dv_write),.dvi_addr(dv_addr[21:0]),.dvi_wdata(dv_wdata[31:0]),.dvi_mask(dv_mask[3:0]),
 .dvi_done(dv_done),.dvi_fault(dv_fault),.dvi_data(dv_data32),
 .audio_req(au_req),.audio_region(au_addr[20:19]),.audio_addr(au_addr[18:0]),.audio_done(au_done),.audio_fault(au_fault),.audio_data(au_data),
 .ready(),.idle(fabric_idle),.quiesced(),.*);
 dg_pocket_dvi_read_cdc #(.AW(24),.DW(32)) raw(
 .req(raw_req),.addr(raw_offset),.byte_access(1'b0),.ready(raw_ready),.done(raw_done),.fault(raw_fault),.data(raw_data),.idle(raw_idle),
 .stage_req(stage_arm_req),.stage_addr(stage_arm_offset),.stage_byte(),.stage_ready(stage_arm_ready),
 .stage_done(stage_arm_done),.stage_fault(stage_arm_fault),.stage_data(stage_arm_data),.*);
 dg_pocket_dvi_read_cdc #(.AW(32),.DW(16)) decoded(
 .req(pb_req),.addr(pb_addr),.byte_access(pb_byte),.ready(pb_ready),.done(pb_done),.fault(pb_fault),.data(pb_data),.idle(pb_idle),
 .stage_req(stage_pb_req),.stage_addr(stage_pb_addr),.stage_byte(stage_pb_byte),.stage_ready(stage_pb_ready),
 .stage_done(stage_pb_done),.stage_fault(stage_pb_fault),.stage_data(stage_pb_data),.*);
 dg_pocket_memory_stage_rowtail_p005 #(.TEST_SLOT_BYTES(TEST_SLOT_BYTES),.TEST_ARM_WORDS(TEST_ARM_WORDS),.TEST_DVI_WORDS(TEST_DVI_WORDS),.SHARED_ARM_PB_WORD(1)) stage(
 .clk(clk),.cold_reset(reset),.runtime_quiesced(runtime_quiesced),
 .session_begin(session_begin&&load_enable),.session_abort(session_abort||(!load_request&&load_busy&&!stage_ready)),
 .session_commit(session_commit&&load_enable),.asset_auth_ok(1'b1),.region_jp(japan),
 .load_ready(stage_load_ready),.game_ready(stage_ready),.assets_loaded(assets_loaded),.memory_idle(stage_idle),
 .warm_clear(warm_clear),.warm_clear_ready(warm_clear_ready),
 .upper_req(uf_req),.upper_write(uf_write),.upper_addr(uf_addr),.upper_words(uf_words),
 .upper_wdata(uf_wdata),.upper_mask(uf_mask),.upper_done(uf_done),.upper_fault(uf_fault),.upper_rdata(uf_rdata),
 .upper_initialized(upper_init_sync[1]),.upper_clear_fault(upper_failure_sync[1]),
 .arm_req(stage_arm_req),.arm_offset(stage_arm_offset),.arm_ready(stage_arm_ready),.arm_done(stage_arm_done),.arm_fault(stage_arm_fault),.arm_data(stage_arm_data),
 .pb_req(stage_pb_req),.pb_byte(stage_pb_byte),.pb_addr(stage_pb_addr),.pb_ready(stage_pb_ready),.pb_done(stage_pb_done),.pb_fault(stage_pb_fault),.pb_data(stage_pb_data),
 .*);
endmodule
