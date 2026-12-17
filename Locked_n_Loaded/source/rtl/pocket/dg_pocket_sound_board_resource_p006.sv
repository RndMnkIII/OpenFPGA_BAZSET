// L001 conversion sound domain. Preserve Q205 HuC/JT51 path; four-bank OKI2.
// No simulation file IO or hierarchical runtime probes. A reload is not pause:
// once quiesce is asserted, supervisor must reset before resuming game logic.
module dg_pocket_sound_board_resource_p006(
 input wire clk,cold_reset,game_reset,quiesce,pause,output wire pause_ready,pause_active,
 input wire host_clk,sound_rom_write,input wire [14:0] sound_rom_addr,input wire [15:0] sound_rom_word,
 input wire latch_irq,latch_write,input wire [7:0] latch_data,latch_write_data,output wire latch_ack,
 input wire oki3_command_valid,input wire [7:0] oki3_command,input wire japan,output wire oki3_command_ready,output wire [7:0] oki3_status,
 input wire [6:0] gain_l,gain_r,gain_gun,input wire oki3_to_main,
 output wire fm_v,oki1_v,oki2_v,output wire signed [15:0] fm_l_pcm,fm_r_pcm,oki1_pcm,oki2_pcm,
 output wire audio_req,output wire [1:0] audio_region,output wire [18:0] audio_addr,
 input wire audio_done,audio_fault,input wire [7:0] audio_data,
 output wire audio_idle,sound_fault,output wire sample_valid,output wire signed [15:0] mix_l,mix_r,mix_gun,
 output wire [815:0] diag_sound_page
);
 wire reset;
 wire ready1,ready2,fault1,fault2;wire [31:0] misses1,misses2;
 wire rom_wait_n;
 wire wait_n=rom_wait_n&&(wr_n||((!ok1sel||ready1)&&(!ok2sel||ready2)));
 wire [2:0] sample_req,sample_done,sample_fault;wire [56:0] sample_addr;wire [23:0] sample_data;
 assign fm_v=sample;assign oki1_v=valid1;assign oki2_v=valid2;
 assign fm_l_pcm=left;assign fm_r_pcm=right;assign oki1_pcm=pcm1;assign oki2_pcm=pcm2;
 wire ce_huc,ce_fm,ce_fm2;
 wire huc_pipeline_busy;
 reg pause_latched;
 assign pause_active=pause&&pause_latched&&!reset&&!quiesce;
 always @(posedge clk)begin
 if(reset||quiesce||!pause)pause_latched<=0;
 else if(!ce_huc&&!huc_pipeline_busy&&!ce1&&!ce2&&!oki3_ce&&!valid1&&!valid2&&!oki3_v)pause_latched<=1;
 end
 deco32_sound_ce_pause clocks(.clk(clk),.reset(reset),.pause(pause_active),.ce_huc(ce_huc),.ce_fm(ce_fm),.ce_fm2(ce_fm2));
 wire [2:0] pause_ready_chip;
 wire [20:0] addr;
 wire [7:0] dout;
 wire [7:0] din;
 wire wr_n,rd_n,cpu_ce,ym_irq,ct1,ct2;
 wire [7:0] rom_byte,ram_byte;
 wire romsel=addr<21'h010000;
 wire ramsel=addr>=21'h1f0000&&addr<=21'h1f1fff;
 wire ymsel=addr==21'h110000||addr==21'h110001;
 wire ok1sel=addr==21'h120000||addr==21'h120001;
 wire ok2sel=addr==21'h130000||addr==21'h130001;
 wire latchsel=addr==21'h140000;
 // Locked 'n Loaded US conversion uses the HuC write-only high bank bit.
 wire ok2bank_write=cpu_ce&&!wr_n&&addr==21'h150000;
 wire [1:0] ok2bank;
 wire ym_write=cpu_ce&&!wr_n&&ymsel;
 assign latch_ack=cpu_ce&&!rd_n&&latchsel;
 wire [7:0] ym_status;
 wire [7:0] ok1_status,ok2_status;
 wire signed [15:0] left,right;
 wire sample;
 reg [5:0] busy_ticks=0;
 
 assign din=romsel?rom_byte:ramsel?ram_byte:ymsel?{ym_status[7]||(busy_ticks!=0),ym_status[6:0]}:ok1sel?ok1_status:ok2sel?ok2_status:latchsel?latch_data:8'hff;
 HUC6280_pause cpu(.pause_pipeline_busy(huc_pipeline_busy),.CLK(clk),.CE_IN(ce_huc&&!quiesce),.RST_N(!reset),.WAIT_N(wait_n),.SX(),.A(addr),.DI(din),.DO(dout),.WR_N(wr_n),.RD_N(rd_n),.RDY(1'b1),.NMI_N(1'b1),.IRQ1_N(!latch_irq),.IRQ2_N(ym_irq),.CE(cpu_ce),.CEK_N(),.CE7_N(),.CER_N(),.PRE_RD(),.PRE_WR(),.HSM(),.O(),.K(8'd0),.VDCNUM(1'b0),.AUD_LDATA(),.AUD_RDATA(),.SS_DO(),.SS_DI(298'd0),.SS_WR(1'b0));
 // The real JT51 operator/envelope shift storage requires clock-enable
 // edges while rst is asserted. Local reset is held for the existing
 // 8192-cycle sound work-RAM clear on cold boot/reload. Keep the running
 // CE generator in reset and clock only the YM reset pipeline here.
 reg ym_reset_half=0;
 always @(posedge clk)if(reset)ym_reset_half<=!ym_reset_half;else ym_reset_half<=0;
 wire ym_cen=reset||(ce_fm&&!quiesce);
 wire ym_cen_p1=reset?ym_reset_half:(ce_fm2&&!quiesce);
 jt51 ym(.rst(reset),.clk(clk),.cen(ym_cen),.cen_p1(ym_cen_p1),.cs_n(!ymsel),.wr_n(!ym_write),.a0(addr[0]),.din(dout),.dout(ym_status),.ct1(ct1),.ct2(ct2),.irq_n(ym_irq),.sample(sample),.left(),.right(),.xleft(left),.xright(right),.auto_ss_in(2820'd0),.auto_ss_out(),.auto_ss_wr(1'b0));
 wire ce1,ce2;
 deco32_oki_clock_group oki_clocks(.clk(clk),.reset(reset),.pause(pause_active),.ce_slow(ce1),.ce_fast(ce2));

 wire signed [15:0] pcm1,pcm2;
 wire valid1,valid2;wire [3:0] busy1,busy2;
 dg_pocket_oki_banked_shared_tag_p005 o1(.clk(clk),.reset(reset),.quiesce(quiesce),.pause(pause_active),.pause_ready(pause_ready_chip[0]),.sample_enable(ce1),.command_valid(cpu_ce&&!wr_n&&ok1sel),.command(dout),.command_ready(ready1),.bank(ct1),
 .mem_req(sample_req[0]),.mem_addr(sample_addr[18:0]),.mem_done(sample_done[0]),.mem_fault(sample_fault[0]),.mem_data(sample_data[7:0]),
 .status(ok1_status),.pcm(pcm1),.pcm_valid(valid1),.busy(busy1),.fault(fault1),.deadline_misses(misses1));
 wire ok2_mem_req,ok2_mem_done,ok2_mem_fault;
 wire [19:0] ok2_mem_addr;
 wire [7:0] ok2_mem_data;
 dg_l001_oki2_bank_route ok2bank_route(.clk(clk),.reset(reset),.ct2(ct2),.bank_write(ok2bank_write),.bank_data(dout[0]),.bank(ok2bank),
 .req(ok2_mem_req),.addr(ok2_mem_addr),.lane_req(sample_req[2:1]),.lane_addr(sample_addr[56:19]),
 .lane_done(sample_done[2:1]),.lane_fault(sample_fault[2:1]),.lane_data(sample_data[23:8]),
 .done(ok2_mem_done),.fault(ok2_mem_fault),.data(ok2_mem_data));
 dg_l001_oki2_fourbank o2(.clk(clk),.reset(reset),.quiesce(quiesce),.pause(pause_active),.pause_ready(pause_ready_chip[1]),.sample_enable(ce2),.command_valid(cpu_ce&&!wr_n&&ok2sel),.command(dout),.command_ready(ready2),.bank(ok2bank),
 .mem_req(ok2_mem_req),.mem_addr(ok2_mem_addr),.mem_done(ok2_mem_done),.mem_fault(ok2_mem_fault),.mem_data(ok2_mem_data),
 .status(ok2_status),.pcm(pcm2),.pcm_valid(valid2),.busy(busy2),.fault(fault2),.deadline_misses(misses2));

 dg_pocket_sound_workram_only program_ram(.host_clk(host_clk),.host_write(sound_rom_write),.host_addr(sound_rom_addr),.host_word(sound_rom_word),
 .cpu_clk(clk),.cold_reset(cold_reset),.game_reset(game_reset),.cpu_rom_addr(addr[15:0]),.cpu_ram_addr(addr[12:0]),.cpu_ram_write(cpu_ce&&!wr_n&&ramsel),
 .cpu_wdata(dout),.rom_data(),.ram_data(ram_byte),.local_reset(reset));
 always @(posedge clk)begin
 if(reset)busy_ticks<=0;
 else if(ym_write&&addr[0])busy_ticks<=32;
 else if(ce_fm&&!quiesce&&busy_ticks!=0)busy_ticks<=busy_ticks-1'b1;
 end
 // MAME identifies the conversion's OKI3 sample ROM as unused.
 // Region 3 is reserved for OKI2 banks 2/3; return idle-chip status
 // to any legacy cabinet speaker read and never issue OKI3 ROM reads.
 wire oki3_ce=1'b0,oki3_v=1'b0,oki3_fault=1'b0;
 wire signed [15:0] oki3_pcm=16'sd0;
 assign pause_ready_chip[2]=1'b1;
 assign oki3_command_ready=1'b1;
 assign oki3_status=8'hf0;
 wire arb_idle,mix_overrun;
 wire sample_to_mem,sample_from_mem,sample_mem_fault;
 wire [1:0] sample_mem_region;
 wire [18:0] sample_mem_addr;
 wire [7:0] sample_mem_data;
 wire huc_idle,huc_fault,huc_req,huc_done,huc_mem_fault,shared_idle;
 wire [14:0] huc_addr;
 wire [15:0] huc_data;
 dg_pocket_sound_huc_hot_p006 #(.HELD_FILL_FORWARD(1)) huc_rom(
 .clk(clk),.reset(reset),.flush(1'b0),.host_clk(host_clk),.host_write(sound_rom_write),.host_addr(sound_rom_addr),.host_word(sound_rom_word),.cpu_addr(addr[15:0]),.cpu_rom_read(romsel&&!rd_n),
 .cpu_wait_n(rom_wait_n),.cpu_data(rom_byte),.bus_fault(huc_fault),.idle(huc_idle),
 .mem_req(huc_req),.mem_addr(huc_addr),.mem_done(huc_done),.mem_fault(huc_mem_fault),.mem_data(huc_data));
 deco32_audio_rom_arb arb(.clk(clk),.reset(reset),.req(sample_req),.addr(sample_addr),.done(sample_done),.fault(sample_fault),.data(sample_data),
 .mem_req(sample_to_mem),.mem_region(sample_mem_region),.mem_addr(sample_mem_addr),.mem_done(sample_from_mem),.mem_fault(sample_mem_fault),.mem_data(sample_mem_data),.idle(arb_idle));
 dg_pocket_sound_external_arb_fast_p005 #(.HELD_HUC_CLIENT(1)) shared(.clk(clk),.reset(reset),
 .sample_req(sample_to_mem),.sample_region(sample_mem_region),.sample_addr(sample_mem_addr),.sample_done(sample_from_mem),.sample_fault(sample_mem_fault),.sample_data(sample_mem_data),
 .huc_req(huc_req),.huc_addr(huc_addr),.huc_done(huc_done),.huc_fault(huc_mem_fault),.huc_data(huc_data),
 .mem_req(audio_req),.mem_region(audio_region),.mem_addr(audio_addr),.mem_done(audio_done),.mem_fault(audio_fault),.mem_data(audio_data),.idle(shared_idle));
 assign pause_ready=pause_active&&(&pause_ready_chip)&&arb_idle&&huc_idle&&shared_idle&&!(|sample_req)&&!audio_req&&!cpu_ce;
 assign audio_idle=quiesce&&arb_idle&&huc_idle&&shared_idle&&!(|sample_req)&&!audio_req&&!cpu_ce;
 assign sound_fault=fault1||fault2||oki3_fault||mix_overrun||huc_fault;
 deco32_audio_output_diag mixer(.clk(clk),.reset(reset),.diag_cold_reset(cold_reset),.diag_extra_page(816'b0),.diag_sound_page(diag_sound_page),
 .fm_valid(fm_v),.oki1_valid(oki1_v),.oki2_valid(oki2_v),.oki3_valid(oki3_v),
 .fm_l(fm_l_pcm),.fm_r(fm_r_pcm),.oki1(oki1_pcm),.oki2(oki2_pcm),.oki3(oki3_pcm),
 .gain_l(gain_l),.gain_r(gain_r),.gain_gun(gain_gun),.oki3_to_main(oki3_to_main),
 .sample_valid(sample_valid),.left(mix_l),.right(mix_r),.gun(mix_gun),.overrun(mix_overrun));
endmodule

// L001: 1MiB OKI2 occupies historical audio regions 2 and 3, with
// independent 19-bit bus addresses. The upper bank bit changes exactly
// on an accepted HuC write to 0x150000. JT51 CT2 remains the low bank bit.
module dg_l001_oki2_bank_route(
 input wire clk,reset,ct2,bank_write,bank_data,
 output wire [1:0] bank,
 input wire req,input wire [19:0] addr,
 output wire [1:0] lane_req,output wire [37:0] lane_addr,
 input wire [1:0] lane_done,lane_fault,input wire [15:0] lane_data,
 output wire done,fault,output wire [7:0] data
);
 reg bank_hi;
 always @(posedge clk)begin
  if(reset)bank_hi<=0;
  else if(bank_write)bank_hi<=bank_data;
 end
 assign bank={bank_hi,ct2};
 assign lane_req={req&&addr[19],req&&!addr[19]};
 assign lane_addr={addr[18:0],addr[18:0]};
 assign done=req&&(addr[19]?lane_done[1]:lane_done[0]);
 assign fault=req&&(addr[19]?lane_fault[1]:lane_fault[0]);
 assign data=addr[19]?lane_data[15:8]:lane_data[7:0];
endmodule
