// Candidate only: not part of LNL002 synthesis.
// Shared beam latch and IRQ acknowledgement modeled from MAME deco_irq.cpp.
// REPEAT_LATCH=1 matches MAME repeating latch; 0 tests one-shot hardware hypothesis.
module lnl_gun_irq_candidate #(parameter REPEAT_LATCH=0)(
 input wire clk,reset,enable,block_events,line_start,
 input wire [8:0] v,
 input wire [15:0] port_a,
 input wire [7:0] y1,y2,
 input wire accepted_ack,
 output reg pending,
 output reg armed,
 output reg [7:0] latched_y
);
 reg [1:0] fire_q;
 wire [1:0] fire_now={~port_a[12],~port_a[4]};
 wire [1:0] rise=fire_now & ~fire_q;
 wire match_line=line_start && v>=9'd8 && v<9'd248 && v=={1'b0,latched_y};
 always @(posedge clk) begin
  if(reset || !enable) begin
   fire_q<=0; pending<=0; armed<=0; latched_y<=0;
  end else if(!block_events) begin
   fire_q<=fire_now;
   if(accepted_ack) pending<=0;
   if(armed && match_line) begin
    pending<=1; if(!REPEAT_LATCH) armed<=0;
   end
   if(|rise) begin
    latched_y<=rise[1]?y2:y1;
    armed<=1;
   end
  end
 end
endmodule

// Native per-player detector: trigger arms one hit, beam line latches
// it until that player's ACK. Keep the other player's hit intact.
module lnl_native_gun_irq(
 input wire clk,reset,enable,block_events,line_start,
 input wire [8:0] v,input wire [15:0] port_a,
 input wire [8:0] x1,x2,input wire [7:0] y1,y2,
 input wire accepted_ack,ack_player,
 output wire pending,armed,output reg [1:0] valid,
 output reg [8:0] shot_x1,shot_x2,output reg [7:0] latched_y
);
 reg [1:0] fire_q,arm;
 reg [7:0] y_latch[0:1];
 wire [1:0] fire_now={~port_a[12],~port_a[4]};
 wire [1:0] rise=fire_now&~fire_q;
 wire active_line=line_start&&v>=9'd8&&v<9'd248;
 assign pending=|valid;assign armed=|arm;
 always @(posedge clk)begin
  if(reset||!enable)begin
   arm<=0;valid<=0;fire_q<=0;shot_x1<=0;shot_x2<=0;
   y_latch[0]<=0;y_latch[1]<=0;latched_y<=0;
  end else if(!block_events)begin
   fire_q<=fire_now;
   if(accepted_ack)valid[ack_player]<=0;
   if(active_line&&arm[0]&&v=={1'b0,y_latch[0]})begin valid[0]<=1;arm[0]<=0;latched_y<=y_latch[0];end
   if(active_line&&arm[1]&&v=={1'b0,y_latch[1]})begin valid[1]<=1;arm[1]<=0;latched_y<=y_latch[1];end
   if(rise[0]&&!arm[0]&&!valid[0])begin y_latch[0]<=y1;shot_x1<=x1;arm[0]<=1;end
   if(rise[1]&&!arm[1]&&!valid[1])begin y_latch[1]<=y2;shot_x2<=x2;arm[1]<=1;end
  end
 end
endmodule

// US original ROM optical protocol, not raw button IRQ:
// trigger snapshot -> flash preparation -> 0x100300/400 active flags ->
// IRQ control 0x128000 (bit1=0,target=0) -> both latch clears -> visible beam.
// The ROM discards samples outside the active window. Do not publish early.
module lnl_flash_gun_irq(
 input wire [1:0] optical_mode,optical_sample,optical_valid,optical_present,
 input wire clk,reset,enable,block_events,line_start,
 input wire [8:0] v,input wire [15:0] port_a,
 input wire [8:0] x1,x2,input wire [7:0] y1,y2,
 input wire accepted_ack,ack_player,irq_setup,
 input wire ram_commit,input wire [31:0] ram_addr,ram_data,input wire [3:0] ram_sel,
 output wire pending,armed,capture_active,output reg [1:0] valid,
 output reg [8:0] shot_x1,shot_x2,output reg [7:0] latched_y
);
 reg [1:0] fire_q,requested,capture_mask,served,waiting;
 reg [1:0] optical_pending,optical_ready;
 reg [8:0] snap_x[0:1];
 reg [7:0] snap_y[0:1];
 reg [3:0] age[0:1];
 reg setup,clear_p1,ready,busy;
 wire [1:0] fire_now={~port_a[12],~port_a[4]};
 wire [1:0] rise=fire_now&~fire_q;
 // The ROM's accepted close write wins over a same-cycle beam hit.
 wire [1:0] closing={ram_commit&&ram_sel[0]&&ram_addr[31:2]==30'h40100&&!ram_data[0]&&capture_mask[1],
                      ram_commit&&ram_sel[0]&&ram_addr[31:2]==30'h400c0&&!ram_data[0]&&capture_mask[0]};
 wire [1:0] publish_waiting=waiting&capture_mask&~closing;
 wire [1:0] available=capture_mask&requested&~served&~closing&(~optical_pending|(optical_ready&optical_present&optical_mode&optical_valid));
 wire [1:0] due={available[1]&&(v=={1'b0,snap_y[1]}),available[0]&&(v=={1'b0,snap_y[0]})};
 wire active_line=line_start&&v>=9'd8&&v<9'd248;
 assign pending=|valid;assign capture_active=|capture_mask;
 assign armed=|requested;
 integer i;
 always @(posedge clk) begin
  if(reset||!enable)begin
   fire_q<=0;requested<=0;capture_mask<=0;served<=0;waiting<=0;optical_pending<=0;optical_ready<=0;
   valid<=0;shot_x1<=0;shot_x2<=0;latched_y<=0;
   setup<=0;clear_p1<=0;ready<=0;busy<=0;
   for(i=0;i<2;i=i+1)begin snap_x[i]<=0;snap_y[i]<=0;age[i]<=0;end
  end else if(!block_events)begin
   fire_q<=fire_now;
   for(i=0;i<2;i=i+1)begin
    // Keep a short press through the optical delay, without stale shots
    // carrying across a game state that never accepted the trigger.
    if(line_start&&v==248&&requested[i]&&!capture_mask[i])begin
     if(age[i]==7)requested[i]<=0;else age[i]<=age[i]+1'b1;
    end
    // Native optical hardware may see no light at trigger time.
    // Accept only a subsequent fresh sample, not stale pre-shot data.
    if(requested[i]&&optical_pending[i]&&optical_sample[i]&&!served[i])begin
     optical_ready[i]<=optical_valid[i];
     if(optical_valid[i])begin snap_x[i]<=i==0?x1:x2;snap_y[i]<=i==0?y1:y2;end
    end
    if(rise[i]&&!capture_mask[i]&&(!optical_mode[i]||optical_present[i]))begin
     requested[i]<=1;age[i]<=0;optical_pending[i]<=optical_mode[i];optical_ready[i]<=0;
     snap_x[i]<=i==0?x1:x2;snap_y[i]<=i==0?y1:y2;
    end
    if(optical_pending[i]&&(!optical_mode[i]||!optical_present[i])&&!served[i]&&!rise[i])begin
     requested[i]<=0;optical_pending[i]<=0;optical_ready[i]<=0;
    end
   end
   if(capture_mask==0)begin setup<=0;clear_p1<=0;ready<=0;busy<=0;end
   if(irq_setup&&|capture_mask)begin setup<=1;clear_p1<=0;ready<=0;end
   if(accepted_ack)begin
    valid[ack_player]<=0;
    if(setup&&!ready)begin
     if(!ack_player)clear_p1<=1;
     else if(clear_p1)begin ready<=1;setup<=0;end
    end
    // Both reads and ACKs happen in one ROM interrupt. Never expose a
    // different Y to P2 part-way through a P1 interrupt.
    if(ack_player&&busy)busy<=0;
   end
   if(ready&&active_line)begin
    waiting<=waiting|due;served<=served|due;
   end
   if(ready&&!busy&&|publish_waiting)begin
    busy<=1;
    if(publish_waiting[0])begin
     latched_y<=snap_y[0];shot_x1<=snap_x[0];valid[0]<=1;waiting[0]<=0;
     if(publish_waiting[1]&&snap_y[1]==snap_y[0])begin shot_x2<=snap_x[1];valid[1]<=1;waiting[1]<=0;end
    end else begin
     latched_y<=snap_y[1];shot_x2<=snap_x[1];valid[1]<=1;waiting[1]<=0;
    end
   end
   // The actual ROM sets these byte flags before programming the scan.
   // When the capture closes, retire the original trigger snapshot.
   if(ram_commit&&ram_sel[0])begin
    if(ram_addr[31:2]==30'h400c0)begin
     capture_mask[0]<=ram_data[0];
     if(!ram_data[0]&&capture_mask[0])begin requested[0]<=0;served[0]<=0;waiting[0]<=0;valid[0]<=0;optical_pending[0]<=0;optical_ready[0]<=0;end
    end
    if(ram_addr[31:2]==30'h40100)begin
     capture_mask[1]<=ram_data[0];
     if(!ram_data[0]&&capture_mask[1])begin requested[1]<=0;served[1]<=0;waiting[1]<=0;valid[1]<=0;optical_pending[1]<=0;optical_ready[1]<=0;end
    end
   end
   // If the last published valid shot was retired before a handler ACK,
   // its IRQ no longer exists. Leave other player's valid hit intact.
   if(busy&&|(valid&closing)&&!(|(valid&~closing)))busy<=0;

  end
 end
endmodule
