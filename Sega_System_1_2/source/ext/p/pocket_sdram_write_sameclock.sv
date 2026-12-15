// Isolated 40MHz common-clock programming handshake.
// Only legal when controller and sys are driven by the identical PLL net.
module pocket_sdram_write_sameclock(
 input wire clk,reset,load_mode,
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
 wire local_reset; pocket_reset_release reset_release(clk,reset,local_reset);
 reg pending,flush_seen,protocol_fault;
 wire live=!local_reset&&!ext_fault&&load_mode;
 assign ext_fault=protocol_fault||mem_fault;
 assign load_en_mem=!local_reset&&(load_mode||pending);
 wire eligible=live&&!flush_seen&&!ext_flush&&!pending;
 assign ext_ready=eligible&&write_ready;
 assign write_valid=eligible&&ext_write;
 assign {write_word_addr,write_data,write_be}={ext_word_addr,ext_data,ext_be};
 wire take=write_valid&&write_ready;
 assign ext_flush_ready=live&&!flush_seen&&!ext_write&&!pending;
 assign ext_done=ext_flush&&ext_flush_ready;
 assign pending_sys=pending;
 always @(posedge clk or posedge local_reset) begin
  if(local_reset) begin pending<=0;flush_seen<=0;protocol_fault<=0;end
  else begin
   if(take&&!write_done) pending<=1;
   else if(write_done) pending<=0;
   if(ext_done)flush_seen<=1;
   if((write_done&&!pending&&!take)||(!load_mode&&(ext_write||ext_flush||pending))||
      (ext_write&&(flush_seen||ext_flush))||(ext_flush&&flush_seen)) protocol_fault<=1;
  end
 end
endmodule
