// P001 integration: readiness is withheld until final accepted write drains.
// Does not admit APF commands or drive the game reset; wrapper must use ready.
module f2_load_path(
 input wire clk,reset,load_begin,load_end,byte_valid,
 input wire [7:0] byte_data,
 output wire byte_ready,
 output wire [7:0] game_mode,
 output wire load_ready,load_error,
 output wire bram_wr,
 output wire [24:0] bram_addr,
 output wire [7:0] bram_data,
 input wire bram_ready,
 output wire mem_valid,
 output wire [24:0] mem_addr,
 output wire [15:0] mem_data,
 input wire mem_ack
);
 wire valid,ready,ram,active,complete,router_error,sink_fault,drained;
 wire [24:0] addr;
 wire [7:0] data;
 f2_stream_router router(clk,reset,load_begin,load_end,byte_valid,byte_data,
 byte_ready,valid,ready,addr,data,ram,game_mode,active,complete,router_error);
 pocket_rom_sink sink(clk,reset||load_begin,valid,ram,addr,data,ready,
 bram_wr,bram_addr,bram_data,bram_ready,mem_valid,mem_addr,mem_data,mem_ack,
 drained,sink_fault);
 assign load_error=router_error||sink_fault;
 assign load_ready=complete&&drained&&!load_error;
endmodule
