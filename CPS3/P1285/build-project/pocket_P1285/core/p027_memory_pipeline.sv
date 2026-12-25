// P005 source-only complete normalized memory chain; no PLL/APF pin timing claim.
module p006_memory_pipeline #(parameter bit ENABLE_STREAM=0, ENABLE_LANE3_STREAM=0) (
 input logic clk,mem_clk,rst,
 input logic main_fast_sys, // P1244 RE-only fast main PSRAM reads
 input logic side_fast_sys, // P1243 SI-only fast program reader (static per title)
 input logic side_allow,side_source_req,
 input logic [23:0] side_source_addr,
 output wire side_source_done,
 output wire [127:0] side_source_data,
 input logic dram_clk_fwd,cram0_clk_fwd,cram1_clk_fwd,
 input logic load_mode,
 input logic asset_req,
 input logic [1:0] asset_bank,
 input logic [25:0] asset_addr,
 input logic [31:0] asset_data,
 output logic asset_done,
 input logic game_req,game_wr,game_stream,
 input wire game_stream_take,
 output wire game_stream_valid,game_stream_retired,game_stream_fault,
 output wire [15:0] game_stream_data,
 input logic [1:0] game_bank,
 input logic [25:0] game_addr,
 input logic [127:0] game_din,
 output logic game_done,
 output logic [127:0] game_dout,
 output wire [127:0] pair_hi,
 output logic memory_ready, fault, source_idle, destination_idle,
 output wire [2:0] boot_bank_ready,
 output wire [7:0] psram_fault_detail,
 output wire [12:0] dram_a,
 output wire [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire [21:16] cram0_a,cram1_a,
 inout wire [15:0] cram0_dq,cram1_dq,
 input wire cram0_wait,cram1_wait,
 output wire cram0_clk,cram0_adv_n,cram0_cre,cram0_ce0_n,cram0_ce1_n,cram0_oe_n,cram0_we_n,cram0_ub_n,cram0_lb_n,
 output wire cram1_clk,cram1_adv_n,cram1_cre,cram1_ce0_n,cram1_ce1_n,cram1_oe_n,cram1_we_n,cram1_ub_n,cram1_lb_n
);
wire req,wr,stream,done,owner_fault,cdc_fault;
wire [1:0] bank;
wire [25:0] addr;
wire [127:0] din,dout;
wire [15:0] dsn;
wire d_req,d_wr,d_stream,d_done,d_fault,dispatch_fault,s_ready,s_idle,owner_idle;
wire s_stream_admit,d_stream_admit,raw_stream_valid;
wire [15:0] raw_stream_data;
wire stream_s_idle,stream_d_idle;
wire [1:0] d_bank;
wire [25:0] d_addr;
wire [127:0] d_din,d_dout;
wire [15:0] d_dsn;
wire [2:0] bank_req,bank_ready,bank_done,bank_error;
wire [2:0] raw_bank_ready,raw_bank_done;
wire side_mem_req,side_lock,side_d_idle,side_s_idle,side_s_fault,side_d_fault;
wire [23:0] side_mem_addr;
wire side_pin_ready,side_pin_done,side_pin_error;wire [127:0] side_pin_data;
wire legacy_destination_idle;
assign bank_ready={raw_bank_ready[2],raw_bank_ready[1]&&!side_lock,raw_bank_ready[0]};
assign bank_done={raw_bank_done[2],raw_bank_done[1]&&!side_mem_req,raw_bank_done[0]};
assign destination_idle=legacy_destination_idle&&side_d_idle&&(!ENABLE_STREAM||stream_d_idle);
p098_locked_read side_transport(.s_clk(clk),.d_clk(mem_clk),.rst,.s_req(side_source_req),.s_allow(side_allow),.s_addr(side_source_addr),
 .s_ready(),.s_idle(side_s_idle),.s_done(side_source_done),.s_fault(side_s_fault),.s_dout(side_source_data),
 .d_req(side_mem_req),.d_addr(side_mem_addr),.d_ready(side_pin_ready&&!bank_req[1]),.d_done(side_pin_done),
 .d_error(side_pin_error),.d_dout(side_pin_data),.d_idle(side_d_idle),.d_lock(side_lock),.d_fault(side_d_fault));
