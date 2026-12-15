// Physical-memory candidate seam. Shared transaction reset drains accepted work
// before clearing CDC caches; never reinitialize an active SDRAM bank. Power init is
// independent of loader transaction reset to avoid boot admission deadlock.
// No claim of physical timing or board pin/PLL integration.
module pocket_graphics_memory_frontend(
 input wire clk_sys,clk_mem,power_reset,transaction_reset,
 input wire read_phase_request,
 output wire initial_boot_ready,ext_run_ready,ext_fault,
 input wire ext_write,input wire [16:0] ext_word_addr,
 input wire [15:0] ext_data,input wire [1:0] ext_be,
 output wire ext_ready,
 input wire ext_flush,output wire ext_flush_ready,ext_done,
 input wire tile_req,sprite_req,input wire [15:0] tile_addr,sprite_addr,
 output wire tile_ready,tile_valid,sprite_ready,sprite_valid,
 output wire [15:0] tile_data,sprite_data,
 inout wire [15:0] dram_dq,output wire [12:0] dram_a,
 output wire [1:0] dram_ba,dram_dqm,
 output wire dram_nras,dram_ncas,dram_nwe,dram_ncs,dram_cke
);
 reg committed,boot_seen,run_live; reg [1:0] state; localparam RESET_PATH=0, ACTIVE=1, DRAIN=2; wire tx_hold; pocket_reset_release hold_tx(clk_sys,transaction_reset||power_reset,tx_hold); wire epoch_live=state==ACTIVE&&!tx_hold;
 wire txreset=power_reset||state==RESET_PATH;
 wire controller_reset=power_reset;
 wire controller_local_reset;
 pocket_reset_release mem_release(clk_sys,controller_reset,controller_local_reset);
 wire init,mem_fault,load_en,write_valid,write_ready,write_done;
 wire [16:0] wr_addr;wire [15:0] wr_data;wire [1:0] wr_be;
 wire write_pending,write_fault,co_fault,wr_ready_sys,fl_ready_sys,done_sys; wire co_write,co_ready,co_flush,co_flush_ready,co_done; wire [16:0] co_addr; wire [15:0] co_data; wire [1:0] co_be; assign ext_ready=epoch_live&&wr_ready_sys; assign ext_flush_ready=epoch_live&&fl_ready_sys; assign ext_done=epoch_live&&done_sys;
 (* async_reg="true" *) reg [1:0] mem_ready_s,mem_load_s,mem_fault_s;
 always @(posedge clk_sys or posedge power_reset)begin
  if(power_reset)begin boot_seen<=0;mem_ready_s<=0;mem_load_s<=0;mem_fault_s<=0;end
  else begin

   mem_ready_s<={mem_ready_s[0],!controller_local_reset&&!init};
   mem_load_s<={mem_load_s[0],load_en};
   mem_fault_s<={mem_fault_s[0],mem_fault};
   if(mem_ready_s[1])boot_seen<=1;
  end
 end
 assign initial_boot_ready=boot_seen;
 always @(posedge clk_sys or posedge txreset)
  if(txreset)committed<=0;else if(ext_done)committed<=1;
 pocket_rom_write_coalescer combine(.clk(clk_sys),.reset(txreset),.ext_write(ext_write&&epoch_live),.ext_word_addr(ext_word_addr),.ext_data(ext_data),.ext_be(ext_be),.ext_ready(wr_ready_sys),.ext_flush(ext_flush&&epoch_live),.ext_flush_ready(fl_ready_sys),.ext_done(done_sys),.ext_fault(co_fault),.out_write(co_write),.out_word_addr(co_addr),.out_data(co_data),.out_be(co_be),.out_ready(co_ready),.out_flush(co_flush),.out_flush_ready(co_flush_ready),.out_done(co_done),.out_fault(write_fault));
 pocket_sdram_write_sameclock write_path(
 .clk(clk_sys),.reset(txreset),.load_mode(!committed),
 .ext_write(co_write),.ext_word_addr(co_addr),.ext_data(co_data),.ext_be(co_be),
 .ext_ready(co_ready),.ext_flush(co_flush),.ext_flush_ready(co_flush_ready),.ext_done(co_done),.ext_fault(write_fault),
 .load_en_mem(load_en),.write_valid(write_valid),.write_word_addr(wr_addr),.write_data(wr_data),.write_be(wr_be),
 .write_ready(write_ready),.write_done(write_done),.mem_fault(mem_fault),.pending_sys(write_pending));
 wire tr,tv,sr,sv,tc_fault,sc_fault;
 wire [14:0] ta,sa,tma,sma;
 wire tbrdy,tbvalid,sbrdy,sbvalid;
 wire [31:0] tbdata,sbdata,tmdata,smdata;
 wire tmreq,tmready,tmvalid,smreq,smready,smvalid,tbusy,sbusy,tr_fault,sr_fault;
 wire trdy_internal,tvalid_internal,srdy_internal,svalid_internal;
 wire [15:0] td_internal,sd_internal;
 assign ext_fault=epoch_live&&(co_fault||mem_fault_s[1]||tc_fault||sc_fault||tr_fault||sr_fault);
 wire drained=!co_write&&!tr&&!sr&&!tbusy&&!sbusy&&!tbvalid&&!sbvalid&&!write_pending;
 always @(posedge clk_sys or posedge power_reset) begin
  if(power_reset)state<=RESET_PATH;
  else case(state)
   RESET_PATH:if(!tx_hold)state<=ACTIVE;
   ACTIVE:if(tx_hold)state<=DRAIN;
   DRAIN:if(drained)state<=RESET_PATH;
   default:state<=RESET_PATH;
  endcase
 end
 always @(posedge clk_sys or posedge txreset)begin
  if(txreset)run_live<=0;
  else if(!epoch_live||!read_phase_request||ext_fault)run_live<=0;
  else if(committed&&mem_ready_s[1]&&!mem_load_s[1]&&drained)run_live<=1;
 end
 assign ext_run_ready=run_live&&epoch_live&&read_phase_request&&!ext_fault&&!txreset;
 // Do not cancel a transaction on a host stop: drain the backend, mask
 // responses while stopped, and release only when both cache transfers idle.
 assign tile_ready=ext_run_ready&&trdy_internal;
 assign tile_valid=ext_run_ready&&tvalid_internal;
 assign tile_data=td_internal;
 assign sprite_ready=ext_run_ready&&srdy_internal;
 assign sprite_valid=ext_run_ready&&svalid_internal;
 assign sprite_data=sd_internal;
 pocket_wordpair_cache tile(clk_sys,txreset,tile_req&&ext_run_ready,tile_addr,trdy_internal,tvalid_internal,td_internal,tr,ta,tbrdy,tbvalid,tbdata,tc_fault);
 pocket_wordpair_cache sprite(clk_sys,txreset,sprite_req&&ext_run_ready,sprite_addr,srdy_internal,svalid_internal,sd_internal,sr,sa,sbrdy,sbvalid,sbdata,sc_fault);
 pocket_memory_transaction_sameclock tc(clk_sys,txreset,tr,ta,tbrdy,tbvalid,tbdata,tmreq,tma,tmready,tmvalid,tmdata,tbusy,tr_fault);
 pocket_memory_transaction_sameclock sc(clk_sys,txreset,sr,sa,sbrdy,sbvalid,sbdata,smreq,sma,smready,smvalid,smdata,sbusy,sr_fault);
 pocket_jt_sdram_adapter dram(.mem_clk(clk_sys),.reset(controller_local_reset),.load_en(load_en),
 .write_valid(write_valid),.write_word_addr(wr_addr),.write_data(wr_data),.write_be(wr_be),.write_ready(write_ready),.write_done(write_done),
 .sprite_valid(smreq),.sprite_word_addr({sma,1'b0}),.sprite_ready(smready),.sprite_rsp(smvalid),.sprite_data(smdata),
 .tile_valid(tmreq),.tile_word_addr({tma,1'b0}),.tile_ready(tmready),.tile_rsp(tmvalid),.tile_data(tmdata),
 .initializing(init),.fault(mem_fault),.dram_dq(dram_dq),.dram_a(dram_a),.dram_ba(dram_ba),.dram_dqm(dram_dqm),
 .dram_nras(dram_nras),.dram_ncas(dram_ncas),.dram_nwe(dram_nwe),.dram_ncs(dram_ncs),.dram_cke(dram_cke));
endmodule



