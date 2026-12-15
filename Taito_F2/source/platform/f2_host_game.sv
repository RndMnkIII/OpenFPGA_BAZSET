// Host-clock APF command/data adaptation; external stock SPI/mailbox wrapper,
// PLLs, Pocket pin mapping, controller mapping and audio serializer still required.
module f2_host_game(
 input wire host_clk,clk,memclk,reset,host_run,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,
 input wire word_valid,input wire [31:0] word_addr,word_data,input wire allcomplete,
 output reg boot_done,output wire setup_done,host_fault,
 output wire [31:0] received_bytes,stream_crc,
 output wire crc_valid,output wire [7:0] game_mode,
 input wire [9:0] joystick_p1,joystick_p2,joystick_p3,joystick_p4,
 input wire [3:0] start,coin,
 input wire analog_inc,analog_abs,input wire [7:0] analog_p1,analog_p2,
 input wire [7:0] dswa,dswb,input wire dip_override,input wire [1:0] audio_filter_en,
 input wire sync_fix,pause,
 output wire ce_pixel,hsync,hblank,vsync,vblank,
 output wire [7:0] red,green,blue,output wire [15:0] audio_out,
 inout wire [15:0] SDRAM_DQ,output wire [12:0] SDRAM_A,
 output wire SDRAM_DQML,SDRAM_DQMH,output wire [1:0] SDRAM_BA,
 output wire SDRAM_nCS,SDRAM_nWE,SDRAM_nRAS,SDRAM_nCAS,SDRAM_CKE,SDRAM_CLK,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 wire host_reset,sys_reset;
 f2_local_reset host_domain_reset(host_clk,reset,host_reset);
 f2_local_reset sys_domain_reset(clk,reset,sys_reset);
 wire lb,le,bv,br,begin_ready,loaded,load_error,ddr_fault,cdc_host_fault,cdc_sys_fault;
 wire [7:0] bd;
 `include "f2_expected_crc.vh"
 wire crc_ok=valid_stream_crc(game_mode,stream_crc);
 wire crc_error=crc_valid&&!crc_ok;
 wire sys_ok=loaded&&crc_valid&&crc_ok&&!load_error&&!cdc_sys_fault&&!ddr_fault;
 (* async_reg="true" *) reg [1:0] run_sync,boot_sync,setup_sync,error_sync;
 always @(posedge clk)begin
  if(sys_reset)run_sync<=0;else run_sync<={run_sync[0],host_run};
 end
 always @(posedge host_clk)begin
  if(host_reset)begin boot_sync<=0;setup_sync<=0;error_sync<=0;boot_done<=0;end
  else begin
   boot_sync<={boot_sync[0],begin_ready};
   setup_sync<={setup_sync[0],sys_ok};
   error_sync<={error_sync[0],load_error||cdc_sys_fault||ddr_fault||crc_error};
   if(boot_sync[1])boot_done<=1;
  end
 end
 assign host_fault=cdc_host_fault||error_sync[1];
 assign setup_done=setup_sync[1]&&!host_fault;
 f2_apf_word_cdc ingress(
 .host_clk(host_clk),.sys_clk(clk),.reset(reset),
 .slot_req(slot_req),.slot_id(slot_id),.slot_size(slot_size),.slot_ack(slot_ack),.slot_ok(slot_ok),
 .word_valid(word_valid),.word_addr(word_addr),.word_data(word_data),.allcomplete(allcomplete),
 .host_fault(cdc_host_fault),.begin_ready(begin_ready),.byte_ready(br),.load_begin(lb),.load_end(le),
 .byte_valid(bv),.byte_data(bd),.sys_fault(cdc_sys_fault),
 .received_bytes(received_bytes),.stream_crc(stream_crc),.crc_valid(crc_valid));
 f2_pocket_game game(
 .clk(clk),.memclk(memclk),.reset(sys_reset),.game_enable(run_sync[1]&&sys_ok),
 .load_begin(lb),.load_end(le),.byte_valid(bv),.byte_data(bd),
 .begin_ready(begin_ready),.byte_ready(br),.run_ready(loaded),.load_error(load_error),.ddr_fault(ddr_fault),.game_mode(game_mode),
 .joystick_p1(joystick_p1),.joystick_p2(joystick_p2),.joystick_p3(joystick_p3),.joystick_p4(joystick_p4),
 .start(start),.coin(coin),.analog_inc(analog_inc),.analog_abs(analog_abs),.analog_p1(analog_p1),.analog_p2(analog_p2),
 .dswa(dswa),.dswb(dswb),.dip_override(dip_override),.audio_filter_en(audio_filter_en),.sync_fix(sync_fix),.pause(pause),
 .ce_pixel(ce_pixel),.hsync(hsync),.hblank(hblank),.vsync(vsync),.vblank(vblank),
 .red(red),.green(green),.blue(blue),.audio_out(audio_out),
 .SDRAM_DQ(SDRAM_DQ),.SDRAM_A(SDRAM_A),.SDRAM_DQML(SDRAM_DQML),.SDRAM_DQMH(SDRAM_DQMH),
 .SDRAM_BA(SDRAM_BA),.SDRAM_nCS(SDRAM_nCS),.SDRAM_nWE(SDRAM_nWE),.SDRAM_nRAS(SDRAM_nRAS),
 .SDRAM_nCAS(SDRAM_nCAS),.SDRAM_CKE(SDRAM_CKE),.SDRAM_CLK(SDRAM_CLK),
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
endmodule
