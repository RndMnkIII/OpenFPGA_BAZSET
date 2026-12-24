// Generated source-qualified native cache with explicit owner and physical remap.
module p008_qos_shell_adapter #(parameter bit ENABLE_STREAM=0, ENABLE_LANE3_STREAM=0) (
 input wire side_enable,pp_enable,hot_upper,
 // SD endpoint valid only with the new profile3 raw ROM/memory layout.
 input wire sd_enable,
 output wire sd_request,
 output wire [18:0] sd_line_addr,
 input wire sd_valid,sd_resp_error,
 input wire [127:0] sd_data,
 output logic sd_fault,
 output wire sd_active,
 output wire side_req,
 output wire [23:0] side_pa,
 input wire side_done,
 input wire [127:0] side_dout,
 input logic clk,rst,sample_cen,mixer_busy,
 input logic [1:0] profile,input logic p2_si,
 input logic [3:0] mixer_voice,
 output wire bound_fault,phase_fault,pcm_guard,pcm_budget_valid,
 output wire [4:0] pcm_remaining,
 output wire [11:0] pcm_slack,
 input logic [4:0] rd,wr,flush,
 input logic [4:0][26:0] a,
 input logic [127:0] in2,
 input logic [31:0] in3,
 input logic [15:0] mask2,
 input logic [3:0] mask3,
 output wire [4:0] ok,flushing,fdone,
 output wire [127:0] q0,q1,q2,q4,
 output wire [31:0] q3,
 output wire phys_req,phys_wr,phys_stream,
 input wire stream_valid,stream_retired,stream_fault,
 input wire [15:0] stream_data,
 output wire stream_take,
 output wire [1:0] phys_bank,
 output wire [25:0] phys_addr,
 output wire [127:0] phys_din,
 input logic phys_done,
 input logic [127:0] phys_dout,phys_dout_hi,
 output wire gfx_wait,cpu_wait,
 output wire [2:0] diag_owner, output wire [11:0] diag_bound_first,
 output wire diag_strict,
 output logic fault,
 input logic shadow_epoch_reset,shadow_runtime_active,shadow_admission_abort,
 output wire shadow_init_done,output wire [10:0] shadow_used_count,
 output wire shadow_fault,output wire [26:0] shadow_fault_addr,
 output wire [2:0] shadow_fault_owner,shadow_fault_status,output wire shadow_fault_wr
);
wire [24:1] ext_addr;
wire [1:0] ba;
wire [2:0] owner;
wire er,ew,ack,dok,rdy,owner_active;
wire legacy_ack,legacy_dok,legacy_rdy;
wire [11:0] short_cost_bound=(profile==2||profile==3||(profile==0&&p2_si))?12'd320:profile==1?12'd104:12'd73;
wire [11:0] long_cost_bound=(profile==0&&!p2_si)?12'd225:12'd320;
wire [4:0] pcm_accept_fixed;
 p008_qos_shell_monitor monitor(.clk,.rst,.profile,.p2_si,.sample_cen,.mixer_busy,.mixer_voice,.owner_active,.owner_rdy(rdy),.owner,
 .pcm_guard,.pcm_budget_valid,.pcm_remaining,.pcm_slack,.pcm_accept_fixed,.bound_fault,.phase_fault,.phys_req(phys_req),.diag_bank(phys_bank),.diag_bound_first);
assign diag_owner=owner; assign diag_strict=pcm_guard&&!pcm_budget_valid;
wire [15:0] dat,wd;
wire side_rd,side_ack,side_dok,side_rdy,side_error,side_wr;
wire [15:0] side_data;
wire [26:0] side_addr,side_req_addr;
assign side_pa=side_req_addr[23:0];
p099_read_stream side_bridge(.clk,.rst,.rd(side_rd),.addr(side_addr),.dout(side_data),.ack(side_ack),.dok(side_dok),.rdy(side_rdy),.error(side_error),
 .req(side_req),.req_addr(side_req_addr),.done(side_done),.data(side_dout));

