// Accepted host ROM words are mirrored into a dedicated synchronous HUC program RAM.
// 64KiB local storage avoids stretching HUC fetch timing on shared SDRAM.
// Byte lane order matches MRA little-endian words; no initialized production ROM.
module dg_pocket_sound_workram_only(
 input wire host_clk,host_write,input wire [14:0] host_addr,input wire [15:0] host_word,
 input wire cpu_clk,cold_reset,game_reset,input wire [15:0] cpu_rom_addr,
 input wire [12:0] cpu_ram_addr,input wire cpu_ram_write,input wire [7:0] cpu_wdata,
 output wire [7:0] rom_data,output wire [7:0] ram_data,output wire local_reset
);
 // Preserve all 64 KiB with widths that map to native M10K geometries.
 
 
 
 
 reg game_reset_q,ram_ready;
 reg [12:0] clear_addr;
 
 // The work RAM has one writer and a continuously clocked read port.
 // Keep the exact old-data read/write behavior; no added read cycle.
 wire work_we=!cold_reset&&!(game_reset&&!game_reset_q)&&
              (!ram_ready||(cpu_ram_write&&!game_reset));
 wire [12:0] work_wa=ram_ready?cpu_ram_addr:clear_addr;
 wire [7:0] work_wd=ram_ready?cpu_wdata:8'b0;
 dg541_work_bank #(.DW(5),.BA(11)) work5(.clk(cpu_clk),.we(work_we),.wa(work_wa),.wd(work_wd[4:0]),.ra(cpu_ram_addr),.q(ram_data[4:0]));
 dg541_work_bank #(.DW(2),.BA(12)) work2(.clk(cpu_clk),.we(work_we),.wa(work_wa),.wd(work_wd[6:5]),.ra(cpu_ram_addr),.q(ram_data[6:5]));
 dg541_work_bank #(.DW(1),.BA(13)) work1(.clk(cpu_clk),.we(work_we),.wa(work_wa),.wd(work_wd[7]),.ra(cpu_ram_addr),.q(ram_data[7]));

 
 always @(posedge cpu_clk)begin
 
 if(cold_reset)begin clear_addr<=0;ram_ready<=0;game_reset_q<=0;end
 else begin
 game_reset_q<=game_reset;
 if(game_reset&&!game_reset_q)begin clear_addr<=0;ram_ready<=0;end
 else if(!ram_ready)begin
 
 if(&clear_addr)ram_ready<=1;else clear_addr<=clear_addr+1'b1;
 end
 end end
 assign rom_data=8'd0; // No immutable program mirror in this candidate.
 assign local_reset=cold_reset||game_reset||!ram_ready;
endmodule
