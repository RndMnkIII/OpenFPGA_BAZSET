// SPDX-License-Identifier: GPL-3.0-or-later
// Selected P001 B.Rap Boys World DIP bridge; hardware acceptance pending.
// Host and system reset must assert from a common epoch and release locally.
module brap_pocket_dip_candidate(
 input wire host_clk,sys_clk,host_reset,sys_reset,host_running,
 input wire bridge_wr,
 input wire [31:0] bridge_addr,bridge_data,
 output reg read_hit,
 output reg [31:0] read_data,
 output wire settings_ready,
 output wire [63:0] status
);
 localparam [31:0] DIFFICULTY=32'h10000100, PLAYERS=32'h10000104,
                  COINS=32'h10000108, SERVICE=32'h1000010c, SWITCHTEST=32'h10000110;
 // [5:4] difficulty, [3] players, [2] coin slots, [1] service, [0] switch test.
 reg [5:0] host_bits=0;
 always @* begin
  read_hit=1; read_data=0;
  case(bridge_addr)
   DIFFICULTY:read_data={30'd0,host_bits[5:4]};
   PLAYERS:read_data={31'd0,host_bits[3]};
   COINS:read_data={31'd0,host_bits[2]};
   SERVICE:read_data={31'd0,host_bits[1]};
   SWITCHTEST:read_data={31'd0,host_bits[0]};
   default:read_hit=0;
  endcase
 end
 // Reject invalid values rather than silently truncating them.
 always @(posedge host_clk or posedge host_reset) begin
  if(host_reset) host_bits<=0;
  else if(bridge_wr) case(bridge_addr)
   DIFFICULTY:if(bridge_data<=3)host_bits[5:4]<=bridge_data[1:0];
   PLAYERS:if(bridge_data<=1)host_bits[3]<=bridge_data[0];
   COINS:if(bridge_data<=1)host_bits[2]<=bridge_data[0];
   SERVICE:if(bridge_data<=1)host_bits[1]<=bridge_data[0];
   SWITCHTEST:if(bridge_data<=1)host_bits[0]<=bridge_data[0];
  endcase
 end
 // Held bundled data; req/ack ensure safe transfer despite arbitrary phase.
 (* preserve *) reg [5:0] held=0,stage=0;
 reg [5:0] sys_bits=0;
 reg req=0,ack=0,stage_pending=0,ready_h=0;
 (* ASYNC_REG="TRUE" *) reg ack_meta=0,ack_sync=0,req_meta=0,req_sync=0;
 (* ASYNC_REG="TRUE" *) reg ready_meta=0,ready_sync=0;
 always @(posedge host_clk or posedge host_reset) begin
  if(host_reset) begin held<=0;req<=0;ack_meta<=0;ack_sync<=0;ready_h<=0;end
  else begin
   ack_meta<=ack;ack_sync<=ack_meta;
   if(req==ack_sync && held!=host_bits)begin held<=host_bits;req<=~req;end
   // APF persistent values arrive before Reset Exit. Delay game enable until
   // the exact current snapshot has been received and acknowledged. Once
   // running, live DIP changes do not reset gameplay.
   if(!host_running)ready_h<=0;
   else if(!ready_h && req==ack_sync && held==host_bits && !(bridge_wr&&read_hit))ready_h<=1;
  end
 end
 always @(posedge sys_clk or posedge sys_reset) begin
  if(sys_reset)begin req_meta<=0;req_sync<=0;ack<=0;stage<=0;stage_pending<=0;
                   sys_bits<=0;ready_meta<=0;ready_sync<=0;end
  else begin
   req_meta<=req;req_sync<=req_meta;
   ready_meta<=ready_h;ready_sync<=ready_meta;
   if(stage_pending)begin sys_bits<=stage;ack<=req_sync;stage_pending<=0;end
   else if(req_sync!=ack)begin stage<=held;stage_pending<=1;end
  end
 end
 assign settings_ready=ready_sync;
 // Only original World CALC3 DIP fields exposed. No diagnostics, capture
 // selection, CRT transforms, flip screen or unused SW1 switch.
 assign status={34'd0,sys_bits[5:2],11'd0,sys_bits[1:0],13'd0};
endmodule
