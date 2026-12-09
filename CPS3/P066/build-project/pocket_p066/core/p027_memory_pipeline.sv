// P005 source-only complete normalized memory chain; no PLL/APF pin timing claim.
module p006_memory_pipeline (
 input logic clk,mem_clk,rst,
 input logic dram_clk_fwd,cram0_clk_fwd,cram1_clk_fwd,
 input logic load_mode,
 input logic asset_req,
 input logic [1:0] asset_bank,
 input logic [25:0] asset_addr,
 input logic [31:0] asset_data,
 output logic asset_done,
 input logic game_req,game_wr,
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
wire req,wr,done,owner_fault,cdc_fault;
wire [1:0] bank;
wire [25:0] addr;
wire [127:0] din,dout;
wire [15:0] dsn;
wire d_req,d_wr,d_done,d_fault,dispatch_fault,s_ready,s_idle,owner_idle;
wire [1:0] d_bank;
wire [25:0] d_addr;
wire [127:0] d_din,d_dout;
wire [15:0] d_dsn;
wire [2:0] bank_req,bank_ready,bank_done,bank_error;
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
(* async_reg="true", preserve *) logic init_meta,init_sync,fault_meta,fault_sync;
always_ff @(posedge mem_clk) begin
 if(dst_rst)mem_init<=0;else if(&bank_ready)mem_init<=1;
end
always_ff @(posedge clk) begin
 if(src_rst)begin init_meta<=0;init_sync<=0;fault_meta<=0;fault_sync<=0;transport_ready<=0;end
 else begin if(s_ready)transport_ready<=1;init_meta<=mem_init;init_sync<=init_meta;fault_meta<=dispatch_fault|d_fault;fault_sync<=fault_meta;end
end
assign boot_bank_ready=bank_ready;
assign fault=owner_fault|cdc_fault|fault_sync;
assign memory_ready=init_sync&&transport_ready&&!fault;
assign source_idle=owner_idle&&s_idle;
p005_memory_owner ownership(.clk,.rst(src_rst),.load_mode,.asset_req,.asset_bank,.asset_addr,.asset_data,.asset_done,
 .game_req,.game_wr,.game_bank,.game_addr,.game_din,.game_done,.game_dout,
 .req,.wr,.bank,.addr,.din,.dsn,.done,.backend_fault(cdc_fault|fault_sync),.dout,.idle(owner_idle),.fault(owner_fault));
p005_physical_cdc crossing(.s_clk(clk),.d_clk(mem_clk),.rst,.s_req(req),.s_wr(wr),.s_bank(bank),.s_addr(addr),.s_din(din),.s_dsn(dsn),
 .s_ready,.s_idle,.s_done(done),.s_fault(cdc_fault),.s_dout(dout),
 .d_req,.d_wr,.d_bank,.d_addr,.d_din,.d_dsn,.d_done,.d_dout,.d_idle(destination_idle),.d_fault);
p005_bank_dispatch dispatch(.clk(mem_clk),.rst(dst_rst),.req(d_req),.wr(d_wr),.bank(d_bank),.addr(d_addr),.din(d_din),.dsn(d_dsn),
 .done(d_done),.fault(dispatch_fault),.dout(d_dout),.bank_req,.bank_wr,.bank_addr,.bank_din,.bank_dsn,.bank_ready,.bank_done,.bank_error,.bank_dout);
p005_memory_pins pins(.mem_rst(dst_rst),.*);
endmodule
