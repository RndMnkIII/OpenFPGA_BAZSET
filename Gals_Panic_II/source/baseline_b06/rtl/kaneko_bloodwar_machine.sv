// Shared donor dependencies (not copied or modified here):
// cpu/kaneko_cpu16_ce.sv, cpu/kaneko_irq.sv, vendor/fx68k/{fx68k,fx68kAlu,uaddrPla}.sv,
// mem/kaneko_bonk_vmem4.sv, mem/kaneko_dp8.sv, video/kaneko_regs16.sv,
// protection/kaneko_toybox_eeprom_dma.sv, io/kaneko_eeprom93c46.sv.
// Local COM and shared MCU RAM retain their original interfaces and arbitration.
// Integration caveat: donor EEPROM DMA command 43 reads
// rtl/protection/bonk_eeprom_default.hex; Blood Warrior defaults need owner resolution.
// fx68k also requires its original microrom.mem and nanorom.mem runtime images.
// Blood Warrior CPU/protection machine, derived from Bonk's Adventure.
// Stand-alone Bonk-compatible device buses; in_extra carries the P2 fourth action.
`timescale 1ns/1ps
`default_nettype none
module kaneko_bloodwar_machine #(parameter integer SDR_AW=25)(
 input wire clk,input wire rst,input wire pause,input wire [9:0] vcnt,input wire [2:0] game_id,
 input wire shared_vmem_ready,
 input wire [15:0] external_shared_wram_q,
 output wire [14:0] family_wram_addr,
 output wire [15:0] family_wram_din,
 output wire family_wram_we_hi,family_wram_we_lo,
 input wire [23:1] shared_cpu_eab,
 input wire [15:0] shared_cpu_wdata,
 input wire shared_cpu_as_n,shared_cpu_uds_n,shared_cpu_lds_n,
 input wire shared_cpu_rw_n,
 input wire [2:0] shared_cpu_fc,
 input wire shared_cpu_phi1,shared_cpu_phi2,
 input wire shared_cpu_paused,
 output wire [15:0] family_cpu_rdata,
 output wire family_cpu_dtack_n,
 output wire [2:0] family_cpu_ipl_n,
 output wire family_cpu_vpa_n,
 output wire family_cpu_blocked_out,
 output wire family_cpu_pause_out,
 // U60 exported native original Family TOYBOX dual-port MCU RAM interface.
 input wire [15:0] shared_mcu_cpu_q,
 input wire [7:0] shared_mcu_byte_q,
 output wire shared_mcu_cpu_en,shared_mcu_cpu_we,
 output wire [1:0] shared_mcu_cpu_be,
 output wire [14:0] shared_mcu_cpu_addr,
 output wire [15:0] shared_mcu_cpu_data,
 output wire shared_mcu_side_en,shared_mcu_side_we,
 output wire [15:0] shared_mcu_side_addr,
 output wire [7:0] shared_mcu_side_data,
 // Memory moves to unified top, so future Tier1, CALC3 and BW002 boards
 // can share the same physical M10K storage instead of nesting inside Family.
 output wire [14:0] vmem_cpu_addr,
 output wire [15:0] vmem_cpu_din,
 output wire vmem_we_vram0, vmem_we_vram1, vmem_we_spr, vmem_we_pal,
 output wire vmem_uds, vmem_lds,
 input wire [15:0] vmem_q_vram0, vmem_q_vram1, vmem_q_spr, vmem_q_pal,
 output wire rom_req,output wire [SDR_AW:1] rom_addr,input wire rom_ack,input wire [63:0] rom_dout,
 input wire [15:0] in_p1,in_p2,in_system,in_extra,input wire [15:0] dsw,
 input wire [7:0] oki0_q,oki1_q,output wire oki0_we,oki1_we,output wire [7:0] oki_din,
 output wire oki_bank0_we,oki_bank1_we,output wire [3:0] oki_bank_data,
 output wire display_enable,output wire [19:0] bus_cycles,output wire unmapped_hit,output wire [23:1] unmapped_addr,
 input wire [9:0] c0_t0_addr,c0_t1_addr,c1_t0_addr,c1_t1_addr,
 input wire [31:0] c0_t0_q,c0_t1_q,c1_t0_q,c1_t1_q,
 input wire [10:0] c0_s0_addr,c0_s1_addr,c1_s0_addr,c1_s1_addr,
 input wire [15:0] c0_s0_q,c0_s1_q,c1_s0_q,c1_s1_q,
 input wire [11:0] video_spr_addr,input wire [15:0] video_spr_q,
 input wire [14:0] video_pal_addr,input wire [15:0] video_pal_q,
 // VIEW2/VU002 register files shared with Tier1 at FPGA top.
 input wire [255:0] v2r0_flat,v2r1_flat,sprreg_flat,
 input wire [15:0] family_reg_r0_q,family_reg_r1_q,family_reg_sr_q,
 output wire family_reg_r0_we,family_reg_r1_we,family_reg_sr_we,
 output wire [3:0] family_reg_addr,
 output wire [15:0] family_reg_din,
 output wire family_reg_uds,family_reg_lds,
 output wire toyrom_req,output wire [15:0] toyrom_addr,input wire toyrom_ready,input wire [7:0] toyrom_data,
 input wire [5:0] backup_addr,input wire [15:0] backup_din,input wire backup_we,
 output wire [15:0] backup_q,output wire backup_dirty,output wire backup_busy,input wire backup_dirty_clr,
 input wire hs_req,input wire [14:0] hs_addr,input wire [7:0] hs_data,
 input wire hs_hi,hs_lo,hs_busy,output wire hs_grant,output wire [15:0] hs_q,
 output wire [2559:0] debug_machine
);
 // CPU48 is now ONE FPGA-top instance shared with future Tier1/CALC3/BW002.
 // Family-only backend drives return-data and DTACK; inactive boards cannot
 // collide because the shared CPU socket masks their /AS and /UDS /LDS.
 // Original standalone .paused(hs_hold) came from kaneko_cpu16_ce;
 // after replacing the CPU with shared u04 this net was accidentally undriven.
 // Restore EXACT donor pause ACK, NOT hs_busy request, to guard same RAM port.
 wire hs_hold=shared_cpu_paused, toybox_cpu_wait;
 wire enPhi1=shared_cpu_phi1,enPhi2=shared_cpu_phi2;
 wire ASn=shared_cpu_as_n,LDSn=shared_cpu_lds_n,
      UDSn=shared_cpu_uds_n,eRWn=shared_cpu_rw_n;
 wire DTACKn;
 wire [15:0] oEdb=shared_cpu_wdata,iEdb;
 wire [23:1] eab=shared_cpu_eab;
 wire [2:0] fc=shared_cpu_fc,ipl_n;
 wire vpa_n,iack;
 assign family_cpu_rdata=iEdb;
 assign family_cpu_dtack_n=DTACKn;
 assign family_cpu_ipl_n=ipl_n;
 assign family_cpu_vpa_n=vpa_n;
 assign family_cpu_blocked_out=cpu_blocked;
 assign family_cpu_pause_out=pause|hs_busy|toybox_cpu_wait;
 kaneko_irq u_irq(.clk(clk),.rst(rst),.calc3_io(1'b0),.vcnt(vcnt),.fc(fc),.as(~ASn),.a_level(eab[3:1]),.ipl_n(ipl_n),.vpa_n(vpa_n),.iack(iack));

 wire v0we,v1we,sprwe,palwe,r0we,r1we,srwe,mcu_cpu_en,mcu_cpu_we,hit_we,coin_we,disp_we;
 wire [14:0] mem_addr,mcu_cpu_addr;wire [15:0] mem_din,reg_din,hit_q;wire [3:0] reg_addr,toy_we;wire [5:0] hit_addr;wire [1:0] mcu_be,toy_be;wire [15:0] toy_data;
 wire [15:0] qv0=vmem_q_vram0,qv1=vmem_q_vram1,qspr=vmem_q_spr,qpal=vmem_q_pal;wire [15:0] qr0=family_reg_r0_q,qr1=family_reg_r1_q,qsr=family_reg_sr_q;
 // Unified U08: M10K RAM owner and bytewise clearing at the FPGA top.
 // All board backends use ONE physical shared VIEW2 / sprite / palette.
 wire cpu_blocked=rst || !shared_vmem_ready;
 assign vmem_cpu_addr=mem_addr;
 assign vmem_cpu_din=mem_din;
 assign vmem_uds=~UDSn;
 assign vmem_lds=~LDSn;
 assign vmem_we_vram0=v0we && shared_vmem_ready;
 assign vmem_we_vram1=v1we && shared_vmem_ready;
 assign vmem_we_spr=sprwe && shared_vmem_ready;
 assign vmem_we_pal=palwe && shared_vmem_ready;
 assign family_reg_r0_we=r0we;
 assign family_reg_r1_we=r1we;
 assign family_reg_sr_we=srwe;
 assign family_reg_addr=reg_addr;
 assign family_reg_din=reg_din;
 assign family_reg_uds=~UDSn;
 assign family_reg_lds=~LDSn;

 wire [191:0] bus_debug;wire [63:0] com_debug;wire [255:0] fe_debug;wire [383:0] eng_debug;
 wire [3:0] bank_data;wire bank0we,bank1we;wire [15:0] display_data;
 kaneko_bloodwar_bus #(.SDR_AW(SDR_AW)) u_bus(.game_id(game_id),.clk(clk),.rst(cpu_blocked),.eab(eab),.ASn(ASn),.LDSn(LDSn),.UDSn(UDSn),.eRWn(eRWn),.oEdb(oEdb),.cpu_space(iack),.iEdb(iEdb),.DTACKn(DTACKn),
  .rom_req(rom_req),.rom_addr(rom_addr),.rom_ack(rom_ack),.rom_dout(rom_dout),
  .hs_req(hs_req),.hs_addr(hs_addr),.hs_data(hs_data),.hs_hi(hs_hi),.hs_lo(hs_lo),.hs_hold(hs_hold),.hs_grant(hs_grant),.hs_q(hs_q),.debug_bus(bus_debug),
  .ext_wram_q(external_shared_wram_q),
  .ext_wram_addr(family_wram_addr),
  .ext_wram_din(family_wram_din),
  .ext_wram_we_hi(family_wram_we_hi),
  .ext_wram_we_lo(family_wram_we_lo),
  .vram0_we(v0we),.vram1_we(v1we),.spr_we(sprwe),.pal_we(palwe),.mem_addr(mem_addr),.mem_din(mem_din),.vram0_q(qv0),.vram1_q(qv1),.spr_q(qspr),.pal_q(qpal),
  .v2r0_we(r0we),.v2r1_we(r1we),.sprreg_we(srwe),.reg_addr(reg_addr),.reg_din(reg_din),.v2r0_q(qr0),.v2r1_q(qr1),.sprreg_q(qsr),
  .mcu_cpu_en(mcu_cpu_en),.mcu_cpu_we(mcu_cpu_we),.mcu_cpu_be(mcu_be),.mcu_cpu_addr(mcu_cpu_addr),.mcu_cpu_q(mcu_q),
  .toy_com_we(toy_we),.toy_com_data(toy_data),.toy_com_be(toy_be),
  .oki0_we(oki0_we),.oki1_we(oki1_we),.oki_din(oki_din),.oki0_q(oki0_q),.oki1_q(oki1_q),.oki_bank0_we(bank0we),.oki_bank1_we(bank1we),.oki_bank_data(bank_data),
  .hit_we(hit_we),.hit_addr(hit_addr),.hit_q(hit_q),.coin_we(coin_we),.display_we(disp_we),.display_data(display_data),
  .in_p1(in_p1),.in_p2(in_p2),.in_system(in_system),.in_extra(in_extra),.unmapped_hit(unmapped_hit),.unmapped_addr(unmapped_addr));
 assign oki_bank0_we=bank0we;assign oki_bank1_we=bank1we;assign oki_bank_data=bank_data;
 // MAME bloodwar_coin_lockout_w: bits 0/1 are physical coin counters and bit 7
 // drives both chute lockouts. Preserve the board output register semantics;
 // do not gate MiSTer coin inputs with the physical lockout output.
 logic [7:0] coin_ctrl; logic [1:0] coin_counter_out; logic coin_lockout_out;
 always_ff @(posedge clk) begin
  if(rst) begin coin_ctrl<=8'h00; coin_counter_out<=2'b00; coin_lockout_out<=1'b0; end
  else if(coin_we) begin
   coin_ctrl <= ~UDSn ? oEdb[15:8] : oEdb[7:0];
   coin_counter_out <= ~UDSn ? oEdb[9:8] : oEdb[1:0];
   coin_lockout_out <= ~UDSn ? oEdb[15] : oEdb[7];
  end
 end
 logic [15:0] disp_word;always_ff @(posedge clk)begin if(rst)disp_word<=16'h0001;else if(disp_we)begin if(~UDSn)disp_word[15:8]<=display_data[15:8];if(~LDSn)disp_word[7:0]<=display_data[7:0];end end assign display_enable=|disp_word;

 logic [15:0] lfsr;always_ff @(posedge clk)if(rst)lfsr<=16'hace1;else lfsr<={lfsr[14:0],lfsr[15]^lfsr[13]^lfsr[12]^lfsr[10]};
 // MAME: Bonk uses HIT type 0; Blood Warrior and both Rally boards use type 1.
 wire [15:0] hit_type0_q,hit_type1_q;
 kaneko_bloodwar_hit_type1 u_hit1(.clk(clk),.rst(rst),.addr(hit_addr),.din(oEdb),
  .we(hit_we&&(game_id!=3'd5)),.uds(~UDSn),.lds(~LDSn),.rnd(lfsr),.dout(hit_type1_q));
 kaneko_hit_type0 u_hit0(.clk(clk),.rst(rst),.addr(hit_addr[3:0]),.din(oEdb),
  .we(hit_we&&(game_id==3'd5)),.uds(~UDSn),.lds(~LDSn),.rnd(lfsr),.dout(hit_type0_q),.watchdog_read());
 assign hit_q=(game_id==3'd5)?hit_type0_q:hit_type1_q;

 reg [31:0] dbg_com_count=0,dbg_retry_count=0,dbg_mcu_reads=0,dbg_mcu_writes=0,dbg_ram_write_bytes=0;
reg [23:0] dbg_retry_addr=0;
reg [31:0] dbg_last_com_cycle=0,dbg_cycles=0;
reg [15:0] dbg_last_com_data=0,dbg_last_ram_write=0;
reg [15:0] dbg_retry_data=0;
wire dbg_retry=(~ASn)&&(~DTACKn)&&eRWn&&({eab,1'b0}==24'h000964);
always @(posedge clk) begin
 if(rst)begin dbg_com_count<=0;dbg_retry_count<=0;dbg_mcu_reads<=0;dbg_mcu_writes<=0;dbg_ram_write_bytes<=0;dbg_last_com_cycle<=0;dbg_last_com_data<=0;dbg_last_ram_write<=0;dbg_retry_addr<=0;dbg_retry_data<=0;dbg_cycles<=0;end
 else begin
  dbg_cycles<=dbg_cycles+1'b1;
  if(com_start)begin dbg_com_count<=dbg_com_count+1'b1;dbg_last_com_cycle<=dbg_cycles;end
  if(|toy_we)dbg_last_com_data<=toy_data;
  if(mcu_cpu_en&&mcu_cpu_we)begin dbg_mcu_writes<=dbg_mcu_writes+1'b1;dbg_last_ram_write<=oEdb;end
  if(mcu_cpu_en&&!mcu_cpu_we)dbg_mcu_reads<=dbg_mcu_reads+1'b1;
  if(mcu_side_en&&mcu_side_we)dbg_ram_write_bytes<=dbg_ram_write_bytes+1'b1;
  if(dbg_retry)begin dbg_retry_count<=dbg_retry_count+1'b1;dbg_retry_addr<={eab,1'b0};dbg_retry_data<=iEdb;end
 end
end

wire com_start;kaneko_toybox_com u_com(.clk(clk),.rst(rst),.we(toy_we),.din(toy_data),.be(toy_be),.start(com_start),.debug_latches(com_debug));
 wire fe_en,fe_we,ee_en,ee_we,fe_busy,fe_done;wire [15:0] fe_addr,ee_addr;wire [7:0] fe_din,ee_din;wire lr,sr,dr;wire [15:0] param_dest;
 kaneko_toybox_bloodwar_frontend u_fe(.game_id(game_id),.clk(clk),.rst(rst),.com_start(com_start),.dsw(dsw),.mcu_en(fe_en),.mcu_we(fe_we),.mcu_addr(fe_addr),.mcu_din(fe_din),.mcu_dout(mcu_byte_q),
  .eeprom_load_req(lr),.eeprom_save_req(sr),.eeprom_default_req(dr),.busy(fe_busy),.done(fe_done),.param_dest(param_dest),
 .rom_req(toyrom_req),.rom_addr(toyrom_addr),.rom_ready(toyrom_ready),.rom_rdata(toyrom_data),.debug_frontend(fe_debug),.debug_engine(eng_debug));
 wire [5:0] bk_addr,int_addr;wire [15:0] bk_q,int_din;wire int_we,ee_busy;
 // On real TOYBOX hardware (as in MAME) the COM write has completed its
 // shared-RAM protection transfer before the CPU reads the response.
 // In the FPGA an SDRAM-backed MCU transfer takes tens of extra clocks;
 // without this CPU-only wait PASS7 can inspect partially written bytes.
 // CPU phase gating freezes at bus idle; MCU and SDRAM clocks continue.
 // Keep the already-booting Bonk ID5 path bit-for-bit free of this wait.
 // The EEPROM loader starts after the frontend completes, leaving a short
 // idle handoff gap. Bridge that gap and allow the last RAM byte to commit.
 reg [3:0] toybox_settle=4'd0;
 always @(posedge clk) begin
  if(rst)toybox_settle<=4'd0;
  else if(com_start||fe_busy||ee_busy)toybox_settle<=4'd15;
  else if(toybox_settle!=0)toybox_settle<=toybox_settle-1'b1;
 end
 assign toybox_cpu_wait=(game_id!=3'd5)&&
   (com_start||fe_busy||ee_busy||(toybox_settle!=0));
 kaneko_toybox_eeprom_dma u_eedma(.clk(clk),.rst(rst),.load_req(lr),.save_req(sr),.default_req(dr),.dest(param_dest),
  .mcu_en(ee_en),.mcu_we(ee_we),.mcu_addr(ee_addr),.mcu_din(ee_din),.mcu_dout(mcu_byte_q),.bk_addr(bk_addr),.bk_q(bk_q),.int_we(int_we),.int_addr(int_addr),.int_din(int_din),.busy(ee_busy),.done());
 wire mcu_side_en=ee_busy?ee_en:fe_en;wire mcu_side_we=ee_busy?ee_we:fe_we;wire [15:0] mcu_side_addr=ee_busy?ee_addr:fe_addr;wire [7:0] mcu_side_din=ee_busy?ee_din:fe_din;
 wire [15:0] mcu_q=shared_mcu_cpu_q;
 wire [7:0] mcu_byte_q=shared_mcu_byte_q;
 assign shared_mcu_cpu_en=mcu_cpu_en;
 assign shared_mcu_cpu_we=mcu_cpu_we;
 assign shared_mcu_cpu_be=mcu_be;
 assign shared_mcu_cpu_addr=mcu_cpu_addr;
 assign shared_mcu_cpu_data=oEdb;
 assign shared_mcu_side_en=mcu_side_en;
 assign shared_mcu_side_we=mcu_side_we;
 assign shared_mcu_side_addr=mcu_side_addr;
 assign shared_mcu_side_data=mcu_side_din;
 // U55: the shared 93C46 owns one 64-word backup RAM write port.
 // TOYBOX 42/43 save/restore has priority over external HPS backup while busy.
 wire [5:0] ee_bk_addr = int_we ? int_addr : (ee_busy ? bk_addr : backup_addr);
 wire [15:0] ee_bk_din = int_we ? int_din : backup_din;
 wire ee_bk_we = int_we | (backup_we & ~ee_busy);
 // TOYBOX command42/43 writes bypass the 93C46 serial programmer; the
 // module's own serial-only dirty bit would otherwise miss these updates.
 // Soft reset must NOT erase a pending high-score/factory-image save.
 wire ee_serial_dirty;
 reg toybox_internal_dirty=1'b0;
 always @(posedge clk) begin
  if(int_we)toybox_internal_dirty<=1'b1;
  else if(backup_dirty_clr)toybox_internal_dirty<=1'b0;
 end
 assign backup_dirty=ee_serial_dirty|toybox_internal_dirty;
 kaneko_eeprom93c46 #(.CLK_HZ(48_000_000)) u_ee(.clk(clk),.rst(rst),.cs(1'b0),.sk(1'b0),.di(1'b0),.do_out(),.bk_addr(ee_bk_addr),.bk_din(ee_bk_din),.bk_we(ee_bk_we),.bk_q(bk_q),
  .dirty(ee_serial_dirty),.dirty_clr(backup_dirty_clr),.dbg_state(),.dbg_busy(),.dbg_wen(),.dbg_cmd(),.dbg_cmd_valid());
 assign backup_q=bk_q;assign backup_busy=ee_busy;

 logic dt_d;logic [19:0] bc;always_ff @(posedge clk)begin dt_d<=~DTACKn;if(rst)bc<=0;else if((~DTACKn)&&!dt_d)bc<=bc+1'b1;end assign bus_cycles=bc;
assign debug_machine[0+:32]={29'd0,game_id};
assign debug_machine[32+:32]={12'd0,bus_cycles};
assign debug_machine[64+:32]={8'd0,eab,1'b0};
assign debug_machine[96+:32]={iEdb,oEdb};
assign debug_machine[128+:32]={16'd0,mcu_q};
assign debug_machine[160+:32]={24'd0,mcu_byte_q};
assign debug_machine[192+:32]={16'd0,param_dest};
assign debug_machine[224+:32]={31'd0,com_start};
assign debug_machine[256+:32]={31'd0,fe_busy};
assign debug_machine[288+:32]={31'd0,fe_done};
assign debug_machine[320+:32]={28'd0,toybox_settle};
assign debug_machine[352+:32]={31'd0,toybox_cpu_wait};
assign debug_machine[384+:32]=dbg_retry_count;
assign debug_machine[416+:32]={8'd0,dbg_retry_addr};
assign debug_machine[448+:32]=bus_debug[0+:32];
assign debug_machine[480+:32]=bus_debug[32+:32];
assign debug_machine[512+:32]=bus_debug[64+:32];
assign debug_machine[544+:32]=bus_debug[96+:32];
assign debug_machine[576+:32]=bus_debug[128+:32];
assign debug_machine[608+:32]=bus_debug[160+:32];
assign debug_machine[640+:32]={8'd0,eab,1'b0};
assign debug_machine[672+:32]={16'd0,iEdb};
assign debug_machine[704+:32]={16'd0,oEdb};
assign debug_machine[736+:32]={24'd0,ASn,UDSn,LDSn,eRWn,DTACKn,fc};
assign debug_machine[768+:32]={31'd0,rom_req};
assign debug_machine[800+:32]={31'd0,rom_ack};
assign debug_machine[832+:32]={28'd0,enPhi1,enPhi2,hs_hold,pause};
assign debug_machine[864+:32]={16'd0,com_debug[0+:16]};
assign debug_machine[896+:32]={16'd0,com_debug[16+:16]};
assign debug_machine[928+:32]={16'd0,com_debug[32+:16]};
assign debug_machine[960+:32]={16'd0,com_debug[48+:16]};
assign debug_machine[992+:32]={24'd0,toy_we,toy_be,com_start,fe_busy};
assign debug_machine[1024+:32]={16'd0,toy_data};
assign debug_machine[1056+:32]={31'd0,com_start};
assign debug_machine[1088+:32]=dbg_com_count;
assign debug_machine[1120+:32]={16'd0,dbg_last_com_data};
assign debug_machine[1152+:32]={27'd0,toy_we,com_start};
assign debug_machine[1184+:32]={28'd0,toybox_settle};
assign debug_machine[1216+:32]=dbg_last_com_cycle;
assign debug_machine[1248+:32]=dbg_retry_count;
assign debug_machine[1280+:32]={16'd0,dbg_retry_data};
assign debug_machine[1312+:32]=fe_debug[0+:32];
assign debug_machine[1344+:32]=fe_debug[32+:32];
assign debug_machine[1376+:32]=fe_debug[64+:32];
assign debug_machine[1408+:32]=fe_debug[96+:32];
assign debug_machine[1440+:32]=fe_debug[128+:32];
assign debug_machine[1472+:32]=fe_debug[160+:32];
assign debug_machine[1504+:32]=fe_debug[192+:32];
assign debug_machine[1536+:32]=fe_debug[224+:32];
assign debug_machine[1568+:32]={27'd0,ee_busy,ee_en,ee_we,lr,sr};
assign debug_machine[1600+:32]={31'd0,ee_busy};
assign debug_machine[1632+:32]={14'd0,ee_addr,ee_en,ee_we};
assign debug_machine[1664+:32]={16'd0,fe_addr};
assign debug_machine[1696+:32]={24'd0,fe_din};
assign debug_machine[1728+:32]={31'd0,fe_done};
assign debug_machine[1760+:32]=eng_debug[0+:32];
assign debug_machine[1792+:32]=eng_debug[32+:32];
assign debug_machine[1824+:32]=eng_debug[64+:32];
assign debug_machine[1856+:32]=eng_debug[96+:32];
assign debug_machine[1888+:32]=eng_debug[128+:32];
assign debug_machine[1920+:32]=eng_debug[160+:32];
assign debug_machine[1952+:32]=eng_debug[192+:32];
assign debug_machine[1984+:32]=eng_debug[224+:32];
assign debug_machine[2016+:32]=eng_debug[256+:32];
assign debug_machine[2048+:32]=eng_debug[288+:32];
assign debug_machine[2080+:32]=eng_debug[320+:32];
assign debug_machine[2112+:32]=eng_debug[352+:32];
assign debug_machine[2144+:32]=dbg_com_count;
assign debug_machine[2176+:32]=dbg_ram_write_bytes;
assign debug_machine[2208+:32]={17'd0,mcu_cpu_addr};
assign debug_machine[2240+:32]={28'd0,mcu_cpu_en,mcu_cpu_we,mcu_be};
assign debug_machine[2272+:32]={16'd0,mcu_q};
assign debug_machine[2304+:32]={16'd0,mcu_side_addr};
assign debug_machine[2336+:32]={22'd0,mcu_side_en,mcu_side_we,mcu_side_din};
assign debug_machine[2368+:32]={24'd0,mcu_byte_q};
assign debug_machine[2400+:32]={24'd0,mcu_side_din};
assign debug_machine[2432+:32]={30'd0,hs_busy,hs_hold};
assign debug_machine[2464+:32]=dbg_mcu_reads;
assign debug_machine[2496+:32]=dbg_mcu_writes;
assign debug_machine[2528+:32]={31'd0,hs_busy};
endmodule
`default_nettype wire