wire bank_wr;
wire [25:0] bank_addr;
wire [127:0] bank_din;
wire [15:0] bank_dsn;
wire [2:0][127:0] bank_dout;
logic mem_init,transport_ready;
(* async_reg="true", preserve *) logic [1:0] src_release,dst_release;
always_ff @(posedge clk or posedge rst) if(rst)src_release<=0;else src_release<={src_release[0],1'b1};
always_ff @(posedge mem_clk or posedge rst) if(rst)dst_release<=0;else dst_release<={dst_release[0],1'b1};
wire src_rst=!src_release[1],dst_rst=!dst_release[1];
(* async_reg="true", preserve *) logic side_fast_meta,side_fast;
always_ff @(posedge mem_clk) begin side_fast_meta<=side_fast_sys; side_fast<=side_fast_meta; end
(* async_reg="true", preserve *) logic main_fast_meta,main_fast;
always_ff @(posedge mem_clk) begin main_fast_meta<=main_fast_sys; main_fast<=main_fast_meta; end
(* async_reg="true", preserve *) logic init_meta,init_sync,fault_meta,fault_sync;
always_ff @(posedge mem_clk) begin
 if(dst_rst)mem_init<=0;else if(&bank_ready)mem_init<=1;
end
always_ff @(posedge clk) begin
 if(src_rst)begin init_meta<=0;init_sync<=0;fault_meta<=0;fault_sync<=0;transport_ready<=0;end
 else begin if(s_ready)transport_ready<=1;init_meta<=mem_init;init_sync<=init_meta;fault_meta<=dispatch_fault|d_fault;fault_sync<=fault_meta;end
end
assign boot_bank_ready=bank_ready;
assign fault=owner_fault|cdc_fault|fault_sync|side_s_fault|game_stream_fault;
assign memory_ready=init_sync&&transport_ready&&!fault;
assign source_idle=owner_idle&&s_idle&&side_s_idle&&(!ENABLE_STREAM||stream_s_idle);
p005_memory_owner #(.ENABLE_STREAM(ENABLE_STREAM)) ownership(.clk,.rst(src_rst),.load_mode,.asset_req,.asset_bank,.asset_addr,.asset_data,.asset_done,
 .game_req,.game_wr,.game_stream,.game_bank,.game_addr,.game_din,.game_done,.game_dout,
 .req,.wr,.stream,.bank,.addr,.din,.dsn,.done,.backend_fault(cdc_fault|fault_sync),.dout,.idle(owner_idle),.fault(owner_fault));
p005_physical_cdc #(.ENABLE_STREAM(ENABLE_STREAM),.ENABLE_SHORT_STREAM(ENABLE_STREAM&&ENABLE_LANE3_STREAM)) crossing(.s_clk(clk),.d_clk(mem_clk),.rst,.s_req(req),.s_wr(wr),.s_stream(stream),.s_stream_admit,.s_bank(bank),.s_addr(addr),.s_din(din),.s_dsn(dsn),
 .s_ready,.s_idle,.s_done(done),.s_fault(cdc_fault),.s_dout(dout),
 .d_req,.d_wr,.d_stream,.d_stream_admit,.d_bank,.d_addr,.d_din,.d_dsn,.d_done,.d_dout,.d_idle(legacy_destination_idle),.d_fault);
p005_bank_dispatch dispatch(.clk(mem_clk),.rst(dst_rst),.req(d_req),.wr(d_wr),.bank(d_bank),.addr(d_addr),.din(d_din),.dsn(d_dsn),
 .done(d_done),.fault(dispatch_fault),.dout(d_dout),.bank_req,.bank_wr,.bank_addr,.bank_din,.bank_dsn,.bank_ready,.bank_done,.bank_error,.bank_dout);
// Physical stream pulses exist solely inside an admitted graphics SDR pair.
wire admitted_sdr_pair=d_req&&d_stream&&bank_req[0]&&!bank_wr&&(bank_addr[0]||ENABLE_LANE3_STREAM);
p539_stream_cdc #(.ENABLE_SHORT_STREAM(ENABLE_STREAM&&ENABLE_LANE3_STREAM)) stream_cdc(.src_clk(clk),.dst_clk(mem_clk),.rst,
 .src_admit(s_stream_admit),.dst_admit(d_stream_admit),.src_pair(addr[0]),.dst_pair(d_addr[0]),
 .dst_push(admitted_sdr_pair&&raw_stream_valid),.dst_data(raw_stream_data),
 .dst_retire(admitted_sdr_pair&&raw_bank_done[0]),.dst_error((admitted_sdr_pair&&bank_error[0])||(d_req&&d_stream&&dispatch_fault)),
 .src_take(ENABLE_STREAM&&game_stream_take),.src_valid(game_stream_valid),.src_data(game_stream_data),
 .src_retired(game_stream_retired),.src_fault(game_stream_fault),.src_idle(stream_s_idle),.dst_idle(stream_d_idle));
p005_memory_pins pins(.mem_rst(dst_rst),.bank_ready(raw_bank_ready),.bank_done(raw_bank_done),.side_mem_req,.side_mem_addr,.*);
endmodule
