// T588 Original 1989 TAD World Toki SDRAM physical PORT1 owner arbiter.
// One actual Sorgelig port1 request/ack toggle is shared between:
// (A) original World 15-ROM HPS loader T175, and
// (B) independently verified 185byte MAME high-score engine T581.
// ROM download owns the port when pending, and always wins ties.
// High-score read/write allowed only after original ROM ready,
// verified safe CPU bus suspension, no HPS ROM upload/download,
// regardless of cheat settings. No mutation to original CPU/Seibu
// work RAM until true game-stop/quiesce from the CPU is supplied.
// This module is a standalone RTL TEST; not connected to MiSTer top.
// Source license: copyright 2026 BAZSET.
// One req toggle per physical command; reply is accepted ONLY after
// physical ACK reaches the last submitted req toggle. The ROM
// loader sees its OWN ack parity, not another client's ACK.
module toki_world_port1_hiscore_arbiter_T588 (
 input wire clk_sys,reset,
 input wire rom_ready,original_cpu_bus_quiesced,
 input wire ioctl_download,cheat_active,
 // Original HPS T175 stream, toggle request/ack.
 input wire [24:1] loader_addr,
 input wire [15:0] loader_din,
 input wire loader_wrl,loader_wrh,
 input wire loader_req,
 output wire loader_ack,
 // T581 abstract high-score 185byte read/write bus.
 input wire highscore_req_valid,
 input wire highscore_req_write,
 input wire [19:0] highscore_req_word_addr,
 input wire [15:0] highscore_req_write_data,
 input wire [1:0] highscore_req_write_mask,
 output reg highscore_req_accept,
 output reg highscore_read_valid,
 output reg [15:0] highscore_read_data,
 output reg highscore_write_done,
 // Single authentic Sorgelig physical port1.
 output wire [24:1] phys_addr1,
 output wire [15:0] phys_din1,
 output wire phys_wrl1,phys_wrh1,
 output wire phys_req1,
 input wire phys_ack1,
 input wire [15:0] phys_dout1,
 output reg [31:0] rom_completed,
 output reg [31:0] highscore_completed,
 output reg [31:0] highscore_denied
);
 reg busy=0;
 reg owner_highscore=0;
 reg rom_owner_token=0;
 wire original_rom_pending=loader_req!=loader_ack;
 wire highscore_permitted=rom_ready &&
    original_cpu_bus_quiesced && !ioctl_download;
 wire original_physical_work_ram_region=
    highscore_req_word_addr>=20'h40000 &&
    highscore_req_word_addr<=20'h47fff;
 reg loader_ack_q;
 reg [24:1] phys_addr1_q;
 reg [15:0] phys_din1_q;
 reg phys_wrl1_q,phys_wrh1_q,phys_req1_q;
 // Fast ROM-only launch/retirement. The physical epoch bridge remains
 // authoritative and will retain any accepted command through reset.
 wire rom_launch=!reset&&!busy&&original_rom_pending;
 wire rom_retire=!reset&&busy&&!owner_highscore&&(phys_ack1==phys_req1_q);
 assign loader_ack=rom_retire?rom_owner_token:loader_ack_q;
 assign phys_addr1=rom_launch?loader_addr:phys_addr1_q;
 assign phys_din1=rom_launch?loader_din:phys_din1_q;
 assign phys_wrl1=rom_launch?loader_wrl:phys_wrl1_q;
 assign phys_wrh1=rom_launch?loader_wrh:phys_wrh1_q;
 assign phys_req1=rom_launch?~phys_req1_q:phys_req1_q;
 initial begin
  loader_ack_q=0;
  highscore_req_accept=0;highscore_read_valid=0;
  highscore_read_data=0;highscore_write_done=0;
  phys_addr1_q=0;phys_din1_q=0;phys_wrl1_q=0;phys_wrh1_q=0;phys_req1_q=0;
  rom_completed=0;highscore_completed=0;highscore_denied=0;
 end
 always @(posedge clk_sys)begin
  if(reset)begin
   busy<=0;owner_highscore<=0;rom_owner_token<=0;
   loader_ack_q<=0;highscore_req_accept<=0;highscore_read_valid<=0;
   highscore_read_data<=0;highscore_write_done<=0;
   phys_addr1_q<=0;phys_din1_q<=0;phys_wrl1_q<=0;phys_wrh1_q<=0;
   phys_req1_q<=0;rom_completed<=0;highscore_completed<=0;
   highscore_denied<=0;
  end else begin
   highscore_req_accept<=0;highscore_read_valid<=0;
   highscore_write_done<=0;
   if(busy)begin
    // The Sorgelig port1 donor ACK follows the current physical
    // request toggle once physical SDRAM command and data are complete.
    if(phys_ack1==phys_req1_q)begin
     busy<=0;
     if(owner_highscore)begin
      if(phys_wrl1_q || phys_wrh1_q)
        highscore_write_done<=1;
      else begin
        highscore_read_valid<=1;
        highscore_read_data<=phys_dout1;
      end
      highscore_completed<=highscore_completed+1'b1;
     end else begin
      loader_ack_q<=rom_owner_token;
      rom_completed<=rom_completed+1'b1;
     end
    end
   end else if(original_rom_pending)begin
    // Priority: never block/discard a currently active 15-chip
    // original World HPS ROM download when a score request arrives.
    phys_addr1_q<=loader_addr;
    phys_din1_q<=loader_din;
    phys_wrl1_q<=loader_wrl;
    phys_wrh1_q<=loader_wrh;
    phys_req1_q<=~phys_req1_q;
    rom_owner_token<=loader_req;
    owner_highscore<=0;busy<=1;
   end else if(highscore_req_valid)begin
    if(highscore_permitted && original_physical_work_ram_region)begin
     phys_addr1_q<={4'd0,highscore_req_word_addr};
     phys_din1_q<=highscore_req_write_data;
     phys_wrl1_q<=highscore_req_write && highscore_req_write_mask[0];
     phys_wrh1_q<=highscore_req_write && highscore_req_write_mask[1];
     phys_req1_q<=~phys_req1_q;
     owner_highscore<=1;busy<=1;
     highscore_req_accept<=1;
    end else begin
     // No silent CPU RAM writes when game runs.
     highscore_denied<=highscore_denied+1'b1;
    end
   end
  end
 end
endmodule
