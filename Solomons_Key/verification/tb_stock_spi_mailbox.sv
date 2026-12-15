`timescale 1ps/1ps
module tb_stock_spi;
 parameter integer WRONG_POINTER=0, FULL=0;
 parameter integer HALF_PS=6734, HOST_PHASE_PS=0;
 localparam integer BYTES=266240;
 localparam [31:0] BASE=32'hf8000000;
 reg hc=0,init_reset=1;
 initial begin #(HOST_PHASE_PS+1);forever #6734 hc=~hc;end
 reg ss=0,drive=0,sclk=0;
 reg [1:0] dio=0;
 tri phy_clk;tri [1:0] phy_dio;
 assign phy_clk=drive?sclk:1'bz;
 assign phy_dio=drive?dio:2'bzz;
 wire [31:0] addr,data,response;
 wire wr,rd,addr_valid;
 reg [31:0] params,response_ptr,r; integer i;
 io_bridge_peripheral spi(.clk(hc),.reset_n(!init_reset),.endian_little(1'b0),
 .pmp_addr(addr),.pmp_addr_valid(addr_valid),.pmp_rd(rd),.pmp_rd_data(response),
 .pmp_wr(wr),.pmp_wr_data(data),.phy_spimosi(phy_dio[1]),.phy_spimiso(phy_dio[0]),
 .phy_spiclk(phy_clk),.phy_spiss(ss));
 core_top dut(.clk_74a(hc),.clk_74b(hc),.bridge_wr(wr),.bridge_rd(rd),
 .bridge_addr(addr),.bridge_wr_data(data),.bridge_rd_data(response),
 .cont1_key(32'd0),.cont2_key(32'd0));
 defparam dut.io.EXPECTED_CRC = FULL ? 32'h16dd0deb : 32'h7b7dc366;
 task automatic send_word(input [31:0] w);
  integer j;
  begin for(j=15;j>=0;j=j-1)begin sclk=0;dio=w[j*2+:2];#(HALF_PS);sclk=1;#(HALF_PS);sclk=0;end end
 endtask
 task automatic start_tx;
  begin ss=0;drive=1;sclk=0;#60000;end
 endtask
 task automatic write32(input [31:0] a,v);
  begin start_tx();send_word(a|1);send_word(v);#60000;ss=1;drive=0;#650000;end
 endtask
 task automatic read32(input [31:0] a,output [31:0] v);
  integer j;
  begin start_tx();send_word(a);drive=0;v=0;#1;
   wait(phy_clk===1'b0||phy_clk===1'b1);
   if(phy_clk!==1'b1)$fatal(1,"missing stock high marker");
   #2000;if(phy_dio!==2'b11)$fatal(1,"bad marker");
   for(j=0;j<16;j=j+1)begin @(negedge phy_clk);@(posedge phy_clk);#2000;v={v[29:0],phy_dio};end
   if((^v)===1'bx)$fatal(1,"unknown read %h at %h",v,a);
   #30000;ss=1;#120000;
  end
 endtask
 task automatic command(input [15:0] c,want);
  reg [31:0] result;integer q;
  begin write32(BASE,{16'h434d,c});read32(BASE,result);q=0;
   while(result[31:16]!==16'h4f4b&&q<32)begin read32(BASE,result);q=q+1;end
   if(result!=={16'h4f4b,want})$fatal(1,"cmd %h got %h expected %h",c,result,want);
  end
 endtask
 task automatic slot(input [31:0] sid,bytes,input [15:0] want);
  begin write32(params,sid);write32(params+4,bytes);command(16'h0082,want);end
 endtask

 initial begin
  if(WRONG_POINTER==1)force dut.icb.host_4=32'hf8000020;
  if(WRONG_POINTER==2)force dut.icb.host_4=32'h20000020;
  #1000;ss=1;repeat(32)@(negedge hc);init_reset=0;repeat(32)@(negedge hc);
  read32(BASE+4,r);params=BASE+r;
  if(WRONG_POINTER==0&&r!==32'h20 || WRONG_POINTER==1&&params!==32'hf0000020 || WRONG_POINTER==2&&params!==32'h18000020)$fatal(1,"pointer math");
  $display("PIN parameter pointer=%08h absolute=%08h",r,params);
  read32(BASE+8,r);response_ptr=BASE+r;
  if(r!==32'h40||response_ptr!==32'hf8000040)$fatal(1,"response pointer");
  command(16'h0000,2);
  write32(BASE+32,0);write32(BASE+36,BYTES);command(16'h00b1,16'hffff);
  if(WRONG_POINTER!=0)begin
    slot(0,BYTES,1);
    if(dut.io.admitted||dut.io.native_board.received!=0||!dut.io.reset_game)$fatal(1,"bad pointer admitted");
    $display("PASS negative pointer %0d",WRONG_POINTER);$finish;
  end
  command(16'h0082,1);
  write32(params,0);write32(params+4,BYTES);write32(32'hf8010024,BYTES);command(16'h0082,1);
  slot(1,BYTES,1);slot(0,BYTES-4,1);slot(32'h10000,BYTES,1);
  slot(0,BYTES,0);
  if(FULL)begin
    for(i=0;i<BYTES;i=i+4)write32(i,{8'(i),8'(i+1),8'(i+2),8'(i+3)});
    command(16'h008f,0);repeat(100)@(negedge hc);
    if(!dut.io.setup_done||dut.io.error||dut.io.native_board.received!=BYTES)$fatal(1,"full setup not ready");
    command(16'h0000,3);
    read32(32'hf8001000,r);if(r!==32'h636d0140)$fatal(1,"ready notification");
    write32(32'hf8001000,32'h6f6b0000);
    write32(params,32'h6b1920f8);write32(params+4,32'h20261209);write32(params+8,32'h03093552);command(16'h0090,0);
    command(16'h0011,0);command(16'h0000,4);
    if(dut.io.reset_game||!dut.io.setup_done)$fatal(1,"full reset failed");
    $display("PASS full pin transfer, bytes=%0d CRC=%08h",dut.io.native_board.received,~dut.io.crc);
    $finish;
  end
  write32(0,32'h00010203);repeat(100)@(negedge hc);
  if(!dut.io.admitted||dut.io.native_board.received!=4||!dut.io.reset_game)$fatal(1,"payload prefix failed");
  command(16'h008f,0);repeat(100)@(negedge hc);
  if(!dut.io.error||dut.io.setup_done||!dut.io.reset_game)$fatal(1,"truncated pin transfer accepted");
  $display("PASS exact real SPI pointer, slot request, prefix transfer, truncation rejection");$finish;
 end
 initial begin #200000000000;$fatal(1,"timeout");end
endmodule

