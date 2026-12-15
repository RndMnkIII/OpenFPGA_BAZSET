// Original generic coherent control snapshot transport, not a physical PAD receiver.
// Source must retain valid/data while ready is low. Both pads and configuration
// commit together in the system clock domain; no per-bit synchronizers.
module bazset_panel_snapshot(
 input wire pad_clk,sys_clk,async_reset,update_valid,
 input wire [71:0] update_data,output wire update_ready,
 output reg [71:0] snapshot,output reg snapshot_valid
);
 wire valid,reset;
 wire [71:0] data;
 bazset_reset_release sr(sys_clk,async_reset,reset);
 bazset_pcm_mailbox #(.WIDTH(72)) transfer(pad_clk,sys_clk,async_reset,
   update_valid,update_data,update_ready,valid,data,1'b1);
 always @(posedge sys_clk or posedge reset)begin
   if(reset)begin snapshot<=0;snapshot_valid<=0;end
   else begin
     snapshot_valid<=valid;
     if(valid)snapshot<=data;
   end
 end
endmodule
