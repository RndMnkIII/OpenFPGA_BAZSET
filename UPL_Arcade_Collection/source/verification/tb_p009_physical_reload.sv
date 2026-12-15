`timescale 1ns/1ps
module tb_p009_physical_reload;
 localparam WORDS=565248;
 reg host_clk=0,board_clk=0,load_clk=0,reset_n=0,host_reset_n=0;
 always #6.734 host_clk=~host_clk;
 always #20.833 board_clk=~board_clk;
 always #5.208 load_clk=~load_clk;
 reg slot_req=0,allcomplete=0,bridge_wr=0;
 reg [15:0] slot_id=16,pad1=0,pad2=0;
 reg [7:0] dip1=8'hcf,dip2=8'hff;
 reg [31:0] slot_size=WORDS*4,bridge_addr=0,bridge_data=0;
 wire slot_ack,slot_ok,write_req,write_ready,setup_done,load_error,game_reset,vertical_mode;
 wire [21:0] write_addr,mem_addr;
 wire [31:0] write_data,mem_data;
 wire mem_req,mem_ready,mem_valid,initialized;
 wire [12:0] dram_a;
 wire [1:0] dram_ba,dram_dqm;
 tri [15:0] dram_dq;
 wire dram_cke,dram_ras_n,dram_cas_n,dram_we_n;
 wire pixel_ce,hblank,vblank,hsync,vsync,visible,audio_ce;
 wire [7:0] red,green,blue;
 wire signed [15:0] audio;
 wire [15:0] late_lines,late_frames;
 licensed_upl_robokid_pocket_frontend frontend(.*);
 licensed_upl_pocket_memory_fabric #(.INIT_CYCLES(20),.REFRESH_CYCLES(700)) fabric(
 .board_clk(board_clk),.load_clk(load_clk),.reset_n(reset_n),.read_req(mem_req),.read_ready(mem_ready),.read_addr(mem_addr),
 .read_valid(mem_valid),.read_data(mem_data),.write_req(write_req),.write_ready(write_ready),.write_addr(write_addr),.write_data(write_data),
 .initialized(initialized),.dram_a(dram_a),.dram_ba(dram_ba),.dram_dq(dram_dq),.dram_dqm(dram_dqm),.dram_cke(dram_cke),
 .dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n));
 reg [31:0] words[0:WORDS-1];
 integer i,burst_gap=448,max_fifo=0,write_ack_count=0,frames=0,target=10,pixels=0,reads=0,audio_samples=0;
 longint bcycles=0,read_begin=0,minlat=999,maxlat=0;
 integer main_ce=0,main_wait=0,sound_ce=0,sound_wait=0;
 always @(posedge board_clk)if(!game_reset)begin
   if(frontend.board.board.board.main_cpu_ce)begin
     main_ce++;if(frontend.board.board.board.main_cpu.cpu.u.TState==2&&!frontend.board.main_wait_n)main_wait++;
   end
   if(frontend.board.board.board.sound_cpu.cpu_ce&&!frontend.board.board.board.sound_cpu.cpu_reset)begin
     sound_ce++;if(frontend.board.board.board.sound_cpu.cpu.u.TState==2&&!frontend.board.board.board.sound_cpu.cpu_wait_n)sound_wait++;
   end
 end
 always @(posedge board_clk)begin
   bcycles++;
   if(mem_req&&mem_ready)read_begin=bcycles;
   if(mem_valid)begin if(bcycles-read_begin<minlat)minlat=bcycles-read_begin;if(bcycles-read_begin>maxlat)maxlat=bcycles-read_begin;end
 end
 reg epoch_done=0; reg old_vblank=1; string game="robokid"; integer mode=2;
 function [31:0] swap(input [31:0] w);swap={w[7:0],w[15:8],w[23:16],w[31:24]};endfunction
 always @(posedge host_clk)if(reset_n)begin
  if(load_error)$fatal(1,"ROM ingress error");
  if(frontend.ingress.active&&frontend.ingress.received-frontend.ingress.written/4>max_fifo)max_fifo=frontend.ingress.received-frontend.ingress.written/4;
 end
 always @(posedge load_clk)if(write_ready&&write_req)write_ack_count++;
 always @(negedge board_clk)if(!game_reset&&!epoch_done)begin
  old_vblank<=vblank;
  if(audio_ce)audio_samples++;
  if(mem_valid)begin reads++;if(mem_data!==words[mem_addr[21:2]])$fatal(1,"game ROM word mismatch %h expected %h got %h",mem_addr,words[mem_addr[21:2]],mem_data);end
  if(old_vblank&&!vblank)begin frames++;pixels=0;end
  if(visible&&pixel_ce)pixels++;
  if(!old_vblank&&vblank&&frames>0)begin
   $display("PHYSICAL FRAME %d pixels=%d late=%d/%d mem reads=%d samples=%d",frames,pixels,late_lines,late_frames,reads,audio_samples);
   if(pixels!=49152||late_lines!=0||late_frames!=0)$fatal(1,"physical timing deadline");
   if(frames==target)begin $display("PASS physical board ROM load + real CPUs and video");$display("MEMORY LATENCY min/max board cycles %0d/%0d",minlat,maxlat);$display("PHYSICAL PERF main_ce=%0d main_wait=%0d sound_ce=%0d sound_wait=%0d reads=%0d",main_ce,main_wait,sound_ce,sound_wait,reads);epoch_done=1;end
  end
 end reg [15:0] mem[0:2097151];
 reg [12:0] row[0:3];
 reg [3:0] opened=0;
 reg [15:0] dq=0;
 reg drive=0;
 assign dram_dq=drive?dq:16'hzzzz;
 longint tick=0; integer rd_delay=0,rd_index=0,rd_left=0,wr_index=0,wr_left=0,refreshes=0,active_count=0,pre_count=0,mode_count=0;
 longint last_act[0:3],last_pre[0:3],last_wr[0:3],last_refresh=-100;
 integer k,idx;
 initial for(k=0;k<4;k++)begin last_act[k]=-100;last_pre[k]=-100;last_wr[k]=-100;end
 always @(negedge load_clk)if(reset_n)begin
  tick=tick+1;drive=0;
  if(rd_delay>0)rd_delay=rd_delay-1;
  else if(rd_left>0)begin dq=mem[rd_index];drive=1;rd_index++;rd_left--;end
  if(wr_left>0)begin if(dram_dq===16'hzzzz)$fatal(1,"missing high word");mem[wr_index]=dram_dq;wr_left=0;last_wr[dram_ba]=tick;end
  if({dram_ras_n,dram_cas_n,dram_we_n}!=3'b111&&tick-last_refresh<8)$fatal(1,"tRFC");
  case({dram_ras_n,dram_cas_n,dram_we_n})
   3'b011:begin
    if(opened[dram_ba]||tick-last_pre[dram_ba]<3)$fatal(1,"illegal ACT");
    opened[dram_ba]=1;row[dram_ba]=dram_a;last_act[dram_ba]=tick;active_count++;
   end
   3'b010:begin
    for(k=0;k<4;k++)if(dram_a[10]||k==dram_ba)begin
     if(opened[k]&&(tick-last_act[k]<5||tick-last_wr[k]<3))$fatal(1,"early precharge");
     opened[k]=0;last_pre[k]=tick;
    end
    pre_count++;
   end
   3'b001:begin if(opened!=0)$fatal(1,"refresh with open row");refreshes++;last_refresh=tick;end
   3'b000:begin if(dram_ba==0&&dram_a!=13'h021)$fatal(1,"mode");mode_count++;end
   3'b100,3'b101:begin
    if(!opened[dram_ba]||tick-last_act[dram_ba]<3||dram_a[0])$fatal(1,"bad column");
    idx={row[dram_ba][9:0],dram_ba,dram_a[8:0]};
    if(dram_we_n)begin rd_index=idx;rd_delay=1;rd_left=2;end
    else begin mem[idx]=dram_dq;wr_index=idx+1;wr_left=1;end
   end
   default:;
  endcase
 end
 task load_epoch(input string name,input integer newmode);
 begin
  @(negedge host_clk);host_reset_n=0;wait(game_reset);
  @(negedge host_clk);game=name;mode=newmode;write_ack_count=0;max_fifo=0;frames=0;pixels=0;reads=0;audio_samples=0;main_ce=0;main_wait=0;sound_ce=0;sound_wait=0;old_vblank=1;epoch_done=0;
  $readmemh({"private_sim_roms/",game,"_words.hex"},words);
  slot_size=WORDS*4+4;
  @(negedge host_clk);slot_req=1;wait(slot_ack);@(negedge host_clk);if(!slot_ok)$fatal(1,"reload slot rejected %s",game);slot_req=0;
  if(setup_done||!game_reset)$fatal(1,"stale setup exposed");
  for(i=0;i<WORDS;i++)begin
   @(negedge host_clk);bridge_wr=1;bridge_addr=32'h10000000+i*4;bridge_data=swap(words[i]);
   if(i%64==63)begin @(negedge host_clk);bridge_wr=0;repeat(burst_gap)@(negedge host_clk);end
  end
  @(negedge host_clk);bridge_wr=1;bridge_addr=32'h10000000+WORDS*4;bridge_data=32'h55504c00|mode;
  @(negedge host_clk);bridge_wr=0;allcomplete=1;@(negedge host_clk);allcomplete=0;
  wait(setup_done);if(write_ack_count!=WORDS||load_error||!game_reset)$fatal(1,"completion gate");
  $display("RELOAD ROM PASS %s mode=%d writes=%d FIFO peak=%d",game,mode,write_ack_count,max_fifo);
  host_reset_n=1;wait(!game_reset);if(frontend.mode2!=mode||vertical_mode!=(mode==3))$fatal(1,"wrong mode/orientation");
  wait(epoch_done);$display("RELOAD GAME PASS %s mode=%d frames=%d reads=%d",game,mode,frames,reads);$fflush();
 end endtask
 initial begin
  if($value$plusargs("GAP=%d",burst_gap))begin end
  if($value$plusargs("FRAMES=%d",target))begin end
  #32;reset_n=1;wait(initialized);
  load_epoch("robokid",2);
  load_epoch("ninjakd2c",0);
  load_epoch("omegafs",3);
  load_epoch("mnightj",1);
  load_epoch("arkarea",5);
  load_epoch("robokidj3",2);
  $display("PASS 6 consecutive complete physical SDRAM ROM loads, 5 hot reloads, all mode/orientation changes, no global reset");
  $finish;
 end
 initial begin #(64'd4000000000);$fatal(1,"timeout");end
endmodule