// PP is immutable even on a cache hit: reject before DMA cache admission.
wire pp_dma_range=a[2][26:24]==3'd6;
wire pp_dma_denied=pp_dma_range && (wr[2] || (rd[2] && (!pp_enable || (profile==3 && a[2][23:20]!=4'h0))));
wire cache_ok2,lane2_cache_wr,lane2_cache_rd,gate_ready,shadow_slot_valid,gate_ok2;
wire p3_shadow=(a[2][26:23]==4'h1);
wire p3_gfx=(a[2][26]^a[2][25]);
wire p3_pp=pp_enable&&(a[2][26:20]==7'h60);
wire p3_primary_snapshot=(a[2][26:23]==4'he)||(a[2][26:19]==8'hf0);
wire p3_lane2_denied=(profile==3)&&((rd[2]&&(!p3_shadow&&!p3_gfx&&!p3_primary_snapshot&&!p3_pp))||
     (wr[2]&&(!p3_shadow&&!p3_primary_snapshot))||(rd[2]&&wr[2])||((rd[2]||wr[2])&&a[2][3:0]!=0));
assign ok[2]=gate_ok2&&!p3_lane2_denied;
wire [10:0] shadow_slot,shadow_slot_page;
wire [26:0] logical_base,logical_req;
wire backend_req,adapter_error,mapped,map_fault,pair_physical;
wire gate_active=profile!=3||(shadow_runtime_active&&sd_enable);
// A profile3 runtime using the ranked/direct map must not silently fall back
// to the old physical placement. The outer shell must hold reset until enabled.
wire bad_sd_mode=profile==3&&shadow_runtime_active&&(!sd_enable||pp_enable);
wire side_sd_fault,escaped_sd_req;
p517_direct_shadow_gate gate(.clk,.rst(shadow_epoch_reset),.profile,.abort(shadow_admission_abort),
 .lane2_rd(rd[2]&&gate_active&&!p3_lane2_denied),.lane2_wr(wr[2]&&gate_active&&!p3_lane2_denied),.lane2_addr(a[2]),.lane2_mask(mask2),
 .cache_ok(cache_ok2),.lane2_cache_rd,.lane2_cache_wr,.lane2_ok(gate_ok2),
 .backend_req(backend_req&&gate_active),.backend_owner(owner),.backend_wr(phys_wr),.backend_addr(logical_req),
 .backend_done(phys_done&&phys_req),.backend_ready(gate_ready),.shadow_slot_valid,.shadow_slot,.shadow_slot_page,
 .init_done(shadow_init_done),.used_count(shadow_used_count),.fault(shadow_fault),
 .fault_addr(shadow_fault_addr),.fault_owner(shadow_fault_owner),.fault_status(shadow_fault_status),.fault_wr(shadow_fault_wr));
assign flushing[0]=0;assign flushing[1]=0;assign flushing[4]=0;
assign fdone[0]=0;assign fdone[1]=0;assign fdone[4]=0;
p008_qos_shell_cache_mux #(.PREDECODE_FIXED(1),.SPLIT_STREAM_LANE0(1),.SPLIT_STREAM_LANE3(ENABLE_STREAM&&ENABLE_LANE3_STREAM),.WRITE_LANES(8'h0c),.SDRAM_AW(25),.FULL0(1),.AW0(27),.BLOCKS0(512),.BLKSIZE0(32),.DW0(128),.INDEX_HASH0(2),
.FULL1(1),.AW1(27),.BLOCKS1(16),.BLKSIZE1(16),.DW1(128),
.FULL2(1),.AW2(27),.BLOCKS2(128),.BLKSIZE2(16),.DW2(128),.INVAL_MASK2(8'h01),.TAG_BLOCK_RAM2(1),
.FULL3(1),.AW3(27),.BLOCKS3(1024),.BLKSIZE3(16),.DW3(32),.ENDIAN3(1),.INVAL_MASK3(8'h11),
.FULL4(1),.AW4(27),.BLOCKS4(16),.BLKSIZE4(64),.DW4(128)) dut(
.rst,.clk,.profile,.p2_si,.sd_enable(sd_enable&&(profile!=3||shadow_runtime_active)&&!shadow_fault),
.sd_request,.sd_line_addr,.sd_valid,.sd_resp_error,.sd_data,.sd_fault(side_sd_fault),.sd_active,
.side_enable(side_enable&&(profile==1||profile==2||(profile==3&&shadow_runtime_active&&!shadow_fault))),.side_profile0(1'b0),.side_hot_layout(profile==1&&pp_enable),.side_rd,.side_addr,.side_ack,.side_dok,.side_rdy,.side_data,.pcm_guard,.pcm_budget_valid,.pcm_remaining,.pcm_slack,.pcm_accept_fixed,.short_cost_bound,.long_cost_bound,
.addr0(a[0][26:4]),.dout0(q0),.rd0(rd[0]),.wr0(1'b0),.din0(128'd0),.wdsn0(16'hffff),.ok0(ok[0]),.flush0(1'b0),.flushing0(),.flush_done0(),
.addr1(a[1][26:4]),.dout1(q1),.rd1(rd[1]),.wr1(1'b0),.din1(128'd0),.wdsn1(16'hffff),.ok1(ok[1]),.flush1(1'b0),.flushing1(),.flush_done1(),
.addr2(a[2][26:4]),.dout2(q2),.rd2(lane2_cache_rd&&!pp_dma_denied),.wr2(lane2_cache_wr&&!pp_dma_denied),.din2(in2),.wdsn2(mask2),.ok2(cache_ok2),.flush2(flush[2]),.flushing2(flushing[2]),.flush_done2(fdone[2]),
.addr3(a[3][26:2]),.dout3(q3),.rd3(rd[3]),.wr3(wr[3]),.din3(in3),.wdsn3(mask3),.ok3(ok[3]),.flush3(flush[3]),.flushing3(flushing[3]),.flush_done3(fdone[3]),
.addr4(a[4][26:4]),.dout4(q4),.rd4(rd[4]),.ok4(ok[4]),.flush4(1'b0),.flushing4(),.flush_done4(),
.addr5(0),.dout5(),.rd5(1'b0),.ok5(),.flush5(1'b0),.flushing5(),.flush_done5(),
.addr6(0),.dout6(),.rd6(1'b0),.ok6(),.flush6(1'b0),.flushing6(),.flush_done6(),
.addr7(0),.dout7(),.rd7(1'b0),.ok7(),.flush7(1'b0),.flushing7(),.flush_done7(),
.burst_owner(owner),.qos_owner_active(owner_active),.addr(ext_addr),.ba,.rd(er),.wr(ew),.din(dat),.dout(wd),.ack,.dst(1'b0),.dok,.rdy,.legacy_ack,.legacy_dok,.legacy_rdy);

assign gfx_wait=rd[0]&&!ok[0]; assign cpu_wait=(rd[3]||wr[3])&&!ok[3];
p004_native_xl_decode inverse(.native_addr(ext_addr),.native_ba(ba),.logical_addr(logical_base));
// Stream eligibility is derived from actual mapped request and retained by the
// adapter; mailbox admission (not this eligibility) arms the CDC bridge.
wire stream_admit=ENABLE_STREAM&&phys_req&&!phys_wr&&phys_bank==0&&
    ((owner==0&&pair_physical)||(ENABLE_LANE3_STREAM&&owner==3&&!pair_physical));
p004_burst_adapter #(.ENABLE_SHORT_STREAM(ENABLE_STREAM&&ENABLE_LANE3_STREAM)) bridge(.clk,.rst,.rd(er&&!fault),.wr(ew&&!fault),
 .long_line(owner==4),.pair_line(owner==0),.pair_physical,.stream_admit,.stream_valid,.stream_retired,.stream_fault,.stream_data,.stream_mode(phys_stream),.stream_take,.addr(logical_base),.din(wd),.dout(dat),.ack,.dok,.rdy,.error(adapter_error),
 .req(backend_req),.req_wr(phys_wr),.req_addr(logical_req),.req_din(phys_din),.done(phys_done&&phys_req),.req_dout(phys_dout),.req_dout_hi(phys_dout_hi),.legacy_ack,.legacy_dok,.legacy_rdy);
`ifdef SIMULATION
always @(posedge clk) if(!rst && phys_stream && !(owner==0||(ENABLE_LANE3_STREAM&&owner==3))) $fatal(1,"Stream owner outside lane0/qualified lane3");
`endif
// Direct shadow admission remains protocol guarded. Ranked map supplies
// only physical requests to the main adapter: SD bypass must intercept any
// allowed tail read earlier. A leaked SD request is fail-held, never aliased.
p517_runtime_map map(.profile,.p2_si,.pp_enable,.hot_upper,.runtime_active(gate_active),
 .backend_req,.backend_ready(gate_ready),.backend_wr(phys_wr),.fault(fault||shadow_fault),
 .backend_owner(owner),.backend_addr(logical_req),.nbytes(6'd16),
 .mapped,.phys_req,.sd_req(escaped_sd_req),.pair_physical,
 .map_fault,.phys_bank,.phys_addr,.sd_offset(),.sd_file_offset());
always_ff @(posedge clk) begin
 if(rst)begin fault<=0;sd_fault<=0;end
 else begin
   if(side_sd_fault||escaped_sd_req||bad_sd_mode)sd_fault<=1;
   if(p3_lane2_denied || pp_dma_denied || side_error || adapter_error ||
     map_fault || shadow_fault || (phys_done&&!phys_req) ||
     side_sd_fault || escaped_sd_req || bad_sd_mode) fault<=1;
 end
end
endmodule
