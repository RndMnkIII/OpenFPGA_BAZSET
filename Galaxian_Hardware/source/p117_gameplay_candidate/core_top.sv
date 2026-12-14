// Original P003 application wrapper for the documented Pocket pin contract.
// Unmodified vendor framework is a LOCAL dependency. No game content.
module core_top(
 input wire clk_74a,clk_74b,
 inout wire [7:0] cart_tran_bank2,cart_tran_bank3,cart_tran_bank1,
 output wire cart_tran_bank2_dir,cart_tran_bank3_dir,cart_tran_bank1_dir,
 inout wire [7:4] cart_tran_bank0,output wire cart_tran_bank0_dir,
 inout wire cart_tran_pin30,cart_tran_pin31,
 output wire cart_tran_pin30_dir,cart_tran_pin31_dir,cart_pin30_pwroff_reset,
 input wire port_ir_rx,output wire port_ir_tx,port_ir_rx_disable,
 inout wire port_tran_si,port_tran_so,port_tran_sck,port_tran_sd,
 output wire port_tran_si_dir,port_tran_so_dir,port_tran_sck_dir,port_tran_sd_dir,
 output wire [21:16] cram0_a,cram1_a,
 inout wire [15:0] cram0_dq,cram1_dq,
 input wire cram0_wait,cram1_wait,
 output wire cram0_clk,cram0_adv_n,cram0_cre,cram0_ce0_n,cram0_ce1_n,cram0_oe_n,cram0_we_n,cram0_ub_n,cram0_lb_n,
 output wire cram1_clk,cram1_adv_n,cram1_cre,cram1_ce0_n,cram1_ce1_n,cram1_oe_n,cram1_we_n,cram1_ub_n,cram1_lb_n,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 input wire vblank,dbg_rx,user2,output wire dbg_tx,user1,vpll_feed,
 inout wire aux_sda,output wire aux_scl,
 output wire [23:0] video_rgb,
 output wire video_rgb_clock,video_rgb_clock_90,video_de,video_skip,video_vs,video_hs,
 output wire audio_mclk,input wire audio_adc,output wire audio_dac,audio_lrck,
 output wire bridge_endian_little,input wire [31:0] bridge_addr,
 input wire bridge_rd,bridge_wr,output wire [31:0] bridge_rd_data,input wire [31:0] bridge_wr_data,
 input wire [31:0] cont1_key,cont2_key,cont3_key,cont4_key,cont1_joy,cont2_joy,cont3_joy,cont4_joy,
 input wire [15:0] cont1_trig,cont2_trig,cont3_trig,cont4_trig
);
 // Unused cartridge/link in documented safe template states. No cart power
 // requested by this application. Keep control strobes inactive and data high-Z.
 assign {cart_tran_bank2,cart_tran_bank3,cart_tran_bank1}=24'bz;
 assign {cart_tran_bank2_dir,cart_tran_bank3_dir,cart_tran_bank1_dir}=3'b000;
 assign cart_tran_bank0=4'hf;
 assign cart_tran_bank0_dir=1'b1;
 assign cart_tran_pin30=1'b0;
 assign cart_tran_pin30_dir=1'bz;
 assign cart_pin30_pwroff_reset=1'b0;
 assign cart_tran_pin31=1'bz;
 assign cart_tran_pin31_dir=1'b0;
 assign {port_tran_si,port_tran_so,port_tran_sck,port_tran_sd}=4'bz;
 assign {port_tran_si_dir,port_tran_so_dir,port_tran_sck_dir,port_tran_sd_dir}=4'b0;
 assign port_ir_tx=1'b0;
 assign port_ir_rx_disable=1'b1;
 // All external RAM unused: inactive controls, no clock, no data drive.
 assign {cram0_a,cram1_a}=12'b0;
 assign {cram0_dq,cram1_dq}=32'bz;
 assign {cram0_clk,cram0_cre,cram1_clk,cram1_cre}=4'b0;
 assign {cram0_adv_n,cram0_ce0_n,cram0_ce1_n,cram0_oe_n,cram0_we_n,cram0_ub_n,cram0_lb_n}=7'h7f;
 assign {cram1_adv_n,cram1_ce0_n,cram1_ce1_n,cram1_oe_n,cram1_we_n,cram1_ub_n,cram1_lb_n}=7'h7f;
 assign {dram_a,dram_ba}=15'b0;
 assign dram_dq=16'bz;
 assign dram_dqm=2'b11;
 assign {dram_clk,dram_cke}=2'b0;
 assign {dram_ras_n,dram_cas_n,dram_we_n}=3'b111;
 assign sram_a=17'b0;
 assign sram_dq=16'bz;
 assign {sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n}=4'b1111;
 assign {dbg_tx,user1,aux_sda,aux_scl,vpll_feed}=5'bz;
 wire sys_clk,phase_clk,locked,host_reset,endpoint_wr,endpoint_rd,read_config;
 wire [7:0] board_config;
 wire [31:0] config_read_data,endpoint_data;
 wire endpoint_endian_unused;
 // APF command words use the working Pocket convention (big endian).
 // Only the opaque asset stream is reordered to the existing little-endian
 // byte ingress; command IDs, sizes, addresses and DIP words are unchanged.
 // Use the ENTIRE 0x20 asset aperture, not just its first 64 KiB.
 assign bridge_endian_little=1'b0;
 wire [31:0] endpoint_write_data = bridge_addr[31:24]==8'h20 ?
     {bridge_wr_data[7:0],bridge_wr_data[15:8],bridge_wr_data[23:16],bridge_wr_data[31:24]} : bridge_wr_data;
 bazset_pocket_clock_plan clocks(clk_74a,sys_clk,phase_clk,audio_mclk,locked);
 bazset_reset_release cfg_reset(clk_74a,!locked,host_reset);
 bazset_board_config_reg cfg(clk_74a,host_reset,bridge_wr,bridge_rd,bridge_addr,bridge_wr_data,
   endpoint_wr,endpoint_rd,read_config,config_read_data,board_config);
 // Report BOOTING independently of the game PLL so the host can distinguish
 // a clock-start delay from an unresponsive command bus.
 assign bridge_rd_data=host_reset ? (bridge_addr==32'hf8000000 ? 32'h4f4b0001 :
    bridge_addr==32'hf8000004 ? 32'h00000020 :
    bridge_addr==32'hf8000008 ? 32'h00000040 : 32'd0) :
    read_config?config_read_data:endpoint_data;
 bazset_p005_endpoint endpoint(
   .clk_74a(clk_74a),.sys_clk(sys_clk),.video_phase_clk(phase_clk),.audio_mclk(audio_mclk),.async_reset(1'b0),.clocks_locked(locked),
   .bridge_wr(endpoint_wr),.bridge_rd(endpoint_rd),.bridge_addr(bridge_addr),.bridge_wr_data(endpoint_write_data),.bridge_rd_data(endpoint_data),
   .bridge_endian_little(endpoint_endian_unused),.cont1_key(cont1_key),.cont2_key(cont2_key),.board_config(board_config),.audio_mute(1'b0),
   .video_rgb_clock(video_rgb_clock),.video_rgb_clock_90(video_rgb_clock_90),.video_rgb(video_rgb),
   .video_de(video_de),.video_skip(video_skip),.video_vs(video_vs),.video_hs(video_hs),
   .audio_dac(audio_dac),.audio_lrck(audio_lrck),.audio_debug_bclk(),
   .run_permission(),.pause_active(),.execution_hold(),.bus_error(),.board_failed(),.alignment_fault(),.audio_overrun(),.audio_underflow());
endmodule
