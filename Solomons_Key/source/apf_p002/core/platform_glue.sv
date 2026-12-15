// BAZSET APF transport from Toki P024 generic loader, adapted for Chack'n Pop.
// The bridge has no backpressure: excess/malformed writes fail closed.
module arcade_pocket_loader #(parameter integer BYTES=77824, AW=10, BYTE_INTERVAL=1)(
 input wire host_clk, sys_clk, reset,
 input wire [31:0] addr, data, input wire wr, complete,
 input wire wait_byte,
 output reg download=0, output wire byte_wr,
 output wire [26:0] byte_addr, output wire [7:0] byte_data,
 output reg host_error=0, output wire drained
);
 // Async assertion reaches even a stopped clock; release needs two local edges.
 (* async_reg="true" *) reg [1:0] host_reset_pipe=2'b11,sys_reset_pipe=2'b11;
 always @(posedge host_clk or posedge reset)
  if(reset)host_reset_pipe<=2'b11;else host_reset_pipe<={host_reset_pipe[0],1'b0};
 always @(posedge sys_clk or posedge reset)
  if(reset)sys_reset_pipe<=2'b11;else sys_reset_pipe<={sys_reset_pipe[0],1'b0};
 localparam DEPTH=1<<AW;
 reg [31:0] fifo[0:DEPTH-1];
 reg [AW:0] wp=0,rp=0,wg=0,rg=0;
 (* async_reg="true" *) reg [AW:0] r1=0,r2=0,w1=0,w2=0;
 wire [AW:0] wn=wp+1'b1,rn=rp+1'b1;
 wire [AW:0] wgn=(wn>>1)^wn,rgn=(rn>>1)^rn;
 wire full=(wgn=={~r2[AW:AW-1],r2[AW-2:0]});
 wire empty=(rg==w2);
 // P021: bounded counters, exact zero-extended host address check.
 localparam integer BCW=$clog2(BYTES+4);
 reg [BCW-1:0] next_addr=0,byte_count=0;
 assign byte_addr={{(27-BCW){1'b0}},byte_count};
 reg finish=0;
 wire push=wr && addr<32'h01000000;
 always @(posedge host_clk) begin
  if(host_reset_pipe[1]) begin wp<=0;wg<=0;r1<=0;r2<=0;next_addr<=0;finish<=0;host_error<=0;end
  else begin
   r1<=rg;r2<=r1;
   if(push) begin
    if(full||finish||addr!={{(32-BCW){1'b0}},next_addr}||addr>=BYTES||addr[1:0]!=0)host_error<=1;
    else begin fifo[wp[AW-1:0]]<=data;wp<=wn;wg<=wgn;next_addr<=next_addr+BCW'(4);end
   end
   if(complete) begin finish<=1;if(next_addr!=BCW'(BYTES))host_error<=1;end
  end
 end
 (* async_reg="true" *) reg fin1=0,fin2=0,err1=0,err2=0;
 reg [31:0] word_data=0;
 reg have=0, closed=0;
 reg [1:0] lane=0;
 assign byte_data=word_data[31:24];
 // Pocket CRC consumes one bit per system cycle. Only the APF instance
 // uses interval=8; keep the generic transport usable at interval=1.
 localparam integer CIW=(BYTE_INTERVAL<=1)?1:$clog2(BYTE_INTERVAL);
 reg [CIW-1:0] cooldown=0;
 assign byte_wr=download&&have&&!wait_byte&&cooldown==0&&!err2&&!sys_reset_pipe[1];
 always @(posedge sys_clk)
  if(sys_reset_pipe[1])cooldown<=0;
  else if(byte_wr)cooldown<=CIW'(BYTE_INTERVAL-1);
  else if(cooldown!=0)cooldown<=cooldown-1'b1;
 assign drained=closed&&!err2&&!sys_reset_pipe[1];
 always @(posedge sys_clk) begin
  if(sys_reset_pipe[1]) begin
   rp<=0;rg<=0;w1<=0;w2<=0;fin1<=0;fin2<=0;err1<=0;err2<=0;
   byte_count<=0;word_data<=0;have<=0;closed<=0;lane<=0;download<=0;
  end else begin
   w1<=wg;w2<=w1;fin1<=finish;fin2<=fin1;err1<=host_error;err2<=err1;
   if(err2) begin download<=0;have<=0;closed<=1;end
   else if(!closed)begin
    if(!empty&&!have)begin
     word_data<=fifo[rp[AW-1:0]];rp<=rn;rg<=rgn;have<=1;lane<=0;download<=1;
    end
    if(byte_wr)begin
     word_data<=word_data<<8;byte_count<=byte_count+1'b1;lane<=lane+1'b1;
     if(lane==3)have<=0;
    end
    if(fin2&&empty&&!have&&byte_count==BCW'(BYTES))begin download<=0;closed<=1;end
   end
  end
 end
endmodule

// 48kHz I2S: 256 MCLK/sample, 32 bits per channel, one-bit I2S delay.
module arcade_pocket_i2s(input wire mclk,reset,input wire [15:0] pcm,
 output reg lrck=1, output reg dac=0);
 reg [7:0] count=0;
 reg [15:0] sample=0;
 wire [4:0] bitnum=count[6:2];
 always @(negedge mclk)begin
  if(reset)begin count<=0;sample<=0;lrck<=1;dac<=0;end
  else begin
   count<=count+1'b1;
   if(count[1:0]==2'b11)begin
    lrck<=count[7];
    if(count==8'd3)sample<=pcm;
    if(bitnum>=1&&bitnum<=16)dac<=sample[16-bitnum];
    else dac<=0;
   end
  end
 end
endmodule


// Coherent continuously sampled asynchronous mailbox; payload stays fixed until acknowledged.
module arcade_pocket_mailbox #(parameter W=32,parameter [W-1:0] INIT=0)(
 input wire src_clk,dst_clk,reset,input wire [W-1:0] src_data,output reg [W-1:0] dst_data=INIT
);
 reg [W-1:0] held=INIT;reg req=0,ack=0;
 (* async_reg="true" *) reg [1:0] req_sync=0,ack_sync=0;
 reg settle=0;
 (* async_reg="true" *) reg [1:0] sr=2'b11,dr=2'b11;
 always @(posedge src_clk or posedge reset)
  if(reset)sr<=2'b11;else sr<={sr[0],1'b0};
 always @(posedge dst_clk or posedge reset)
  if(reset)dr<=2'b11;else dr<={dr[0],1'b0};
 always @(posedge src_clk) if(sr[1]) begin
  held<=INIT;req<=0;ack_sync<=0;
 end else begin
  ack_sync<={ack_sync[0],ack};
  if(req==ack_sync[1])begin held<=src_data;req<=~req;end
 end
 always @(posedge dst_clk) if(dr[1]) begin
  dst_data<=INIT;ack<=0;req_sync<=0;settle<=0;
 end else begin
  req_sync<={req_sync[0],req};
  if(req_sync[1]!=ack)begin
   if(settle)begin dst_data<=held;ack<=req_sync[1];settle<=0;end
   else settle<=1;
  end else settle<=0;
 end
endmodule

// PLL parameter targets only: legal clock realization must be checked by vendor map and STA.
module arcade_pocket_clocks(input wire refclk,output wire sys,vid,vid90,aud,locked);
 wire [2:0] clocks;wire [0:0] audio_clk;wire sys_locked,aud_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(3),
  .output_clock_frequency0("48.0 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("12.0 MHz"),.phase_shift1("0 ps"),.duty_cycle1(50),
  .output_clock_frequency2("12.0 MHz"),.phase_shift2("20833 ps"),.duty_cycle2(50),
  .pll_type("General"),.pll_subtype("General"))
 sys_pll(.refclk(refclk),.rst(1'b0),.outclk(clocks),.locked(sys_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(1),
  .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .pll_type("General"),.pll_subtype("General"))
 aud_pll(.refclk(refclk),.rst(1'b0),.outclk(audio_clk),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 assign {vid90,vid,sys}=clocks;assign aud=audio_clk[0];assign locked=sys_locked&&aud_locked;
endmodule


module arcade_pocket_board_adapter #(parameter [31:0] EXPECTED_CRC=32'h7b7dc366)(
 input wire host_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,input wire allcomplete,input wire [31:0] pad1,pad2,
 output wire boot_done,setup_done,error,output reg [23:0] video_rgb=0,
 output wire video_rgb_clock,video_rgb_clock_90,output reg video_de=0,output reg video_skip=0,output reg video_hs=0,output reg video_vs=0,
 output wire audio_mclk,audio_lrck,audio_dac
);
 localparam integer ROM_BYTES=266240;
 wire sys_clk,locked;
 arcade_pocket_clocks clocks(host_clk,sys_clk,video_rgb_clock,video_rgb_clock_90,audio_mclk,locked);
 (* async_reg="true" *) reg [1:0] lock_h=0;
 always @(posedge host_clk or negedge locked) if(!locked)lock_h<=0;else lock_h<={lock_h[0],1'b1};
 reg ever_locked=0,lock_fault=0,admitted=0;
 always @(posedge host_clk)begin
  if(lock_h[1])ever_locked<=1;
  if(ever_locked&&!lock_h[1])lock_fault<=1;
  if(slot_ok)admitted<=1;
 end
 assign boot_done=lock_h[1]&&!lock_fault;
 // Only exact written parameters in the current command transaction authorize a slot.
 reg id_fresh=0,size_fresh=0,slot_fresh=0;
 always @(posedge host_clk) if(bridge_wr)begin
  if(bridge_addr==32'hf8000020)id_fresh<=1;
  if(bridge_addr==32'hf8000024)size_fresh<=1;
  if(bridge_addr[31:24]==8'hf8&&bridge_addr[23:16]!=0)begin id_fresh<=0;size_fresh<=0;end
  if(bridge_addr==32'hf8000000&&bridge_data[31:16]==16'h434d)begin
   slot_fresh<=bridge_data[15:0]==16'h0082&&id_fresh&&size_fresh;
   id_fresh<=0;size_fresh<=0;
  end
 end
 assign slot_ack=slot_req;
 assign slot_ok=slot_req&&slot_fresh&&boot_done&&!host_reset_n&&!admitted&&!error&&slot_id==0&&slot_size==ROM_BYTES;
 wire download,rom_wr,drained,load_error;
 wire [26:0] rom_addr;
 wire [7:0] rom_data;
 arcade_pocket_loader #(.BYTES(ROM_BYTES),.AW(4),.BYTE_INTERVAL(1)) loader(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(!locked),.addr(bridge_addr),.data(bridge_data),
  .wr(bridge_wr&&admitted&&!lock_fault),.complete(allcomplete&&admitted),.wait_byte(1'b0),
  .download(download),.byte_wr(rom_wr),.byte_addr(rom_addr),.byte_data(rom_data),.host_error(load_error),.drained(drained));
 // Byte-level CRC, checked only after the exact-length FIFO has drained.
 function automatic [31:0] crc_byte(input [31:0] prior,input [7:0] payload);
  reg [31:0] c;integer k;
  begin c=prior^{24'd0,payload};for(k=0;k<8;k=k+1)c=(c>>1)^(c[0]?32'hedb88320:0);crc_byte=c;end
 endfunction
 reg [31:0] crc=32'hffffffff;
 always @(posedge sys_clk)if(!locked)crc<=32'hffffffff;else if(rom_wr)crc<=crc_byte(crc,rom_data);
 wire crc_good=(~crc==EXPECTED_CRC);
 (* async_reg="true" *) reg [1:0] ready_h=0,crc_bad_h=0;
 always @(posedge host_clk) begin ready_h<={ready_h[0],drained&&crc_good};crc_bad_h<={crc_bad_h[0],drained&&!crc_good};end
 assign error=lock_fault||load_error||crc_bad_h[1];
 assign setup_done=boot_done&&admitted&&ready_h[1]&&!error;
 wire allowed=locked&&host_reset_n&&setup_done;
 (* async_reg="true" *) reg [1:0] run_sync=0;
 always @(posedge sys_clk or negedge allowed) if(!allowed)run_sync<=0;else run_sync<={run_sync[0],1'b1};
 wire reset_game=!run_sync[1];
 wire [31:0] p;
 arcade_pocket_mailbox #(.W(32)) pads(host_clk,sys_clk,!locked,{pad2[15:0],pad1[15:0]},p);
 // The original board interface and game logic are consumed from the unchanged upstream HDL.
 wire [7:0] in0=~{2'b11,p[4],p[5],p[1],p[0],p[2],p[3]};
 wire [7:0] in1=~{2'b11,p[20],p[21],p[17],p[16],p[18],p[19]};
 wire [7:0] in2=~{5'b11111,(p[14]|p[30]),(p[6]|p[31]),p[15]};
 wire [8:0] hp,vp;
 wire pclk,hblank,vblank,hs,vs;
 wire [11:0] raw_rgb,timed_rgb;
 wire [15:0] pcm_raw;
 FPGA_SOLOMON native_board(.MCLK(sys_clk),.RESET(reset_game),.INP0(in0),.INP1(in1),.INP2(in2),
  .DSW0(8'h02),.DSW1(8'h00),.PH(hp),.PV(vp),.PCLK(pclk),.POUT(raw_rgb),.SND(pcm_raw),
  .ROMCL(sys_clk),.ROMAD(rom_addr[19:0]),.ROMDT(rom_data),.ROMEN(rom_wr));
 HVGEN timing(.HPOS(hp),.VPOS(vp),.PCLK(pclk),.iRGB(raw_rgb),.oRGB(timed_rgb),
  .HBLK(hblank),.VBLK(vblank),.HSYN(hs),.VSYN(vs),.HOFFS(9'd0),.VOFFS(9'd0));
 reg prevp=0,prevhs=1,prevvs=1,pix_toggle=0;
 reg [23:0] held_rgb=0;reg held_de=0,held_hs=0,held_vs=0,seen=0;
 always @(posedge sys_clk)begin
  prevp<=pclk;
  if(prevp&&!pclk)begin
   held_rgb<=reset_game?24'd0:{{2{timed_rgb[3:0]}},{2{timed_rgb[7:4]}},{2{timed_rgb[11:8]}}};
   held_de<=!(hblank||vblank)&&(hp<9'd256)&&(vp<9'd224);
   held_hs<=prevhs&&!hs;held_vs<=prevvs&&!vs;
   prevhs<=hs;prevvs<=vs;pix_toggle<=~pix_toggle;
  end
 end
 always @(posedge video_rgb_clock)begin
  video_hs<=0; video_vs<=0;
  if(seen!=pix_toggle)begin
   seen<=pix_toggle;video_rgb<=held_de?held_rgb:0;video_de<=held_de;video_skip<=0;
   video_hs<=held_hs;video_vs<=held_vs;
  end else video_skip<=video_de;
 end
 wire [15:0] pcm;
 arcade_pocket_mailbox #(.W(16)) audio_mail(sys_clk,audio_mclk,!locked,reset_game?16'd0:{1'b0,pcm_raw[15:1]},pcm);
 arcade_pocket_i2s serial_audio(audio_mclk,!locked,pcm,audio_lrck,audio_dac);
endmodule






