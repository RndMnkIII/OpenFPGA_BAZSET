// Generic main bus target for the documented arcade-board memory profile.
// Compact ROM and mutable memories are external storage; CPU bus is big endian.
// No memory contents, game logic, or video/audio rendering here.
`ifndef D008_MAIN_CACHE_WORDS
`define D008_MAIN_CACHE_WORDS 8
`endif
// D008 isolated candidate: immutable target-local full-word direct cache.
module arcade_main_target #(parameter integer CACHE_WORDS=`D008_MAIN_CACHE_WORDS, parameter bit HOLD_REQ_PAYLOAD=0, parameter bit LOCAL_WORK_RAM=0)(
 input wire clk,reset,cold_reset,
 input wire req_valid,input wire [23:0] req_addr,input wire req_write,
 input wire [15:0] req_wdata,input wire [1:0] req_be,
 output wire req_ready,output reg reply_valid,output wire [15:0] reply_data,
 input wire [15:0] controls_in,dips_in,coins_in,
 output reg sound_write,output reg [7:0] sound_data,
 output wire ext_valid,input wire ext_ready,output reg [21:0] ext_addr,
 output wire ext_write,output wire [15:0] ext_wdata,output wire [1:0] ext_be,
 input wire ext_reply,input wire [15:0] ext_rdata
);
 wire rom,work_ram,sprite_ram,palette_ram,sound_latch,controls,dips,coins,ignored;
 arcade_bus_decode map(.main_addr(req_addr),.main_write(req_write),.main_lower_byte(req_be[0]),
 .snd_addr(16'd0),.snd_write(1'b0),.main_rom(rom),.work_ram(work_ram),.sprite_ram(sprite_ram),
 .palette_ram(palette_ram),.sound_latch(sound_latch),.controls(controls),.dips(dips),.coins(coins),
 .ignored_write(ignored),.snd_rom(),.snd_ram(),.snd_bank(),.snd_chip(),.snd_latch());
 reg busy;
 localparam integer CACHE_N=CACHE_WORDS>0?CACHE_WORDS:2;
 localparam integer CACHE_IW=$clog2(CACHE_N);
 reg [CACHE_N-1:0] cache_valid;
 // Packed immutable ROM line: 14-bit tag +16-bit word for 8 slots.
 // Common read index and one muxed fill port; validity remains separate FFs.
 reg [32-CACHE_IW:0] cache_entries [0:CACHE_N-1];
 wire [CACHE_IW-1:0] cache_index=req_addr[CACHE_IW:1];
 wire [16-CACHE_IW:0] cache_tag=req_addr[17:CACHE_IW+1];
 wire [32-CACHE_IW:0] cache_entry=cache_entries[cache_index];
 wire cache_hit=CACHE_WORDS!=0&&rom&&cache_valid[cache_index]&&cache_entry[32-CACHE_IW:16]==cache_tag;
 wire local_work=LOCAL_WORK_RAM&&work_ram;
 wire external_access=rom||(work_ram&&!LOCAL_WORK_RAM)||sprite_ram||palette_ram;
 wire work_ready;
 wire [15:0] work_rd;
 reg [15:0] other_data;
 reg local_reply,local_write;
 assign reply_data=local_reply?(local_write?16'd0:work_rd):other_data;
 generate if(LOCAL_WORK_RAM)begin:local_mem
  // Exclusively 68000 work RAM. No video, audio or DMA masters address this region.
  // Cold clear runs during ROM transfer. Game reset preserves physical RAM state.
  (* ramstyle="M10K" *) reg [7:0] hi[0:32767],lo[0:32767];
  reg [14:0] clear_index;
  reg initialized;
  reg [7:0] rh,rl;
  wire [14:0] index=req_addr[15:1];
  wire accept=req_valid&&req_ready&&local_work;
  wire [14:0] ram_addr=initialized?index:clear_index;
  wire write_hi=!cold_reset&&(!initialized||(accept&&req_write&&req_be[1]));
  wire write_lo=!cold_reset&&(!initialized||(accept&&req_write&&req_be[0]));
  always @(posedge clk)begin
   if(write_hi)hi[ram_addr]<=initialized?req_wdata[15:8]:8'd0;
   if(write_lo)lo[ram_addr]<=initialized?req_wdata[7:0]:8'd0;
   if(accept&&!req_write)begin rh<=hi[ram_addr];rl<=lo[ram_addr];end
   if(cold_reset)begin initialized<=0;clear_index<=0;end
   else if(!initialized)begin
    if(clear_index==15'h7fff)initialized<=1;
    else clear_index<=clear_index+1'b1;
   end
  end
  assign work_ready=initialized&&!cold_reset;
  assign work_rd={rh,rl};
 end else begin:no_local_mem
  assign work_ready=1;assign work_rd=16'd0;
 end endgenerate
 // The enclosing cpu_bus_bridge holds req_addr and req_write until reply.
 // Specialize only for that contract; generic callers retain the original capture.
 wire fill_cache;
 wire [CACHE_IW-1:0] fill_index;
 wire [16-CACHE_IW:0] fill_tag;
 generate if(HOLD_REQ_PAYLOAD)begin:held_payload
  assign fill_cache=CACHE_WORDS!=0&&rom;
  assign fill_index=cache_index;
  assign fill_tag=cache_tag;
 end else begin:captured_payload
  reg fill_cache_q;
  reg [CACHE_IW-1:0] fill_index_q;
  reg [16-CACHE_IW:0] fill_tag_q;
  assign fill_cache=fill_cache_q;
  assign fill_index=fill_index_q;
  assign fill_tag=fill_tag_q;
  always @(posedge clk)begin
   if(reset)begin fill_cache_q<=0;fill_index_q<=0;fill_tag_q<=0;end
   else if(busy)begin if(ext_reply)fill_cache_q<=0;end
   else if(req_valid&&req_ready&&!cache_hit&&external_access&&!ext_reply)begin
    fill_cache_q<=CACHE_WORDS!=0&&rom;fill_index_q<=cache_index;fill_tag_q<=cache_tag;
   end
  end
 end endgenerate
 wire target_live=CACHE_WORDS==0||!reset;
 wire fill_delayed=busy&&ext_reply&&fill_cache;
 wire fill_immediate=!busy&&req_valid&&req_ready&&!cache_hit&&external_access&&ext_reply&&CACHE_WORDS!=0&&rom;
 wire cache_we=!reset&&(fill_delayed||fill_immediate);
 wire [CACHE_IW-1:0] cache_windex=busy?fill_index:cache_index;
 wire [16-CACHE_IW:0] cache_wtag=busy?fill_tag:cache_tag;
 always @(posedge clk)if(cache_we)cache_entries[cache_windex]<={cache_wtag,ext_rdata};
 assign req_ready=target_live&&!busy && (!local_work||work_ready) && (!external_access||cache_hit||ext_ready);
 assign ext_valid=req_valid&&target_live&&!busy&&external_access&&!cache_hit;
 assign ext_write=req_write;
 assign ext_wdata=req_wdata;
 // Immutable ROM miss must fetch both bytes even if CPU selected one.
 assign ext_be=CACHE_WORDS!=0&&rom?2'b11:req_be;
 always @* begin
  ext_addr=0;
  if(rom) ext_addr={4'b0,req_addr[17:0]};
  else if(work_ram) ext_addr={5'b10011,req_addr[15],~req_addr[15],req_addr[14:0]};
  else if(sprite_ram) ext_addr={8'h9e,req_addr[13:0]};
  else if(palette_ram) ext_addr={11'h4f8,req_addr[10:0]};
 end
 always @(posedge clk)begin
  if(reset)begin busy<=0;reply_valid<=0;other_data<=0;sound_write<=0;sound_data<=0;
   cache_valid<=0;local_reply<=0;local_write<=0;end
  else begin
   reply_valid<=0;sound_write<=0;local_reply<=0;
   if(cache_we)cache_valid[cache_windex]<=1;
   if(busy)begin
    if(ext_reply)begin busy<=0;other_data<=ext_rdata;reply_valid<=1;
    end
   end else if(req_valid&&req_ready)begin
    if(local_work)begin local_reply<=1;local_write<=req_write;reply_valid<=1;end
    else if(cache_hit)begin other_data<=cache_entry[15:0];reply_valid<=1;end
    else if(external_access)begin
     if(ext_reply)begin other_data<=ext_rdata;reply_valid<=1;
     end else busy<=1;
    end else begin
     if(sound_latch)begin sound_write<=1;sound_data<=req_wdata[7:0];end
     other_data<=controls?controls_in:dips?dips_in:coins?coins_in:16'hffff;
     reply_valid<=1;
    end
   end
  end
 end
endmodule

