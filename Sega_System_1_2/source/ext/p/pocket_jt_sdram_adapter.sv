// 80 MHz memory-clock-only candidate. No CDC or Pocket PLL yet.
// Bank 0 sprite, bank 1 tile. Each read returns aligned two-word burst.
// Loading uses the donor programming mode with active-high byte enables.
module pocket_jt_sdram_adapter(
 input logic mem_clk, reset, load_en,
 input logic write_valid, input logic [16:0] write_word_addr,
 input logic [15:0] write_data, input logic [1:0] write_be,
 output wire write_ready, output reg write_done,
 input logic sprite_valid, input logic [15:0] sprite_word_addr,
 output wire sprite_ready, output reg sprite_rsp, output reg [31:0] sprite_data,
 input logic tile_valid, input logic [15:0] tile_word_addr,
 output wire tile_ready, output reg tile_rsp, output reg [31:0] tile_data,
 output wire initializing, output reg fault,
 inout wire [15:0] dram_dq,
 output wire [12:0] dram_a, output wire [1:0] dram_ba, dram_dqm,
 output wire dram_nras, dram_ncas, dram_nwe, dram_ncs, dram_cke
);
 reg [3:0] rd;
 reg [1:0] pending;
 reg [15:0] addr0,addr1;
 reg [15:0] low0,low1;
 reg [1:0] beats0,beats1;
 wire [3:0] ack, dst, dok,rdy;
 wire [15:0] dout;
 reg prog_wr,wr_pending;
 reg [16:0] waddr;
 reg [15:0] wdata;
 reg [1:0] wmask;
 reg [2:0] guard_cycles;
 wire prog_ack,prog_rdy;
 reg [12:0] hcnt;
 wire refresh = hcnt==0;
 assign write_ready=load_en&&!initializing&&!wr_pending&&!pending&&!fault;
 assign sprite_ready=!load_en&&!initializing&&!pending[0]&&!wr_pending&&!fault;
 assign tile_ready=!load_en&&!initializing&&!pending[1]&&!wr_pending&&!fault;
 always @(posedge mem_clk) begin
  if(reset) begin
   rd<=0;pending<=0;addr0<=0;addr1<=0;low0<=0;low1<=0;
   beats0<=0;beats1<=0;sprite_rsp<=0;tile_rsp<=0;
   sprite_data<=0;tile_data<=0;prog_wr<=0;wr_pending<=0;
   waddr<=0;wdata<=0;wmask<=0;write_done<=0;guard_cycles<=0;fault<=0;hcnt<=0;
  end else begin
   hcnt <= hcnt==2559 ? 0 : hcnt+1'b1; // 64 us at 40MHz, nine refreshes per pulse
   write_done<=0;sprite_rsp<=0;tile_rsp<=0;
   if(write_valid&&write_ready) begin
    waddr<=write_word_addr;wdata<=write_data;wmask<=~write_be;
    prog_wr<=1;wr_pending<=1;
   end
   if(prog_ack)prog_wr<=0;
   if(prog_rdy&&wr_pending)guard_cycles<=3;
   else if(guard_cycles!=0) begin
     guard_cycles<=guard_cycles-1'b1;
     if(guard_cycles==1)begin wr_pending<=0;write_done<=1;end
   end
   if((!load_en&&wr_pending)||(load_en&&pending!=0))fault<=1;
   if(sprite_valid&&sprite_ready)begin
    if(sprite_word_addr[0])fault<=1;
    else begin rd[0]<=1;pending[0]<=1;addr0<=sprite_word_addr;beats0<=0;end
   end
   if(tile_valid&&tile_ready)begin
    if(tile_word_addr[0])fault<=1;
    else begin rd[1]<=1;pending[1]<=1;addr1<=tile_word_addr;beats1<=0;end
   end
   if(ack[0])rd[0]<=0;
   if(ack[1])rd[1]<=0;
   if(dok[0]&&pending[0])begin
    if(beats0==0)low0<=dout;
    else if(beats0==1)sprite_data<={dout,low0};
    else fault<=1;
    beats0<=beats0+1'b1;
   end
   if(dok[1]&&pending[1])begin
    if(beats1==0)low1<=dout;
    else if(beats1==1)tile_data<={dout,low1};
    else fault<=1;
    beats1<=beats1+1'b1;
   end
   if(rdy[0]&&pending[0])begin
    if(beats0+(dok[0]?1:0)!=2)fault<=1;
    sprite_rsp<=1;pending[0]<=0;
   end
   if(rdy[1]&&pending[1])begin
    if(beats1+(dok[1]?1:0)!=2)fault<=1;
    tile_rsp<=1;pending[1]<=0;
   end
  end
 end
 jtframe_sdram64 #(.AW(22),.HF(0),.SHIFTED(1),.BA0_LEN(32),.BA1_LEN(32),
 .BA2_LEN(32),.BA3_LEN(32),.PROG_LEN(32),.BA0_WEN(0),.MISTER(0),.RFSHCNT(9),.BAPRIO(1)) ctrl(
 .rst(reset),.clk(mem_clk),.init(initializing),
 .ba0_addr({6'b0,addr0}),.ba1_addr({6'b0,addr1}),.ba2_addr(22'd0),.ba3_addr(22'd0),
 .rd(rd),.wr(4'b0),.ba0_din(16'b0),.ba0_dsn(2'b11),
 .ba1_din(16'b0),.ba1_dsn(2'b11),.ba2_din(16'b0),.ba2_dsn(2'b11),.ba3_din(16'b0),.ba3_dsn(2'b11),
 .prog_en(load_en),.prog_addr({6'b0,waddr[15:0]}),.prog_rd(1'b0),.prog_wr(prog_wr),
 .prog_din(wdata),.prog_dsn(wmask),.prog_ba({1'b0,~waddr[16]}),.prog_dst(),.prog_dok(),.prog_rdy(prog_rdy),.prog_ack(prog_ack),
 .rfsh(refresh),.ack(ack),.dst(dst),.dok(dok),.rdy(rdy),.dout(dout),
 .sdram_dq(dram_dq),.sdram_a(dram_a),.sdram_dqml(dram_dqm[0]),.sdram_dqmh(dram_dqm[1]),
 .sdram_ba(dram_ba),.sdram_nwe(dram_nwe),.sdram_ncas(dram_ncas),.sdram_nras(dram_nras),.sdram_ncs(dram_ncs),.sdram_cke(dram_cke)
 );
endmodule
