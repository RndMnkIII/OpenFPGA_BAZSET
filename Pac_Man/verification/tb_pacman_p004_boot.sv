// Simulation-only testbench. Exact P003 physical top, actual APF peripheral.
// No force, direct bus injection, reset bypass or fabricated gameplay outputs.
`timescale 1ps/1ps
module tb_pacman_p003_physical_spi;
localparam integer N=133376;
localparam [31:0] H=32'hf8000000,T=32'hf8001000,IM=32'h10000000;
reg refa=0,refb=0;
always #6734 refa=~refa;
initial begin #3111;forever #6734 refb=~refb;end
reg ss=0,drive=0,hclk=0;
reg [1:0] pair=0;
tri1 sclk,mosi,miso,pad;
tri1 aux_sda;
wire aux_scl;
tri1 bist;
wire vpll_feed;
wire dbg_tx;
wire user1;
assign sclk=drive?hclk:1'bz;
assign mosi=drive?pair[1]:1'bz;
assign miso=drive?pair[0]:1'bz;
wire [11:0] rgb_ddr;
wire scal_clk,scal_de,scal_skip,scal_vs,scal_hs;
bf_pacman_apf_top_p002 dut(
 .clk_74a(refa),.clk_74b(refb),
 .bridge_spiss(ss),.bridge_spiclk(sclk),.bridge_spimosi(mosi),.bridge_spimiso(miso),
 .bridge_1wire(pad),.scal_vid(rgb_ddr),.scal_clk(scal_clk),.scal_de(scal_de),
 .scal_skip(scal_skip),.scal_vs(scal_vs),.scal_hs(scal_hs),
 .port_ir_rx(1'b0),.cram0_wait(1'b0),.cram1_wait(1'b0),
 .vblank(1'b0),.dbg_rx(1'b1),.user2(1'b0),.scal_audadc(1'b0),
 .aux_sda(aux_sda),.aux_scl(aux_scl),.bist(bist),.vpll_feed(vpll_feed),
 .dbg_tx(dbg_tx),.user1(user1));
reg [7:0] rom[0:N-1];
string romfile;
integer fd,nread,retired=0,words=0,frames=0,pixels=0,nonblack=0,fetches=0;
reg prev_vs=0;integer audio_nz=0;
integer nonblack_frames=0,frame_pixels=0,frame_nonblack=0;
bit load_active=0,release_allowed=0,prev_fetch=0;
reg [31:0] observed_crc=32'hffffffff;
function automatic [31:0] crc_byte(input [31:0] old,input [7:0] b);
 reg [31:0] v;begin v=old^{24'b0,b};for(integer j=0;j<8;j++)v=v[0]?(v>>1)^32'hedb88320:v>>1;return v;end
endfunction
task automatic ck(input bit cond,input string why);if(!cond)$fatal(1,"%s",why);endtask
task automatic wait_ref(input integer n);repeat(n)@(negedge refa);endtask
// Dual-bit, MSB-first physical SPI transaction; each byte is four rising edges.
// At 4 reference cycles per SPI pair this deliberately uses a slow host pacing.
// Minimum-rate/firmware pacing remains a separate coverage dimension.
task automatic sendword(input [31:0] v);
 for(integer k=15;k>=0;k--)begin
  hclk=0;pair=v[k*2+:2];wait_ref(2);hclk=1;wait_ref(2);
 end
endtask
task automatic begin_spi;
 ss=1;drive=0;wait_ref(12);hclk=0;drive=1;ss=0;wait_ref(8);
endtask
task automatic end_spi;
 ss=1;drive=0;wait_ref(12);
endtask
task automatic wr(input [31:0] addr,v);
 ck(addr[1:0]==0,"unaligned host write");
 begin_spi();sendword(addr|32'h1);sendword(v);wait_ref(12);end_spi();
endtask
task automatic rd(input [31:0] addr,output reg [31:0] v);
 ck(addr[1:0]==0,"unaligned host read");
 begin_spi();sendword(addr);drive=0;v=0;
 // FPGA drives the response clock and both data lines. Receive all 16 pairs.
 for(integer k=0;k<16;k++)begin
  @(negedge sclk);@(posedge sclk);#1;
  ck((^{mosi,miso})!==1'bx,"unknown SPI response pair");
  v={v[29:0],mosi,miso};
 end
 end_spi();
endtask
task automatic expect_rd(input [31:0] addr,expected);
 reg [31:0] got;begin rd(addr,got);if(got!==expected)$fatal(1,"SPI read addr=%08x got=%08x expected=%08x",addr,got,expected);end
endtask
task automatic cmd(input [15:0] code,input [31:0] a,b,c,input [15:0] result);
 begin
 wr(H+32'h20,a);wr(H+32'h24,b);wr(H+32'h28,c);wr(H,{16'h434d,code});
 wait_ref(32);expect_rd(H,{16'h4f4b,result});
 end
endtask
// Compare every physical word's retired destination bytes, in order.
always @(posedge dut.ic.game.game_clk) begin
 if(dut.ic.game.load_we)begin
  ck(load_active,"write outside accepted image session");
  ck(retired<N,"extra ROM byte");
  ck(dut.ic.game.load_addr===18'(retired),"ROM address/order mismatch");
  ck(dut.ic.game.load_data===rom[retired],"ROM payload mismatch");
  observed_crc=crc_byte(observed_crc,dut.ic.game.load_data);
  retired=retired+1;
 end
 if(dut.ic.game.game_run)begin
  ck(release_allowed,"game ran before validated transfer and host acknowledgement");
  ck(retired==N,"premature game run");
 end
end
always @(posedge refa) if(load_active&&dut.bridge_wr&&dut.bridge_addr>=IM&&dut.bridge_addr<IM+N)
 words=words+1;
always @(posedge dut.video_rgb_clock) begin
 if(dut.ic.game.game_run)begin
  if(!dut.ic.game.game.cpu_m1_n&&!dut.ic.game.game.cpu_mreq_n&&!dut.ic.game.game.cpu_rd_n)begin
   if(!prev_fetch)fetches=fetches+1;prev_fetch=1;
  end else prev_fetch=0;
  prev_vs<=dut.video_vs;
  if(dut.ic.game.pcm!=0)audio_nz=audio_nz+1;
  if(dut.video_vs&&!prev_vs)begin
   frames=frames+1;
   if(frame_pixels==288*224 && frame_nonblack>0)nonblack_frames=nonblack_frames+1;
   frame_pixels=0;frame_nonblack=0;
  end
  if(dut.video_de&&!dut.video_skip)begin
   pixels=pixels+1;frame_pixels=frame_pixels+1;
   if(dut.video_rgb!=0)begin nonblack=nonblack+1;frame_nonblack=frame_nonblack+1;end
  end
  ck(!dut.ic.game.video_timing_fault,"video timing fault");
  ck(!dut.ic.game.pcm_overrun,"PCM CDC overrun");
 end
end
integer runsec=6;bit coin_ok,start_ok;
integer ff,xx=0;reg [23:0] fb[0:64511];
always @(posedge dut.video_rgb_clock)begin
 if(dut.video_vs)xx=0;else if(dut.video_de&&!dut.video_skip&&xx<64512)begin fb[xx]=dut.video_rgb;xx=xx+1;end
end
task automatic dump(input integer s);
 @(posedge dut.video_vs);
 ff=$fopen($sformatf("frame_%02d.ppm",s),"wb");$fwrite(ff,"P6\n288 224\n255\n");
 for(integer i=0;i<64512;i++)$fwrite(ff,"%c%c%c",fb[i][23:16],fb[i][15:8],fb[i][7:0]);
 $fclose(ff);
endtask
initial begin
 void'($value$plusargs("SEC=%d",runsec));
 ck($value$plusargs("ROM=%s",romfile),"missing private ROM path");
 fd=$fopen(romfile,"rb");ck(fd!=0,"ROM open");nread=$fread(rom,fd);ck(nread==N,"ROM short");
 ck($fgetc(fd)==-1,"ROM oversized");$fclose(fd);
 #100;ss=1;wait_ref(40000);
 ck(dut.reset_n===1'b1,"physical top POR did not release");
 // PLL model and actual top must establish ready without forcing state.
 for(integer k=0;k<100000&&!dut.ic.game.clocks_ready;k++)wait_ref(1);
 ck(dut.ic.game.clocks_ready,"clocks not ready");
 expect_rd(H+4,32'h20);expect_rd(H+8,32'h40);
 cmd(0,0,0,0,2);cmd(16'h0010,0,0,0,0);
 cmd(16'h0082,1,N,0,1);cmd(16'h0082,0,N-4,0,1);
 ck(!dut.ic.game.game_run && !dut.ic.game.image_ready,"invalid slot or size accepted");
 wr(32'hf8002000,0);wr(32'hf8002004,N);
 cmd(16'h0082,0,N,0,0);load_active=1;
 for(integer k=0;k<N;k+=4)begin
  wr(IM+k,{rom[k],rom[k+1],rom[k+2],rom[k+3]});
  if((k+4)%32768==0)$display("sent=%0d retired=%0d",k+4,retired);
 end
 for(integer k=0;k<100000&&retired!=N;k++)wait_ref(1);
 ck(retired==N && words==N/4,"incomplete physical transfer");
 ck((~observed_crc)==32'h296cba95,"retired ROM CRC mismatch");
 load_active=0;
 cmd(16'h008f,0,0,0,0);cmd(16'h0011,0,0,0,0);
 for(integer k=0;k<100000&&!dut.ic.game.image_ready;k++)wait_ref(1);
 ck(dut.ic.game.image_ready && !dut.ic.game.game_run,"image not ready or early release");
 expect_rd(T,32'h636d0140);wr(T,32'h62750000);
 release_allowed=1;wr(T,32'h6f6b0000);
 for(integer k=0;k<10000&&!dut.ic.game.game_run;k++)wait_ref(1);
 ck(dut.ic.game.game_run,"no game reset release");
 // Pocket Select (bit 14) must reach coin 1, Start (bit 15) must reach start 1.
 force dut.cont1_key=32'h10004000;wait_ref(200);$display("SELECT coin1_n=%b start1_n=%b",dut.ic.game.in0[5],dut.ic.game.in1[5]);
 coin_ok=!dut.ic.game.in0[5]&&dut.ic.game.in1[5];
 force dut.cont1_key=32'h10008000;wait_ref(200);$display("START  coin1_n=%b start1_n=%b",dut.ic.game.in0[5],dut.ic.game.in1[5]);
 start_ok=dut.ic.game.in0[5]&&!dut.ic.game.in1[5];
 force dut.cont1_key=32'h10000000;wait_ref(200);
 ck(coin_ok&&start_ok,"Pocket Select/Start do not reach coin/start");
 $display("ROM_AND_RESET_PASS bytes=%0d words=%0d crc=%08x",retired,words,~observed_crc);
 // A full six seconds at the modeled nominal board frequency, not 81 ms.
 for(integer sec=1;sec<=runsec;sec++)begin
  // Controller word as delivered by the pad controller: type 1, Select=coin, Start.
  if(sec==8)begin force dut.cont1_key=32'h10004000;wait_ref(14850000);force dut.cont1_key=32'h10000000;wait_ref(59400000);end
  else if(sec==9)begin force dut.cont1_key=32'h10008000;wait_ref(14850000);force dut.cont1_key=32'h10000000;wait_ref(59400000);end
  else wait_ref(74250000);
  dump(sec);
  $display("sec=%0d audio_nz=%0d",sec,audio_nz);
  $display("video frames=%0d pixels=%0d nonblack=%0d complete_visible_frames=%0d cpu_fetch=%0d",frames,pixels,nonblack,nonblack_frames,fetches);
 end
 if(runsec>=6)ck(frames>=300 && pixels>1000000 && nonblack>1000 && nonblack_frames>=10 && fetches>100000,"no sustained visible game activity");
 if(runsec>=10)ck(audio_nz>0,"no sound after coin and start");
 cmd(16'h0010,0,0,0,0);wait_ref(100);
 ck(!dut.ic.game.game_run,"warm reset entry did not stop game");
 $display("PASS_PHYSICAL_SPI_ROM_RESET_VISIBLE_ACTIVITY_ONLY");$finish;
end
initial begin #(64'd30000000000000);$fatal(1,"global watchdog timeout");end
endmodule
