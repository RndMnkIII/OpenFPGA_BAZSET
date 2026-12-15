`timescale 1ns/1ps
`default_nettype none
// GP2 48MHz CPU request/64-bit response -> 96MHz MiSTer SDRAM request.
// A full request/response transaction is one toggle in each direction.
// Multi-bit control/address and burst data remain STABLE across their
// respective two-flop toggle synchronizer settle windows.
// One outstanding, no combinational domain crossings or fake CE clocks.
// Aborted CPU requests are drained, never returned to a new transaction.
// Both domains MUST receive common async-assert kill on ROM unload/game
// transition. Reset deassertion synchronization by caller is still required.
module kaneko_gp2_sdram_cdc_bridge(
 input wire clk_cpu,input wire clk_sdram,
 input wire reset,input wire gp2_active,input wire rom_loaded,
 input wire cpu_req,input wire [26:0] cpu_aligned_addr,
 output wire cpu_ack,output wire [63:0] cpu_data,
 output wire cpu_busy,
 output wire sdram_req,output wire [26:0] sdram_addr,
 input wire sdram_ack,input wire [63:0] sdram_data
);
 wire kill=reset||!gp2_active||!rom_loaded;
 reg cpu_req_toggle=0,mem_done_toggle=0;
 reg [26:0] command_addr_hold=0;
 reg [63:0] response_data_hold=0;
 // Source-only timing experiment, not selected by any live core.
 // The 96 and 48MHz PLL outputs are RELATED, still fully timed.
 // Clocking a 64-bit staging register on the opposite SDRAM edge shifts
 // the physical data launch away from the coincident 48MHz receiver edge.
 // The completion-toggle handshake remains two synchronizer stages.
 reg [63:0] response_data_halfcycle=0;
 (* async_reg="true", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
 reg c_done_sync1=0,c_done_sync2=0;
 (* async_reg="true", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
 reg m_req_sync1=0,m_req_sync2=0;
 reg cpu_pending=0,answer_valid=0,abandoned=0;
 reg [63:0] cpu_saved_data=0;
 reg seen_done_toggle=0;
 assign cpu_ack=answer_valid && cpu_req && !kill;
 assign cpu_data=cpu_ack ? cpu_saved_data : 64'd0;
 assign cpu_busy=cpu_pending || answer_valid;
 always @(posedge clk_cpu or posedge kill)begin
  if(kill)begin
   cpu_req_toggle<=0;command_addr_hold<=0;
   c_done_sync1<=0;c_done_sync2<=0;
   cpu_pending<=0;answer_valid<=0;abandoned<=0;
   seen_done_toggle<=0;cpu_saved_data<=0;
  end else begin
   c_done_sync1<=mem_done_toggle;
   c_done_sync2<=c_done_sync1;
   if(answer_valid)begin
    if(!cpu_req)answer_valid<=0;
   end else if(cpu_pending)begin
    if(!cpu_req)abandoned<=1;
    if(c_done_sync2!=seen_done_toggle)begin
     seen_done_toggle<=c_done_sync2;
     cpu_pending<=0;
     if(!abandoned && cpu_req)begin
      cpu_saved_data<=response_data_halfcycle;
      answer_valid<=1;
     end
     abandoned<=0;
    end
   end else if(cpu_req)begin
    // Arbiter already aligns the request to an 8-byte SDRAM beat.
    command_addr_hold<={cpu_aligned_addr[26:3],3'b000};
    cpu_req_toggle<=~cpu_req_toggle;
    cpu_pending<=1;
    abandoned<=0;
   end
  end
 end
 reg mem_pending=0,mem_ack_armed=0;
 reg [26:0] mem_addr_hold=0;
 reg seen_req_toggle=0;
 assign sdram_req=mem_pending && !kill;
 assign sdram_addr=mem_addr_hold;
 // A full 96MHz half-cycle after a real SDRAM ACK, hold the 64-bit data
 // for the 48MHz CPU-side completion handshake.
 // No async reset on the *staging* register: the 64-bit data bus is only
 // sampled by CPU after a new synchronized done toggle. Other memory/control
 // registers still reset on kill, so stale stages cannot generate an ACK.
 // This removes 64 negedge-clock async recovery arcs at game transitions.
 always @(negedge clk_sdram) begin
  response_data_halfcycle<=response_data_hold;
 end
 always @(posedge clk_sdram or posedge kill)begin
  if(kill)begin
   m_req_sync1<=0;m_req_sync2<=0;
   seen_req_toggle<=0;mem_pending<=0;mem_ack_armed<=0;
   mem_addr_hold<=0;mem_done_toggle<=0;response_data_hold<=0;
  end else begin
   m_req_sync1<=cpu_req_toggle;
   m_req_sync2<=m_req_sync1;
   if(mem_pending)begin
    if(!sdram_ack)mem_ack_armed<=1;
    if(sdram_ack&&mem_ack_armed)begin
     response_data_hold<=sdram_data;
     mem_pending<=0;
     mem_ack_armed<=0;
     mem_done_toggle<=~mem_done_toggle;
    end
   end else if(m_req_sync2!=seen_req_toggle)begin
    seen_req_toggle<=m_req_sync2;
    mem_addr_hold<=command_addr_hold;
    mem_pending<=1;
    mem_ack_armed<=!sdram_ack;
   end
  end
 end
endmodule
`default_nettype wire
