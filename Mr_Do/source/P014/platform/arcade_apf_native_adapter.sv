// APF command seam, not yet a physical-pin top or timing-closed project.
// Payload size set by manifest; external PLL clocks must be verified on target.
module arcade_apf_native_adapter #(parameter integer LOAD_BYTES=8, parameter CHECK_CRC=0, parameter [31:0] EXPECTED_CRC=0)(
 input wire host_clk,master_clk,sys_clk,por,clock_locked,host_reset_n,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,allcomplete,
 input wire [31:0] pad1,pad2,input wire menu_active,
 output wire boot_done,setup_done,error,slot_ack,slot_ok,
 output wire [23:0] rgb,output wire de,hs,vs,pixel_clock,
 output wire [15:0] audio,output wire game_reset);
 wire transfer_wr,transfer_complete,run_allowed,loaded,failed;
 wire [15:0] joy1,joy2;
 wire [32:0] pads;
 wire stop_sys;
 arcade_apf_slot_gate #(.BYTES(LOAD_BYTES)) slot_gate(host_clk,por,clock_locked,host_reset_n,slot_req,slot_id,slot_size,bridge_wr,bridge_addr,allcomplete,loaded,failed,boot_done,setup_done,error,slot_ack,slot_ok,transfer_wr,transfer_complete,run_allowed);
 arcade_apf_controller_map controller(pad1,pad2,joy1,joy2);
 arcade_platform_mailbox #(.W(33)) controller_cdc(.src_clk(host_clk),.dst_clk(sys_clk),.reset(por||!clock_locked),.src_data({menu_active,joy2,joy1}),.dst_data(pads));
 arcade_reset_release reset_gate(sys_clk,por||!clock_locked,run_allowed,stop_sys);
 arcade_native_host_shell #(.LOAD_BYTES(LOAD_BYTES),.CHECK_CRC(CHECK_CRC),.EXPECTED_CRC(EXPECTED_CRC)) native_shell(host_clk,master_clk,sys_clk,por||!clock_locked,bridge_addr,bridge_data,transfer_wr,transfer_complete,pads[15:0],pads[31:16],pads[32],stop_sys,rgb,de,hs,vs,pixel_clock,audio,loaded,failed,game_reset);
endmodule

