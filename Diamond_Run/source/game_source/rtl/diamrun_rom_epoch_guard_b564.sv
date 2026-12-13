// B564 candidate. Common MiSTer ROM0 download epoch: reject stale per-region
// valid flags left behind by an interrupted second game download.
// Source clock equals selected 48 MHz game clock. Physical HPS CDC open.
module diamrun_rom_epoch_guard_b564(
 input wire clk, ioctl_rom, ioctl_wr,
 input wire [25:0] ioctl_addr,
 output wire epoch_valid
);
 localparam [25:0] LAST = 26'h063fff;
 reg [25:0] next_addr = 26'd0;
 reg active = 1'b0, finished = 1'b0, failed = 1'b0;
 reg prior_rom=1'b0;
 always @(posedge clk) begin
   prior_rom<=ioctl_rom;
   if(!ioctl_rom && active) begin
     // An unfinished transfer cannot be stitched to a later HPS download.
     active<=1'b0; finished<=1'b0; failed<=1'b1;
   end else if(ioctl_rom && ioctl_wr) begin
   if(ioctl_addr == 26'd0) begin
     active <= 1'b1; finished <= 1'b0; failed <= 1'b0;
     next_addr <= 26'd1;
   end else if(!active || failed || ioctl_addr != next_addr) begin
     active <= 1'b0; finished <= 1'b0; failed <= 1'b1;
   end else if(ioctl_addr == LAST) begin
     active <= 1'b0; finished <= 1'b1;
   end else next_addr <= next_addr + 26'd1;
   end else if(ioctl_rom && !prior_rom) begin
     // Abort-before-first-byte also invalidates an earlier complete epoch.
     active<=1'b0; finished<=1'b0; failed<=1'b1;
   end
 end
 assign epoch_valid = finished && !failed && !ioctl_rom;
endmodule
