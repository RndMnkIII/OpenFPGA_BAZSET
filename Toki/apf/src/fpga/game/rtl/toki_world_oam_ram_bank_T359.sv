// Copyright 2026 BAZSET. Native 1989 TAD World sprite OAM BRAM.
// T359 true dedicated dual-port 1024x16 SDRAM-snapshot frame bank.
// Explicit pattern from Intel Quartus compatible 1R/1W synchronous
// dualport RAM: registered read data, no memory reset or read mux.
// Original MAME 0x06D800 sprite OAM is still written by native
// T303 physical SDRAM readback. No ROM data in synthesized source.
module toki_world_oam_ram_bank_T359 (
 input wire clk_sys,
 input wire write_enable,
 input wire [9:0] write_index,
 input wire [15:0] write_data,
 input wire [9:0] read_index,
 output reg [15:0] read_data
);
 (* ramstyle = "M10K", no_rw_check *) reg [15:0] ram [0:1023];
 always @(posedge clk_sys)begin
   if(write_enable)ram[write_index]<=write_data;
   read_data<=ram[read_index];
 end
endmodule
