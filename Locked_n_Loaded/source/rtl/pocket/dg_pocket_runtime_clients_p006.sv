// Production runtime client endpoints; all CDCs use cold reset only.
// Clients must stop issuing new work on their local quiesce and drain held requests.
// cpu_idle and gfx_idle are explicit whole-client acknowledgments, not inferred
// from absence of a request at one instant. Audio arbiter lives in CPU domain.
module dg_pocket_runtime_clients_p006 #(parameter HOT_PAGES=8)(
 input wire clk,reset,cpu_clk,cpu_reset,quiesce,game_reset,
 input wire cpu_idle,gfx_idle,gfx_req,
 output wire cpu_quiesce,cpu_game_reset,runtime_quiesced,
 input wire arm_req,arm_ram,arm_write,input wire [20:0] arm_addr,input wire [31:0] arm_wdata,input wire [3:0] arm_mask,
 output wire arm_done,arm_fault,output wire [31:0] arm_data,
 input wire dvi_req,dvi_write,input wire [21:0] dvi_addr,input wire [31:0] dvi_wdata,input wire [3:0] dvi_mask,
 output wire dvi_done,dvi_fault,output wire [31:0] dvi_data,
 input wire audio_req,input wire [1:0] audio_region,input wire [18:0] audio_addr,
 output wire audio_done,audio_fault,output wire [7:0] audio_data,
 output wire ar_req,ar_write,output wire [23:0] ar_addr,output wire [63:0] ar_wdata,output wire [7:0] ar_mask,
 input wire ar_done,ar_fault,input wire [31:0] ar_data32,input wire [63:0] ar_line,
 output wire dv_req,dv_write,output wire [23:0] dv_addr,output wire [63:0] dv_wdata,output wire [7:0] dv_mask,
 input wire dv_done,dv_fault,input wire [31:0] dv_data32,
 output wire au_req,output wire [23:0] au_addr,input wire au_done,au_fault,input wire [7:0] au_data,
 output wire arm_hit_event,arm_miss_event
);
 wire ac_req,ac_ram,ac_write,ac_done,ac_fault;wire [20:0] ac_addr;wire [31:0] ac_wdata;wire [3:0] ac_mask;wire [31:0] ac_data;wire [63:0] dv_data,pair_data;
 wire ar_busy,dv_busy,au_busy,ac_idle,external_idle;
 wire hot_selected,hot_done,hot_idle,hot_clear_done,external_done,external_fault;
 wire [31:0] hot_data,external_data;
 wire external_hit,drain_quiesced;
 (* ASYNC_REG="TRUE" *) reg [1:0] hot_clear_sync;
 always @(posedge clk)if(reset)hot_clear_sync<=0;else hot_clear_sync<={hot_clear_sync[0],hot_clear_done};
 // Existing quiesce ACK is sticky; qualify it independently during the reset/clear epoch.
 assign runtime_quiesced=drain_quiesced&&(!game_reset||hot_clear_sync[1]);
 dg_pocket_arm_hotram_p006 #(.PAGES(HOT_PAGES)) local_ram(.clk(cpu_clk),.cold_reset(cpu_reset),.game_reset(cpu_game_reset),.req(arm_req),.ram(arm_ram),.write(arm_write),.addr(arm_addr),.wdata(arm_wdata),.mask(arm_mask),.selected(hot_selected),.done(hot_done),.idle(hot_idle),.clear_done(hot_clear_done),.data(hot_data));
 assign arm_done=hot_done||external_done;
 assign arm_fault=!hot_done&&external_fault;
 assign arm_data=hot_done?hot_data:external_data;
 assign arm_hit_event=external_hit||hot_done;
 assign ac_idle=external_idle&&hot_idle;
 
 deco32_arm_cache cache(.clk(cpu_clk),.reset(cpu_reset||cpu_game_reset),.req(arm_req&&!hot_selected),.ram(arm_ram),.write(arm_write),.addr(arm_addr),.wdata(arm_wdata),.mask(arm_mask),
 .done(external_done),.fault(external_fault),.data(external_data),.mem_req(ac_req),.mem_ram(ac_ram),.mem_write(ac_write),.mem_addr(ac_addr),.mem_wdata(ac_wdata),.mem_mask(ac_mask),
 .mem_done(ac_done),.mem_fault(ac_fault),.mem_data(ac_data),.flush_req(1'b0),.flush_done(),.idle(external_idle),.hit_event(external_hit),.miss_event(arm_miss_event));
 wire pair_req,pair_write,pair_done,pair_fault;wire [23:0] pair_addr;
 wire [2:0] pair_words;wire [63:0] pair_wdata;wire [7:0] pair_mask;
 deco32_arm_rom_pair rom_pair(.clk(cpu_clk),.reset(cpu_reset||cpu_game_reset),.flush(1'b0),.req(ac_req),.ram(ac_ram),.write(ac_write),.addr(ac_addr),.wdata(ac_wdata),.mask(ac_mask),
 .done(ac_done),.fault(ac_fault),.data(ac_data),.back_req(pair_req),.back_addr(pair_addr),.back_words(pair_words),.back_wdata(pair_wdata),.back_mask(pair_mask),.back_write(pair_write),.back_done(pair_done),.back_fault(pair_fault),.back_data(pair_data));
 deco32_mem_related_2x arm_cdc(.sys_clk(cpu_clk),.sys_reset(cpu_reset),.fast_clk(clk),.fast_reset(reset),
 .sys_req(pair_req),.sys_write(pair_write),.sys_addr(pair_addr),.sys_words(pair_words),.sys_wdata(pair_wdata),.sys_mask(pair_mask),
 .sys_done(pair_done),.sys_fault(pair_fault),.sys_data(pair_data),.sys_busy(ar_busy),
 .fast_req(ar_req),.fast_write(ar_write),.fast_addr(ar_addr),.fast_words(),.fast_wdata(ar_wdata),.fast_mask(ar_mask),
 .fast_done(ar_done),.fast_fault(ar_fault),.fast_data(ar_line));
 deco32_mem_cdc_v2 dvi_cdc(.sys_clk(cpu_clk),.sys_reset(cpu_reset),.fast_clk(clk),.fast_reset(reset),
 .sys_req(dvi_req),.sys_write(dvi_write),.sys_addr({2'b0,dvi_addr}),.sys_words(3'd2),.sys_wdata({32'b0,dvi_wdata}),.sys_mask({4'b0,dvi_mask}),
 .sys_done(dvi_done),.sys_fault(dvi_fault),.sys_data(dv_data),.sys_busy(dv_busy),
 .fast_req(dv_req),.fast_write(dv_write),.fast_addr(dv_addr),.fast_words(),.fast_wdata(dv_wdata),.fast_mask(dv_mask),
 .fast_done(dv_done),.fast_fault(dv_fault),.fast_data({32'b0,dv_data32}));
 assign dvi_data=dv_data[31:0];
 wire [63:0] au_data_hold;
 deco32_mem_cdc_v2 audio_cdc(.sys_clk(cpu_clk),.sys_reset(cpu_reset),.fast_clk(clk),.fast_reset(reset),
 .sys_req(audio_req),.sys_write(1'b0),.sys_addr({3'b0,audio_region,audio_addr}),.sys_words(3'd1),
 .sys_wdata(64'b0),.sys_mask(8'b1),.sys_done(audio_done),.sys_fault(audio_fault),.sys_data(au_data_hold),.sys_busy(au_busy),
 .fast_req(au_req),.fast_write(),.fast_addr(au_addr),.fast_words(),.fast_wdata(),.fast_mask(),
 .fast_done(au_done),.fast_fault(au_fault),.fast_data({56'b0,au_data}));
 assign audio_data=au_data_hold[7:0];
 // Game reset follows the supervisor only after runtime_quiesced. Synchronize
 // into CPU domain; CDC state stays intact across reload.
 (* ASYNC_REG="TRUE" *) reg [1:0] game_reset_sync;
 always @(posedge cpu_clk)if(cpu_reset)game_reset_sync<=2'b11;else game_reset_sync<={game_reset_sync[0],game_reset};
 assign cpu_game_reset=game_reset_sync[1];
 deco32_quiesce_bridge_v2 drain(.sys_clk(clk),.sys_reset(reset),.cpu_clk(cpu_clk),.cpu_reset(cpu_reset),
 .quiesce(quiesce),.cpu_drained(cpu_idle&&!arm_req&&!dvi_req&&!audio_req&&ac_idle&&!ar_busy&&!dv_busy&&!au_busy),
 .gfx_drained(gfx_idle&&!gfx_req&&!ar_req&&!dv_req&&!au_req),
 .cpu_quiesce(cpu_quiesce),.runtime_quiesced(drain_quiesced));
endmodule

