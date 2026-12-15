// U1848 original MAME0.289 frame699 CPU1 68000 CLR.W RMW: C80000 READ 0000,
 // then WRITE 0000; CC0000 READ 0000, then WRITE 0000. Both phases must ACK.
 // Previous selected RTL only ACKed writes, stalling original CPU near PC 0084CC.
 // Original MAME galpani2.cpp: OKI1 ~data&0xf, OKI2 data&0xf.
// IRQ7, CPU ROM and unknown MMIO are intentionally NOT handled here.
module gp2_mame_dual_oki_bank_ctrl #(parameter BAD_INVERT_OKI2=0)(
 input wire clk48,reset,active,game_ready,ioctl_download,
 input wire[23:0]main_cs,input wire main_as_n,main_rw_n,main_lds_n,
 input wire[2:0]main_fc,input wire[15:0]main_wdata,
 output reg dtack_n,
 output wire[15:0]read_data,
 output reg[3:0]oki1_bank,oki2_bank,
 output wire[20:0]oki1_sample_src_byte,
 output wire[21:0]oki2_bank_byte_base
);
wire enabled=active&&game_ready&&!reset&&!ioctl_download;
wire ok1=main_cs[19],ok2=main_cs[20];
// 68000 CLK 68000 CLR.W MEMORY performs a READ phase before WRITE.
 // Data FC=101 (supervisor), FC=001 (user); never acknowledge IACK/ROM.
 wire data_fc=(main_fc==3'b101 || main_fc==3'b001);
 wire txn=enabled&&!main_as_n&&!main_lds_n&&data_fc&&(ok1||ok2);
 wire write_phase=!main_rw_n;
 // MAME returns 0000 for both bank-register word reads.
 assign read_data=16'h0000;
reg seen=0;
assign oki1_sample_src_byte=21'h040000+{oki1_bank,16'b0};
// Authentic MAME galpani2_oki2_bank_w uses OKIM6295 set_rom_bank()
 // over the complete 0x40000-chip address space. 0x10000 shifts were WRONG.
 // Original U1039 96 bank/byte cases with two known-mutant failures preserved.
 assign oki2_bank_byte_base={oki2_bank,18'b0};
always @(posedge clk48)begin
 if(!enabled)begin
  seen<=0;dtack_n<=1;oki1_bank<=0;oki2_bank<=0;
 end else if(main_as_n)begin seen<=0;dtack_n<=1;end
 else if(txn&&!seen)begin
  seen<=1;dtack_n<=0;
  if(write_phase)begin
   if(ok1)oki1_bank<=~main_wdata[3:0];
   if(ok2)oki2_bank<=BAD_INVERT_OKI2?~main_wdata[3:0]:main_wdata[3:0];
  end
 end
end
endmodule
