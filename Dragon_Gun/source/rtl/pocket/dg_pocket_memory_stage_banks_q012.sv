// GENERATED CANDIDATE; not selected by production QSF.
// Pocket memory services composition candidate, host-neutral.
// Cold reset must be common with PHYs. Game warm reset must drain first.
// Loader and cold-clear exclusively own service slot 5; runtime slots 0..4, upper=6
// become eligible only after all assets and cold mutable RAM are initialized.
// Test parameters intentionally scale the loader and clear spans; default 0
// means production. No APF or board integration claimed.
module dg_pocket_memory_stage_rowtail_p005 #(
 parameter integer TEST_SLOT_BYTES=0,
 parameter integer TEST_ARM_WORDS=0,
 parameter integer TEST_DVI_WORDS=0,
 parameter bit SHARED_ARM_PB_WORD=0
)(
 input wire clk,cold_reset,
 // Host must hold quiesced through a load session. Begin is a ready/pulse
 // handshake; rejected begins do not abort a running game or active session.
 input wire runtime_quiesced,
 input wire session_begin,session_abort,session_commit,asset_auth_ok,
 input wire region_jp,warm_clear,
 input wire slot_begin,slot_end,input wire [3:0] slot_id,
 input wire [24:0] slot_size_bytes,
 input wire in_valid,input wire [24:0] in_byte_offset,input wire [15:0] in_word,
 output wire load_ready,output reg begin_rejected,
 output wire in_ready,slot_done,output wire [8:0] loaded_slots,
 output wire assets_loaded,load_busy,load_fault,game_ready,
 output wire warm_clear_ready,asset_commit_ready,
 output wire [8:0] auth_slots,
 // Accepted HuC6280 slot-1 words mirrored into synchronous local ROM RAM.
 output wire sound_rom_write,output wire [14:0] sound_rom_addr,
 output wire [15:0] sound_rom_word,
 // Legacy runtime logical 16-bit word-address request held through done.
 input wire [3:0] runtime_req,runtime_write,input wire [99:0] runtime_addr,
 input wire [11:0] runtime_words,input wire [255:0] runtime_wdata,
 input wire [31:0] runtime_mask,
 output wire [3:0] runtime_done,runtime_fault,output wire [255:0] runtime_rdata,
 // Distinct raw ARM/PB DVI ROM ports.
 input wire arm_req,input wire [23:0] arm_offset,
 output wire arm_ready,arm_done,arm_fault,output wire [31:0] arm_data,
 input wire pb_req,pb_byte,input wire [31:0] pb_addr,
 output wire pb_ready,pb_done,pb_fault,output wire [15:0] pb_data,
 // Upper lane cold clear precedes loader; warm reset retains it.
 input wire upper_req,upper_write,input wire [24:0] upper_addr,
 input wire [2:0] upper_words,input wire [63:0] upper_wdata,
 input wire [7:0] upper_mask,
 input wire upper_initialized,upper_clear_fault,
 output wire upper_done,upper_fault,output wire [63:0] upper_rdata,
 output wire memory_idle,
 // Independent 16-bit memory bank PHY channels; packed as backend contract.
 output wire [3:0] phy_req,phy_write,
 output wire [99:0] phy_addr,output wire [11:0] phy_words,
 output wire [255:0] phy_wdata,output wire [31:0] phy_mask,
 input wire [3:0] phy_done,phy_fault,input wire [255:0] phy_rdata
);
 wire l_req,l_wr,l_ready,l_busy,l_fault;
 wire [24:0] l_addr;wire [2:0] l_words;wire [63:0] l_wdata;wire [7:0] l_mask;
 wire c_req,c_wr,c_ready,c_busy,c_fault,c_game_ready;
 wire [24:0] c_addr;wire [2:0] c_words;wire [63:0] c_wdata;wire [7:0] c_mask;
 wire d_req,d_idle,d_arm_ready,d_pb_ready;
 wire [24:0] d_addr;wire [2:0] d_words;
 wire mux_idle,mux_loader_ready,b_ready;
 wire [6:0] done,fault,parallel_ready;
 wire [447:0] parallel_rdata;
 assign mux_idle=&parallel_ready;
 assign b_ready=&parallel_ready;
 assign mux_loader_ready=parallel_ready[5];
 wire begin_accept=session_begin&&load_ready;
 wire loader_active=l_busy&&!cold_reset;
 // Host assertion remains an additional permission gate; actual CRC
 // authorization is mandatory for every asset in production.
 wire accepted_slot=slot_begin&&loader_active;
 wire accepted_word=in_valid&&in_ready&&loader_active;
 wire commit_intent=session_commit&&loader_active&&asset_auth_ok&&runtime_quiesced;
 wire host_abort=loader_active&&(session_abort||!runtime_quiesced||
                   (session_commit&&!asset_auth_ok));
 wire auth_abort,auth_fault,auth_verified,commit_allowed;
 wire abort_loader=host_abort||auth_abort;
 wire loader_loaded,l_slot_done;
 wire [8:0] loader_slots;
 reg slot_done_q,warm_rearm,mirror_active;
 reg [16:0] mirror_next;
 // Only report slot completion to the host after CRC acceptance; this
 // naturally gives the host an extra cycle for the authenticated bitmap.
 assign slot_done=slot_done_q&&!auth_fault&&!l_fault;
 assign loaded_slots=auth_slots;
 assign assets_loaded=loader_loaded&&auth_verified;
 // A malformed offset cannot write the mirror, even if the loader's
 // ready signal was high before rejecting that transfer at the edge.
 assign sound_rom_write=accepted_word&&mirror_active&&!abort_loader&&
                        in_byte_offset=={8'b0,mirror_next}&&in_byte_offset<25'h10000;
 assign sound_rom_addr=in_byte_offset[15:1];
 assign sound_rom_word=in_word;
 always @(posedge clk)begin
  if(cold_reset)begin slot_done_q<=0;mirror_active<=0;mirror_next<=0;warm_rearm<=0;end
  else begin
   slot_done_q<=l_slot_done;
   warm_rearm<=warm_clear&&warm_clear_ready;
   if(begin_accept||abort_loader||l_fault||auth_fault||l_slot_done)mirror_active<=0;
   else if(accepted_slot)begin mirror_active<=slot_id==4'd1;mirror_next<=0;end
   else if(sound_rom_write)mirror_next<=mirror_next+17'd2;
  end
 end
 // TEST_SLOT_BYTES=16 preserves the established composed-stage synthetic
 // payload. TEST_SLOT_BYTES=8 uses the auth unit-test vectors. Never use
 // either nonzero value in a production build.
 dg_pocket_asset_auth #(.TEST_SHORT_SLOTS(TEST_SLOT_BYTES==16?2:TEST_SLOT_BYTES==8?1:0)) auth(
  .clk(clk),.reset(cold_reset),.session_begin(begin_accept),.session_abort(host_abort),
  .region_jp(region_jp),.slot_begin(accepted_slot),.slot_id(slot_id),
  .word_accepted(accepted_word),.in_word(in_word),.slot_done(l_slot_done),
  .commit_request(commit_intent),.loader_fault(l_fault),
  .commit_allow(asset_commit_ready),.commit_valid(commit_allowed),.abort_loader(auth_abort),
  .authenticated(auth_verified),.fault(auth_fault),.auth_slots(auth_slots)
 );
 // Include both new-commit and warm-reset clear transition. Warm clear
 // drops the clear sequencer's admission input for one clock only.
 assign load_busy=l_busy||c_busy||warm_rearm||(assets_loaded&&!c_game_ready&&!c_fault);
 assign load_fault=l_fault||auth_fault||c_fault||upper_clear_fault;
 assign game_ready=upper_initialized&&c_game_ready&&assets_loaded&&!load_fault&&!cold_reset&&!warm_rearm;
 assign memory_idle=mux_idle&&b_ready&&d_idle&&!(|runtime_req)&&!upper_req&&!(|phy_req);
 assign load_ready=upper_initialized&&!upper_clear_fault&&runtime_quiesced&&memory_idle&&!arm_req&&!pb_req&&
                   !load_busy&&!cold_reset&&!auth_abort;
 assign warm_clear_ready=runtime_quiesced&&memory_idle&&!arm_req&&!pb_req&&
                         game_ready&&!session_begin&&!cold_reset;
 always @(posedge clk)begin
  if(cold_reset)begin_rejected<=0;
  else begin_rejected<=session_begin&&!load_ready;
 end
 dg_pocket_asset_loader #(.SMALL_SLOT_BYTES(TEST_SLOT_BYTES)) loader(
  .clk(clk),.reset(cold_reset),.session_begin(begin_accept),
  .session_abort(abort_loader),.session_commit(commit_allowed),
  .slot_begin(slot_begin&&loader_active),.slot_end(slot_end&&loader_active),
  .slot_id(slot_id),.slot_size_bytes(slot_size_bytes),
  .in_valid(in_valid&&loader_active),.in_byte_offset(in_byte_offset),.in_word(in_word),
  .in_ready(in_ready),.slot_done(l_slot_done),.loaded_slots(loader_slots),
  .loaded(loader_loaded),.fault(l_fault),.busy(l_busy),
  .mem_req(l_req),.mem_write(l_wr),.mem_addr(l_addr),.mem_words(l_words),
  .mem_wdata(l_wdata),.mem_mask(l_mask),.mem_ready(l_ready),
  .mem_done(done[5]&&l_busy),.mem_fault(fault[5])
 );
 dg_pocket_cold_clear #(.TEST_ARM_WORDS(TEST_ARM_WORDS),.TEST_DVI_WORDS(TEST_DVI_WORDS)) clear(
  .clk(clk),.reset(cold_reset),.assets_loaded(assets_loaded&&!warm_rearm),.game_ready(c_game_ready),
  .busy(c_busy),.fault(c_fault),.mem_req(c_req),.mem_write(c_wr),.mem_addr(c_addr),
  .mem_words(c_words),.mem_wdata(c_wdata),.mem_mask(c_mask),.mem_ready(c_ready),
  .mem_done(done[5]&&!l_busy),.mem_fault(fault[5])
 );
 // Mux loader service must not be double-claimed. Begin gate ensures clear
 // is idle before loader starts; clear only starts after loaded commit.
 assign l_ready=mux_loader_ready&&l_busy&&!c_busy;
 assign c_ready=mux_loader_ready&&c_busy&&!l_busy;
 wire game_access=game_ready&&!runtime_quiesced;
 assign arm_ready=d_arm_ready&&game_access;
 assign pb_ready=d_pb_ready&&game_access;
 dg_pocket_dvi_rom_port #(.SHARED_ARM_PB_WORD(SHARED_ARM_PB_WORD)) dvi(
  .clk(clk),.reset(cold_reset),.raw_verified(game_ready),
  .decoded_verified(game_ready),.asset_loading(!game_ready),
  .arm_req(arm_req&&game_access),.arm_offset(arm_offset),.arm_ready(d_arm_ready),
  .arm_done(arm_done),.arm_fault(arm_fault),.arm_data(arm_data),
  .pb_req(pb_req&&game_access),.pb_byte(pb_byte),.pb_addr(pb_addr),.pb_ready(d_pb_ready),
  .pb_done(pb_done),.pb_fault(pb_fault),.pb_data(pb_data),
  .mem_req(d_req),.mem_addr(d_addr),.mem_words(d_words),.mem_done(done[4]),
  .mem_fault(fault[4]),.mem_data(parallel_rdata[287:256]),.idle(d_idle)
 );
 // Independent logical requests, but loader/clear remains mutually exclusive
 // with gameplay. Each bank has one guard and round-robin arbitration.
 // Q012 physical reachability by slot 6..0: upper SRAM, loader all,
 // DVI raw/decoded SDRAM+PSRAM0, audio PSRAM1, GFX SDRAM,
 // DVI RAM PSRAM0, ARM ROM/RAM SDRAM+SRAM.
 dg_pocket_parallel_backend_rowtail_p005 #(.N(7),.CLIENT_BANK_MASKS(28'h8f34129),.FAST_OTHER_GAP(1)) backend(
 .clk(clk),.cold_reset(cold_reset),
 .req({upper_req,(l_busy?l_req:c_req)&&!game_ready,d_req&&game_ready,(runtime_req & {4{game_ready}})}),
 .write({upper_write,l_busy?l_wr:c_wr,1'b0,runtime_write}),
 .addr({upper_addr,l_busy?l_addr:c_addr,d_addr,runtime_addr}),
 .words({upper_words,l_busy?l_words:c_words,d_words,runtime_words}),
 .wdata({upper_wdata,l_busy?l_wdata:c_wdata,64'b0,runtime_wdata}),
 .mask({upper_mask,l_busy?l_mask:c_mask,8'b0,runtime_mask}),
 .ready(parallel_ready),.done(done),.fault(fault),.rdata(parallel_rdata),
 .phy_req(phy_req),.phy_write(phy_write),.phy_addr(phy_addr),.phy_words(phy_words),
 .phy_wdata(phy_wdata),.phy_mask(phy_mask),.phy_done(phy_done),.phy_fault(phy_fault),.phy_rdata(phy_rdata)
 );
 assign upper_done=done[6];assign upper_fault=fault[6];assign upper_rdata=parallel_rdata[447:384];
 assign runtime_done=done[3:0];assign runtime_fault=fault[3:0];assign runtime_rdata=parallel_rdata[255:0];
endmodule
