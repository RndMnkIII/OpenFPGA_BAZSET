// One-outstanding durable programming bridge for Sega Pocket P001.
// Shared asynchronous reset must abort/flush the physical backend too. LOAD
// mode may start only after earlier runtime reads are drained by the caller.
// Src mode is held across a pending write even if caller drops mode early
// (which is a sticky violation). No implicit phase change or early flush.
module pocket_sdram_write_cdc(
 input wire clk_sys,clk_mem,reset,load_mode,
 input wire ext_write,input wire [16:0] ext_word_addr,
 input wire [15:0] ext_data,input wire [1:0] ext_be,
 output wire ext_ready,
 input wire ext_flush,output wire ext_flush_ready,ext_done,ext_fault,
 output wire load_en_mem,write_valid,
 output wire [16:0] write_word_addr,
 output wire [15:0] write_data,
 output wire [1:0] write_be,
 input wire write_ready,write_done,mem_fault,
 output wire pending_sys
);
 wire sys_reset,mem_reset;
 pocket_reset_release rs(clk_sys,reset,sys_reset);
 pocket_reset_release rm(clk_mem,reset,mem_reset);
 wire busy,src_ready,src_done,dst_req;
 wire [34:0] dst_arg;
 wire unused;
 reg flush_seen,sys_fault,mem_protocol_fault,mem_pending;
 (* async_reg="true" *) reg [1:0] mode_sync,fault_sync;
 wire mode_hold=!sys_reset&&(load_mode||busy);
 wire fault_mem=mem_fault||mem_protocol_fault;
 wire live_sys=!sys_reset&&!ext_fault&&load_mode;
 assign ext_fault=sys_fault||fault_sync[1];
 assign ext_ready=live_sys&&!flush_seen&&!ext_flush&&src_ready;
 assign ext_flush_ready=live_sys&&!flush_seen&&!ext_write&&src_ready&&!busy;
 assign ext_done=ext_flush&&ext_flush_ready;
 assign pending_sys=busy;
 assign load_en_mem=!mem_reset&&(mode_sync[1]||mem_pending);
 assign write_valid=!mem_reset&&!fault_mem&&load_en_mem&&dst_req;
 assign {write_word_addr,write_data,write_be}=dst_arg;
 wire take_mem=write_valid&&write_ready;
 wire done_ok=write_done&&(mem_pending||take_mem);
 pocket_memory_transaction_cdc #(.REQ_W(35),.RSP_W(1)) xfer(
   .src_clk(clk_sys),.dst_clk(clk_mem),.reset(reset),
   .src_req(ext_write&&ext_ready),.src_arg({ext_word_addr,ext_data,ext_be}),
   .src_ready(src_ready),.src_valid(src_done),.src_data(unused),
   .dst_req(dst_req),.dst_arg(dst_arg),.dst_ready(take_mem),
   .dst_valid(done_ok),.dst_data(1'b0),.src_busy(busy)
 );
 always @(posedge clk_sys or posedge sys_reset)begin
   if(sys_reset)begin flush_seen<=0;sys_fault<=0;fault_sync<=0;end
   else begin
     fault_sync<={fault_sync[0],fault_mem};
     if(ext_done)flush_seen<=1;
     if((!load_mode&&(ext_write||ext_flush||busy))||
        (ext_write&&(flush_seen||ext_flush))||(ext_flush&&flush_seen))
       sys_fault<=1;
   end
 end
 always @(posedge clk_mem or posedge mem_reset)begin
   if(mem_reset)begin mode_sync<=0;mem_pending<=0;mem_protocol_fault<=0;end
   else begin
     mode_sync<={mode_sync[0],mode_hold};
     if(write_done&&!done_ok)mem_protocol_fault<=1;
     if(take_mem&&!done_ok)mem_pending<=1;
     else if(done_ok)mem_pending<=0;
   end
 end
endmodule
