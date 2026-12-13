module tb_p006_perf_long;
 reg clk=0,reset=1; wire main_wait_n,sound_wait_n,mux_main_wait,mux_sound_wait; integer ideal=0;
 always #5 clk=~clk;
 reg [7:0] keycoin=8'hff,pad1=8'hff,pad2=8'hff,dip1=8'hcf,dip2=8'hff;
 wire main_rom_request,sound_rom_request,tile_rom_req,sprite_rom_req;
 wire [18:0] main_rom_address,tile_rom_address,sprite_rom_address;
 wire [17:0] sound_rom_address;
 wire [7:0] main_rom_data,sound_rom_data,mux_main_data,mux_sound_data; wire [31:0] sprite_rom_data;
 wire [1:0] tile_rom_region;
 wire tile_rom_ready,sprite_rom_ready;
 wire tile_rom_valid,sprite_rom_valid;
 wire [31:0] tile_rom_data;
 wire pixel_ce,hblank,vblank,hsync,vsync,visible,audio_ce,sound_command_valid,sound_reset,main_irq_ack,main_write,main_read,sound_latch_read,ym0_write,ym1_write;
 wire [7:0] red,green,blue,sound_command,main_bus_data,sound_bus_data,main_route,rom_bank;
 wire [15:0] late_lines,late_frames,main_bus_address,sound_bus_address;
 wire signed [15:0] audio;
 licensed_upl_robokid_complete #(.DYNAMIC_PROFILE(1)) dut(.board_profile(profile),.*);
 reg [31:0] words[0:565247];
 string game="robokid";
 reg [1:0] profile=2;
 initial begin
  if($value$plusargs("SET=%s",game))begin end
  if(game=="mnight"||game=="arkarea")profile=1;
  if(game=="ninjakd2")profile=0;
  if(game=="omegaf")profile=3;
  if($value$plusargs("IDEAL=%d",ideal))begin end
  $readmemh({"private_sim_roms/",game,"_words.hex"},words);
  repeat(30)@(negedge clk);reset=0;
 end
 wire [21:0] sndphys=(sound_rom_address[17:16]==0?22'h050000:22'h0d0000)+{4'b0,sound_rom_address};
 assign main_rom_data=ideal?words[main_rom_address>>2][8*main_rom_address[1:0]+:8]:mux_main_data;
 assign sound_rom_data=ideal?words[sndphys>>2][8*sndphys[1:0]+:8]:mux_sound_data;
 assign main_wait_n=ideal||mux_main_wait;
 assign sound_wait_n=ideal||mux_sound_wait;
 wire mem_req;
 wire [21:0] mem_addr;
 reg mem_valid=0;
 reg [31:0] mem_data;
 integer latency=7,delay=0; initial if($value$plusargs("LATENCY=%d",latency))begin end wire mem_ready=delay==0;
 licensed_upl_robokid_rom_mux mux(.clk(clk),.reset(reset),.main_req(main_rom_request&&!ideal),.sound_req(sound_rom_request&&!ideal),.main_addr(main_rom_address),.sound_addr(sound_rom_address),
 .main_wait_n(mux_main_wait),.sound_wait_n(mux_sound_wait),.main_data(mux_main_data),.sound_data(mux_sound_data),
 .tile_req(tile_rom_req),.sprite_req(sprite_rom_req),.tile_region(tile_rom_region),.tile_addr(tile_rom_address),.sprite_addr(sprite_rom_address),
 .tile_ready(tile_rom_ready),.sprite_ready(sprite_rom_ready),.tile_valid(tile_rom_valid),.sprite_valid(sprite_rom_valid),.tile_data(tile_rom_data),.sprite_data(sprite_rom_data),
 .mem_req(mem_req),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_valid(mem_valid),.mem_data(mem_data));
 integer reads=0,rmain=0,rsound=0,rtile=0,rsprite=0;
 always @(posedge clk)begin
  mem_valid<=0;
  if(delay>0)begin delay<=delay-1; if(delay==1)mem_valid<=1;end
  if(mem_req&&mem_ready)begin
   delay<=latency+((reads%40==0)?3:0);mem_data<=words[mem_addr>>2];reads++;
   case(mux.owner) 0:rmain++;1:rsound++;2:rtile++;3:rsprite++;endcase
  end
 end
 integer frames=0,target=900,nom=0,waits=0,m1=0,halt=0,snom=0,swaits=0,irqs=0,writes=0,scrolls=0,pixels=0,oldmiss=0,oldframe=0;
 integer sprite_cycles=0,sprite_max=0,lines_cycles=0,line_max=0,frame_acks=0;
 reg old_vblank=1,old_sprite_busy=0,old_line_busy=0,old_irq=0;
 reg [47:0] old_scroll=0;
 integer flagset=0,flagclear=0,readyset=0,readyclear=0,idle_wait=0;
 integer totalnom=0,totalwait=0,totalm1=0,totalhalt=0,totalsnom=0,totalswait=0;
 integer fd=0; string tag="perf"; integer capture=0,logstep=10;
 initial begin
  if($value$plusargs("FRAMES=%d",target))begin end
  if($value$plusargs("TAG=%s",tag))begin end
  if($value$plusargs("STEP=%d",logstep))begin end
 end
 always @(posedge clk)if(!reset)begin
  if(dut.board.main_cpu_ce)begin
   nom++;totalnom++;
   if(dut.board.main_cpu.cpu.u.TState==2&&!main_wait_n)begin waits++;totalwait++;if((main_rom_address>=19'h103&&main_rom_address<=19'h10a)||(main_rom_address>=19'h327&&main_rom_address<=19'h32e))idle_wait++;end
   if(dut.board.main_cpu.cpu.u.TState==2&&dut.board.main_cpu.cpu.u.MCycle==1&&main_wait_n)begin m1++;totalm1++;end
   if(dut.board.main_halt)begin halt++;totalhalt++;end
  end
  if(dut.board.sound_cpu.cpu_ce&&!dut.board.sound_cpu.cpu_reset)begin
   snom++;totalsnom++;
   if(dut.board.sound_cpu.cpu.u.TState==2&&!dut.board.sound_cpu.cpu_wait_n)begin swaits++;totalswait++;end
  end
  if(main_write&&main_bus_address==16'he004)begin if(main_bus_data[0])flagset++;else flagclear++;end
  if(main_write&&main_bus_address==16'he005)begin if(main_bus_data[0])readyset++;else readyclear++;end
  if(main_irq_ack&&!old_irq)begin irqs++;frame_acks++;end
  old_irq<=main_irq_ack;
  if(dut.scroll_x!=old_scroll)scrolls++;
  old_scroll<=dut.scroll_x;
  if(dut.video.sprite_busy)sprite_cycles++;
  if(old_sprite_busy&&!dut.video.sprite_busy)begin if(sprite_cycles>sprite_max)sprite_max=sprite_cycles;sprite_cycles=0;end
  old_sprite_busy<=dut.video.sprite_busy;
  if(dut.video.line_busy)lines_cycles++;
  if(old_line_busy&&!dut.video.line_busy)begin if(lines_cycles>line_max)line_max=lines_cycles;lines_cycles=0;end
  old_line_busy<=dut.video.line_busy;
 end
 always @(negedge clk)if(!reset)begin
  old_vblank<=vblank;
  if(old_vblank&&!vblank)begin
   frames++;pixels=0;
   if(frames==630)keycoin=8'hfd;
   if(frames==680)keycoin=8'hff;
   if(frames==700)keycoin=8'hbf;
   if(frames==740)keycoin=8'hff;
   if(frames==760)keycoin=8'hfe;
   if(frames==800)keycoin=8'hff;
   if(frames==850)pad1=8'hee;
   if(frames==970)pad1=8'hff;
   // Secondary setup/coin/start window if slower baseline has not reached gameplay.
   if(frames==1050)keycoin=8'hfd;
   if(frames==1100)keycoin=8'hff;
   if(frames==1120)keycoin=8'hbf;
   if(frames==1160)keycoin=8'hff;
   if(frames==1180)keycoin=8'hfe;
   if(frames==1220)keycoin=8'hff;
   if(frames==1240)pad1=8'hee;
   if(frames==1340)pad1=8'hff;
   capture=frames==target||frames==850||frames==900||frames==1000||frames==1250;
   if(capture)begin fd=$fopen($sformatf("private_sim_roms/p005_%s_%s_%0d.ppm",tag,game,frames),"wb");$fwrite(fd,"P6\n256 192\n255\n");end
  end
  if(visible&&pixel_ce)begin pixels++;if(capture)$fwrite(fd,"%c%c%c",red,green,blue);end
  if(!old_vblank&&vblank&&frames>0)begin
   if(capture)$fclose(fd);
   if(frames%logstep==0||frames==target)begin
    $display("PERF frame=%0d ce=%0d wait=%0d m1=%0d halt=%0d sce=%0d swait=%0d irq=%0d scroll=%0d reads=%0d main=%0d snd=%0d tile=%0d spr=%0d line_late=%0d spr_late=%0d linemax=%0d sprmax=%0d E004set=%0d E004clear=%0d E005set=%0d E005clear=%0d idlewait=%0d scrollx=%h scrolly=%h",frames,totalnom,totalwait,totalm1,totalhalt,totalsnom,totalswait,irqs,scrolls,reads,rmain,rsound,rtile,rsprite,late_lines,late_frames,line_max,sprite_max,flagset,flagclear,readyset,readyclear,idle_wait,dut.scroll_x,dut.scroll_y);
    $fflush();
   end
   if(pixels!=49152)$fatal(1,"raster size");
   if(frames==target)begin $display("PASS PERF %s %s",tag,game);$finish;end
  end
 end
endmodule

