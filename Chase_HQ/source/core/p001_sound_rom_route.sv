// Optional P001 immutable ROM download + runtime seam. Board reset is separate
// from game reset; game remains reset while the flat image is downloading.
module p001_sound_rom_route #(
 parameter [16:0] BASE_WORD=17'd0
)(
 input wire clk,board_rst_n,game_reset,runtime_enable,
 input wire rom_dl,ioctl_wr,
 input wire [24:0] ioctl_addr,
 input wire [7:0] ioctl_dout,
 input wire sdram_busy,
 output wire load_wait,load_busy,raw_busy,image_complete,fault,
 input wire cpu_ce,z80_req,input wire [17:0] rom_addr,
 output wire [7:0] rom_data,
 output wire [16:0] sram_a,input wire [15:0] sram_dq_in,
 output wire [15:0] sram_dq_out,
 output wire sram_dq_oe,sram_oe_n,sram_we_n,sram_lb_n,sram_ub_n
);
 wire sound_addr=ioctl_addr>=25'h0A0000&&ioctl_addr<25'h0B0000;
 wire [15:0] byte_addr=16'(ioctl_addr-25'h0A0000);
 reg session_d,pending,loader_fault,session_has_write;
 reg [16:0] committed;
 wire ready,done,physical_busy,deadline_miss,handoff_fault,rom_ready;
 wire ordered=!committed[16]&&(byte_addr==committed[15:0]);
 wire strobe=rom_dl&&ioctl_wr&&sound_addr;
 // Keep wait asserted through the completion sampling edge, not merely until
 // the pin engine goes idle. This covers P002's combinational ioctl_wr gate.
 assign load_wait=pending||physical_busy||fault||(sound_addr&&!ready);
 assign fault=loader_fault||deadline_miss||handoff_fault;
 // committed never exceeds 65536 (accept requires ordered), so bit 16 is
 // the exact terminal test. Registered to cut the load-status cone.
 reg image_complete_q;
 always @(posedge clk or negedge board_rst_n)
  if(!board_rst_n)image_complete_q<=0;
  else image_complete_q<=committed[16]&&!pending&&!fault&&!(rom_dl&&!session_d);
 assign image_complete=image_complete_q&&!fault;
 wire rom_run=runtime_enable&&!game_reset&&!rom_dl&&image_complete;
 assign raw_busy=pending||physical_busy;
 assign load_busy=!rom_run&&raw_busy;
 wire accept=strobe&&session_d&&!load_wait&&!sdram_busy&&ordered;
 always @(posedge clk or negedge board_rst_n) begin
  if(!board_rst_n) begin
   session_d<=0;pending<=0;committed<=0;session_has_write<=0;loader_fault<=0;
  end else begin
   session_d<=rom_dl;
   if(rom_dl&&ioctl_wr)session_has_write<=1;
   if(rom_dl&&!session_d) begin
    // Valid session begins before any sound byte (flat image starts at 0).
    if(pending)loader_fault<=1;
    pending<=0;committed<=0;session_has_write<=ioctl_wr;
    if(strobe)loader_fault<=1;
   end else if(strobe)begin
    if(!accept)loader_fault<=1;
    else pending<=1;
   end
   if(done)begin
    if(!pending)loader_fault<=1;
    else begin pending<=0;committed<=committed+1'b1;end
   end
   // Completion persists after P002 releases ioctl_download. Any early
   // release is a fail-closed error requiring board reset and a full reload.
   if(session_d&&!rom_dl&&(pending||(session_has_write&&!committed[16])))loader_fault<=1;
  end
 end
 p001_z80_rom_sram #(.BASE_WORD(BASE_WORD)) pins(
  .clk,.rst_n(board_rst_n),.run(rom_run),.cpu_ce,.z80_req,.rom_addr,
  .rom_data,.rom_ready,.deadline_miss,
  .load_valid(accept),.load_ready(ready),.load_addr(byte_addr),
  .load_data(ioctl_dout),.load_done(done),.handoff_fault,.busy(physical_busy),
  .sram_a,.sram_dq_in,.sram_dq_out,.sram_dq_oe,.sram_oe_n,.sram_we_n,.sram_lb_n,.sram_ub_n
 );
endmodule
