// B20 source-only: synchronous SDRAM reset epoch proven by fast-clock edges.
// The controller uses synchronous reset and is not guaranteed to clock while
// the PLL is unlocked, so resetting solely from raw pll_locked is inadequate.
// Keep the controller and x2 adapter reset for 16 ACTUAL post-lock fast edges.
// "owner_epoch_invalidated" becomes true only after at least two physical
// controller reset edges. There is no timeout, synthetic SDRAM ACK or MCU ACK.
module gp2_sdram_reset_epoch_b20(
 input wire clk_sdram, input wire pll_locked,
 output wire controller_rst_n,
 output wire owner_epoch_invalidated
);
reg [15:0] post_lock_edges=16'b0;
reg [1:0] controller_reset_edges=2'b0;
always @(posedge clk_sdram or negedge pll_locked)begin
 if(!pll_locked)begin
  post_lock_edges<=16'b0;
  controller_reset_edges<=2'b0;
 end else begin
  if(!post_lock_edges[15])begin
   post_lock_edges<={post_lock_edges[14:0],1'b1};
   controller_reset_edges<={controller_reset_edges[0],1'b1};
  end
 end
end
assign controller_rst_n=pll_locked&&post_lock_edges[15];
assign owner_epoch_invalidated=pll_locked&&
                              controller_reset_edges[1]&&
                              !post_lock_edges[15];
endmodule
