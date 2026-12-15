// GP2 genuine MAME sub data bus mapping; uses user original merged MRA image.
// Select 0x7c0000.w 0..3, four 8MiB 0x800000-0xffffff CPU data window.
// 32MiB merged BG region starts at physical index0 ROM byte 0x00140000.
// The shared SDRAM physical ROM port9 still needs request arbitration.
module gp2_mame_subdata_32m_banked_addr #(parameter BAD_4M_BANK_STRIDE=0)(
 input wire clk48,reset,active,rom_loaded,ioctl_download,
 input wire[23:1]sub_addr,input wire[6:0]sub_cs,
 input wire sub_as_n,sub_rw_n,sub_uds_n,sub_lds_n,
 input wire[2:0]sub_fc,input wire[15:0]sub_wdata,
 output reg[1:0]bank,
 output reg sub_bank_dtack_n,
 output wire data_read_req,
 output wire[26:0]data_abs_byte_addr,
 output wire[26:0]data_abs_aligned_burst_addr,
 output wire[1:0]data_burst_lane
);
wire enabled=active&&rom_loaded&&!reset&&!ioctl_download;
wire bank_select_write=enabled&&sub_cs[4]&&!sub_as_n&&!sub_rw_n&&
 sub_fc!=3'b111&&(!sub_uds_n||!sub_lds_n);
reg bank_served=0;
assign data_read_req=enabled&&sub_cs[5]&&!sub_as_n&&sub_rw_n&&sub_fc!=3'b111&&
 (!sub_uds_n||!sub_lds_n);
wire[23:0]cpu_addr={sub_addr,1'b0};
wire[26:0]relative={3'b0,cpu_addr}-27'h0800000;
wire[26:0]bank_base=27'h00140000+
 (BAD_4M_BANK_STRIDE? {1'b0,bank,22'd0} : {1'b0,bank,23'd0});
assign data_abs_byte_addr=bank_base+relative;
assign data_abs_aligned_burst_addr={data_abs_byte_addr[26:3],3'b000};
assign data_burst_lane=data_abs_byte_addr[2:1];
initial begin bank=0;sub_bank_dtack_n=1;end
always @(posedge clk48)begin
 if(!enabled)begin bank<=0;bank_served<=0;sub_bank_dtack_n<=1;end
 else if(sub_as_n)begin bank_served<=0;sub_bank_dtack_n<=1;end
 else if(bank_select_write&&!bank_served)begin
  // MAME "data &= mem_mask; membank(...)->set_entry(data & 3);"
  bank<=sub_lds_n?2'b00:sub_wdata[1:0];
  bank_served<=1;sub_bank_dtack_n<=0;
 end
end
endmodule
