`timescale 1ns/1ps
module tb;
reg clk=0;always #10.1585 clk=~clk;
reg reset=1,coin=0,start=0;reg[6:0] p1=0;
reg[31:0] words[0:1605631];
wire[17:0] progaddr,okiaddr;wire progreq;
wire[24:0] bgaddr,t0,t1;
wire[1:0] req;wire[1:0][25:1] addr;
reg[1:0] ack=0;reg[1:0][63:0] data=0;
wire[16:0] sa;wire[15:0] sdout;wire dqoe,oe,we,ub,lb;
reg[15:0] smem[0:32767];wire[15:0] sdin=(!oe&&we)?smem[sa]:16'h0000;
integer attempts=0,drops=0;
always @(posedge we)if(dqoe)begin attempts++; if(dut.u_cpu_work_ram.initialized&&attempts%127==0)drops++;else begin if(!ub)smem[sa][15:8]=sdout[15:8];if(!lb)smem[sa][7:0]=sdout[7:0];end end
function automatic [7:0] byteat(input [24:0] a);
 case(a[1:0])
 0:byteat=words[a[24:2]][31:24];
 1:byteat=words[a[24:2]][23:16];
 2:byteat=words[a[24:2]][15:8];
 3:byteat=words[a[24:2]][7:0];
 endcase
endfunction
function automatic [15:0] wordat(input [24:0] a);wordat={byteat(a),byteat(a+1)};endfunction
wire[15:0] progdata; wire progready,romreq;
 wire [25:1] romaddr; reg romack=0;
 reg [63:0] romline=0;
 reg [25:1] pending_romaddr;
 reg [5:0] romdelay=0;
 reg [1:0] romstate=0;
 integer romseed=7651,rombursts=0,romcompares=0,soundfetch=0,stackwrites=0;
 berlinwall_68000_rom0_cache #(.SDR_AW(25)) cache(
  .clk_sys(clk),.reset(reset),.cpu_req(progreq),
  .cpu_rom_byte_addr(progaddr),.cpu_ready(progready),.cpu_word(progdata),
  .sdr_req(romreq),.sdr_addr(romaddr),.sdr_ack(romack),.sdr_dout(romline));
 always @(posedge clk)begin
  romack<=0;
  if(reset)begin romstate<=0;romdelay<=0;end
  else case(romstate)
    0:if(romreq)begin pending_romaddr<=romaddr;romdelay<=6+($urandom(romseed)%29);romstate<=1;end
    1:if(romdelay!=0)romdelay<=romdelay-1'b1;
      else begin
       for(int k=0;k<8;k++)romline[k*8+:8]<=byteat({pending_romaddr[24:1],1'b0}+k);
       romack<=1;rombursts++;romstate<=2;
      end
    2:if(!romreq)romstate<=0;
    default:romstate<=0;
  endcase
 end
reg[15:0] bgword=0;
always @(posedge clk)begin
 bgword<=wordat(bgaddr);
 ack<=req;
 for(int j=0;j<2;j++)if(req[j])for(int k=0;k<4;k++)data[j][k*16+:16]<=wordat({addr[j][24:1],1'b0}+2*k);
end
berlinwall_game_fabric #(.SYS_HZ(49218750),.SDR_AW(25)) dut(
 .clk_sys(clk),.reset(reset),.video_reset(reset),.paused(1'b0),.rom_download_complete(1'b1),
 .sram_a(sa),.sram_dq_in(sdin),.sram_dq_out(sdout),.sram_dq_oe(dqoe),.sram_oe_n(oe),.sram_we_n(we),.sram_ub_n(ub),.sram_lb_n(lb),
 .player1_pressed(p1),.player2_pressed(7'd0),.start1(start),.start2(1'b0),.coin1(coin),.coin2(1'b0),
 .service_dip(1'b0),.tilt(1'b0),.service1(1'b0),.dip1(8'hff),.dip2(8'hff),
 .cpu_rom_byte_addr(progaddr),.cpu_rom_req(progreq),.cpu_rom_word_data(progdata),.cpu_rom_ready(progready),
 .bitmap_rom0_byte_addr(bgaddr),.bitmap_rom_word_one_sysclk_later(bgword),
 .tile_rom0_byte_addr0(t0),.tile_rom0_byte_addr1(t1),.tile_byte0(byteat(t0)),.tile_byte1(byteat(t1)),.tile_hit0(1'b1),.tile_hit1(1'b1),
 .sprite_sdr_req(req),.sprite_sdr_addr(addr),.sprite_sdr_ack(ack),.sprite_sdr_data(data),
 .oki_rom_byte_addr(okiaddr),.oki_rom_byte_data(byteat(25'h5e0000+okiaddr)),.oki_rom_valid(1'b1));
int sysreads=0,coinseen=0,startseen=0,abseen=0,frames=0,txn=0,tutorialseen=0,skipbranch=0,skipstate=0;
bit held=0;
reg[23:0] ha[0:1023];reg[15:0] hd[0:1023];reg[5:0] hf[0:1023];
always @(posedge clk)begin
 if(dut.sprite_capture&&!dut.u_game_ram.capture_ok&&dut.memory_initialized&&!dut.reset_cpu)$fatal(1,"missed sprite capture");
 if(dut.native_line_start&&dut.raster_y==0)begin
  frames++;
  if(frames%30==0)begin $display("SPRITE frame=%d overruns=%d busy=%d ROM checks=%d RTS=%d",frames,dut.sprite_frame_overruns,dut.sprite_render_busy,romcompares,soundfetch);$fflush();end
 end
 if(dut.as_n||!dut.cycle_active)held=0;
 else if(!dut.cpu_dtack_n&&!held)begin
  held=1;ha[txn%1024]=dut.a;hd[txn%1024]=dut.read_n?dut.cpu_rdata:dut.cwrite;hf[txn%1024]={dut.fc,dut.read_n,dut.uds_n,dut.lds_n};txn++;
  if(dut.rom_sel&&dut.read_n)begin
    if(dut.cpu_rdata!==wordat(dut.a))$fatal(1,"ROM CACHE ORACLE MISMATCH address=%h actual=%h expected=%h",dut.a,dut.cpu_rdata,wordat(dut.a));
    romcompares++;
  end
  if(dut.wram_sel&&!dut.read_n&&dut.a>=24'h20df94&&dut.a<=24'h20df9a)stackwrites++;
  if(dut.rom_sel&&dut.read_n&&(dut.fc==3'b110||dut.fc==3'b010))begin
    if(dut.a==24'h028f4c)soundfetch++;

    if(dut.a==24'h01525e&&startseen>0)tutorialseen++;
    if(dut.a==24'h015332&&p1==7'h30&&abseen>0)begin skipbranch++;$display("ACTUAL TUTORIAL SKIP TARGET fetched frame=%d",frames);$fflush();end
  end
  if(dut.wram_sel&&!dut.read_n&&dut.a==24'h202952&&!dut.uds_n&&dut.cwrite[15:8]==8'h02&&skipbranch>0)begin skipstate++;$display("POST SKIP STATE write frame=%d",frames);$fflush();end
  if(dut.a==24'h680004&&dut.read_n)begin
   sysreads++;if(!dut.cpu_rdata[10])coinseen++;if(!dut.cpu_rdata[8])startseen++;
  end
  if(dut.a==24'h680000&&dut.read_n&&dut.cpu_rdata[13:12]==0&&startseen>0)abseen++;
 end
 if(dut.u_original_fx68k.u_cpu.iAddrErr)begin
  $display("REAL CPU ADDRESS ERROR frame=%d coin=%d start=%d ab=%d",frames,coinseen,startseen,abseen);
  for(int j=0;j<1024;j++)$display("TRACE %h %h %b",ha[(txn+j)%1024],hd[(txn+j)%1024],hf[(txn+j)%1024]);
  $fatal(1,"actual fx68k exception");
 end
end
task runframes(input int n);
 int stop;begin stop=frames+n;while(frames<stop)@(negedge clk);end
endtask
initial begin
 $readmemh("private_rom/berlwall_words.hex",words);
 repeat(8)@(negedge clk);reset=0;
 while(sysreads<32&&frames<600)begin
  runframes(10);$display("DIRECT CPU boot frames=%d sysreads=%d bus=%h txn=%d",frames,sysreads,dut.a,txn);$fflush();
 end
 if(sysreads<32)$fatal(1,"no real input polling");
 coin=1;runframes(3);coin=0;runframes(10);
 start=1;runframes(5);start=0;
 $display("DIRECT CPU credit/start consumed coin=%d start=%d frames=%d",coinseen,startseen,frames);$fflush();

 for(int j=0;j<180&&tutorialseen==0;j++)runframes(1);
 if(tutorialseen==0)$fatal(1,"did not enter original tutorial instruction");
 $display("ACTUAL TUTORIAL ENTERED at frame=%d",frames);$fflush();
 p1=7'h30;runframes(12);p1=0;runframes(120);
 if(skipbranch==0||skipstate==0)$fatal(1,"original skip branch or next-state write did not execute");

 if(coinseen==0||startseen==0||abseen==0||drops==0)$fatal(1,"actual control coverage not met");
 $display("PASS direct actual CPU fabric tutorial skip coin=%d start=%d ab=%d branch=%d state=%d frames=%d txn=%d",coinseen,startseen,abseen,skipbranch,skipstate,frames,txn);
 $display("Injected dropped writes recovered=%0d",drops);
 $display("CACHE ORACLE compares=%d bursts=%d original sound RTS fetches=%d watched stack writes=%d",romcompares,rombursts,soundfetch,stackwrites);
 if(romcompares<100000||rombursts<1000||soundfetch<2)$fatal(1,"missing cache/sound coverage");
 $finish;
end
initial begin repeat(40) #1000000000;$fatal(1,"watchdog");end
endmodule

