// SPDX-License-Identifier: BSD-3-Clause
// Pocket ROM memory fabric. Load FIFO drains in the SDRAM clock domain,
// without board-domain round trips. Gameplay has a separate read CDC.
// Only one command lives in the physical controller at a time; the loader
// sees an acknowledgement after the write's physical completion.
module licensed_upl_pocket_memory_fabric #(
 parameter integer INIT_CYCLES=12000,REFRESH_CYCLES=700
)(
 input wire board_clk,load_clk,reset_n,
 input wire read_req,
 output wire read_ready,
 input wire [21:0] read_addr,
 output wire read_valid,
 output wire [31:0] read_data,
 input wire write_req,
 output wire write_ready,
 input wire [21:0] write_addr,
 input wire [31:0] write_data,
 output wire initialized,
 output wire [12:0] dram_a,
 output wire [1:0] dram_ba,
 inout wire [15:0] dram_dq,
 output wire [1:0] dram_dqm,
 output wire dram_cke,dram_ras_n,dram_cas_n,dram_we_n
);
 wire rcmd_valid,rcmd_write,rcmd_ready,rresp_valid;
 wire [21:0] rcmd_addr;
 wire [31:0] rcmd_data;
 wire backend_ready,backend_resp;
 wire [31:0] backend_data;
 reg busy,owner_write;
 wire select_write=write_req&&!busy;
 wire command_valid=!busy&&(write_req||rcmd_valid);
 assign rcmd_ready=!busy&&!write_req&&backend_ready;
 assign rresp_valid=busy&&!owner_write&&backend_resp;
 assign write_ready=busy&&owner_write&&backend_resp;
 licensed_upl_pocket_mem_cdc cdc(.board_clk(board_clk),.mem_clk(load_clk),.reset_n(reset_n),.read_req(read_req),
 .read_ready(read_ready),.read_addr(read_addr),.read_valid(read_valid),.read_data(read_data),
 .write_req(1'b0),.write_ready(),.write_addr(22'b0),.write_data(32'b0),
 .cmd_valid(rcmd_valid),.cmd_write(rcmd_write),.cmd_addr(rcmd_addr),.cmd_data(rcmd_data),
 .cmd_ready(rcmd_ready),.resp_valid(rresp_valid),.resp_data(backend_data));
 licensed_upl_pocket_sdram #(.INIT_CYCLES(INIT_CYCLES),.REFRESH_CYCLES(REFRESH_CYCLES)) backend(
 .clk(load_clk),.reset_n(reset_n),.cmd_valid(command_valid),.cmd_write(select_write),
 .cmd_addr(select_write?write_addr:rcmd_addr),.cmd_data(select_write?write_data:rcmd_data),.cmd_ready(backend_ready),
 .resp_valid(backend_resp),.resp_data(backend_data),.initialized(initialized),
 .dram_a(dram_a),.dram_ba(dram_ba),.dram_dq(dram_dq),.dram_dqm(dram_dqm),.dram_cke(dram_cke),
 .dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n));
 always @(posedge load_clk or negedge reset_n)
  if(!reset_n)begin busy<=0;owner_write<=0;end
  else if(!busy&&command_valid&&backend_ready)begin busy<=1;owner_write<=select_write;end
  else if(busy&&backend_resp)busy<=0;
endmodule
