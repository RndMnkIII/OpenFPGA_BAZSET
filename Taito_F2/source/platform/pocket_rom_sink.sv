// Pair sequential payload bytes into one memory write, with independent
// BRAM byte path. Same clock; CDC and APF transfer completion are external.
module pocket_rom_sink(
 input wire clk,reset,
 input wire in_valid,in_bram,
 input wire [24:0] in_addr,
 input wire [7:0] in_data,
 output wire in_ready,
 output wire bram_valid,
 output wire [24:0] bram_addr,
 output wire [7:0] bram_data,
 input wire bram_ready,
 output reg mem_valid,
 output reg [24:0] mem_addr,
 output reg [15:0] mem_data,
 input wire mem_ack,
 output wire drained,
 output reg fault
);
 reg low_pending;
 reg [24:0] lo_addr;
 reg [7:0] lo_data;
 assign drained=!mem_valid&&!low_pending;
 assign bram_valid=in_valid&&in_bram&&!fault&&!mem_valid&&!low_pending;
 assign bram_addr=in_addr;
 assign bram_data=in_data;
 assign in_ready=!fault&&!mem_valid&&(in_bram?(!low_pending&&bram_ready):1'b1);
 always @(posedge clk) begin
  if(reset) begin
   mem_valid<=0;mem_addr<=0;mem_data<=0;
   low_pending<=0;lo_addr<=0;lo_data<=0;fault<=0;
  end else begin
   if(mem_valid&&mem_ack) mem_valid<=0;
   if(in_valid&&in_bram&&low_pending&&!mem_valid) fault<=1;
   if(in_valid&&in_ready&&!in_bram) begin
    if(!low_pending) begin
     if(in_addr[0]) fault<=1;
     else begin low_pending<=1;lo_addr<=in_addr;lo_data<=in_data;end
    end else begin
     if(in_addr!=lo_addr+1) fault<=1;
     else begin
      mem_addr<=lo_addr;mem_data<={in_data,lo_data};mem_valid<=1;low_pending<=0;
     end
    end
   end
  end
 end
endmodule
