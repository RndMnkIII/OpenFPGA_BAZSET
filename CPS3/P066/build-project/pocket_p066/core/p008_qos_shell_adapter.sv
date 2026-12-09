// Generated source-qualified native cache with explicit owner and physical remap.
module p008_qos_shell_adapter (
 input logic clk,rst,sample_cen,mixer_busy,
 input logic [1:0] profile,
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
 output wire phys_req,phys_wr,
 output wire [1:0] phys_bank,
 output wire [25:0] phys_addr,
 output wire [127:0] phys_din,
 input logic phys_done,
 input logic [127:0] phys_dout,phys_dout_hi,
 output wire gfx_wait,cpu_wait,
 output wire [2:0] diag_owner, output wire [11:0] diag_bound_first,
 output wire diag_strict,
 output logic fault
);
wire [24:1] ext_addr;
wire [1:0] ba;
wire [2:0] owner;
wire er,ew,ack,dok,rdy,owner_active;
wire [11:0] short_cost_bound=12'd73,long_cost_bound=12'd225;
p008_qos_shell_monitor monitor(.clk,.rst,.sample_cen,.mixer_busy,.mixer_voice,.owner_active,.owner_rdy(rdy),.owner,
 .pcm_guard,.pcm_budget_valid,.pcm_remaining,.pcm_slack,.bound_fault,.phase_fault,.diag_bank(phys_bank),.diag_bound_first);
assign diag_owner=owner; assign diag_strict=pcm_guard&&!pcm_budget_valid;
wire [15:0] dat,wd;
assign flushing[0]=0;assign flushing[1]=0;assign flushing[4]=0;
assign fdone[0]=0;assign fdone[1]=0;assign fdone[4]=0;
p008_qos_shell_cache_mux #(.SDRAM_AW(25),.FULL0(1),.AW0(27),.BLOCKS0(512),.BLKSIZE0(32),.DW0(128),.INDEX_HASH0(2),
.FULL1(1),.AW1(27),.BLOCKS1(16),.BLKSIZE1(16),.DW1(128),
.FULL2(1),.AW2(27),.BLOCKS2(128),.BLKSIZE2(16),.DW2(128),.INVAL_MASK2(8'h01),.TAG_BLOCK_RAM2(1),
.FULL3(1),.AW3(27),.BLOCKS3(512),.BLKSIZE3(16),.DW3(32),.ENDIAN3(1),.INVAL_MASK3(8'h10),
.FULL4(1),.AW4(27),.BLOCKS4(16),.BLKSIZE4(64),.DW4(128)) dut(
.rst,.clk,.pcm_guard,.pcm_budget_valid,.pcm_remaining,.pcm_slack,.short_cost_bound,.long_cost_bound,
.addr0(a[0][26:4]),.dout0(q0),.rd0(rd[0]),.wr0(1'b0),.din0(128'd0),.wdsn0(16'hffff),.ok0(ok[0]),.flush0(1'b0),.flushing0(),.flush_done0(),
.addr1(a[1][26:4]),.dout1(q1),.rd1(rd[1]),.wr1(1'b0),.din1(128'd0),.wdsn1(16'hffff),.ok1(ok[1]),.flush1(1'b0),.flushing1(),.flush_done1(),
.addr2(a[2][26:4]),.dout2(q2),.rd2(rd[2]),.wr2(wr[2]),.din2(in2),.wdsn2(mask2),.ok2(ok[2]),.flush2(flush[2]),.flushing2(flushing[2]),.flush_done2(fdone[2]),
.addr3(a[3][26:2]),.dout3(q3),.rd3(rd[3]),.wr3(wr[3]),.din3(in3),.wdsn3(mask3),.ok3(ok[3]),.flush3(flush[3]),.flushing3(flushing[3]),.flush_done3(fdone[3]),
.addr4(a[4][26:4]),.dout4(q4),.rd4(rd[4]),.ok4(ok[4]),.flush4(1'b0),.flushing4(),.flush_done4(),
.addr5(0),.dout5(),.rd5(1'b0),.ok5(),.flush5(1'b0),.flushing5(),.flush_done5(),
.addr6(0),.dout6(),.rd6(1'b0),.ok6(),.flush6(1'b0),.flushing6(),.flush_done6(),
.addr7(0),.dout7(),.rd7(1'b0),.ok7(),.flush7(1'b0),.flushing7(),.flush_done7(),
.burst_owner(owner),.qos_owner_active(owner_active),.addr(ext_addr),.ba,.rd(er),.wr(ew),.din(dat),.dout(wd),.ack,.dst(1'b0),.dok,.rdy);

wire [26:0] logical_base,logical_req;
wire backend_req,adapter_error,mapped;
wire [25:0] mapped_addr;
// All legal remap ranges are 32B aligned. Character pair is a single SDR read.
wire pair_physical=(owner==0 || owner==4) && phys_bank==0 && !logical_req[4] && mapped;
assign phys_addr={mapped_addr[25:1],pair_physical};
assign gfx_wait=rd[0]&&!ok[0]; assign cpu_wait=(rd[3]||wr[3])&&!ok[3];
p004_native_xl_decode inverse(.native_addr(ext_addr),.native_ba(ba),.logical_addr(logical_base));
p004_burst_adapter bridge(.clk,.rst,.rd(er&&!fault),.wr(ew&&!fault),
 .long_line(owner==4),.pair_line(owner==0),.pair_physical,.addr(logical_base),.din(wd),.dout(dat),.ack,.dok,.rdy,.error(adapter_error),
 .req(backend_req),.req_wr(phys_wr),.req_addr(logical_req),.req_din(phys_din),.done(phys_done&&phys_req),.req_dout(phys_dout),.req_dout_hi(phys_dout_hi));
p025_multi_remap_compact map(.profile,.vaddr(logical_req),.nbytes(5'd16),.valid(mapped),.bank(phys_bank),.paddr(mapped_addr));
assign phys_req=backend_req&&mapped&&!fault;
always_ff @(posedge clk) begin
 if(rst) fault<=0;
 else if(adapter_error || (backend_req&&!mapped) || (phys_done&&!phys_req)) fault<=1;
end
endmodule
