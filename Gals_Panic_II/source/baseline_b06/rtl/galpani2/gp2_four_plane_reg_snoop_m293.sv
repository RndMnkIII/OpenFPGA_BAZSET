// M293 SOURCE ONLY: 4 x original MAME GP2 BG15 register banks.
// Passive 68000 accepted CPU2 writes, 48MHz domain, NO extra DTACK,
// SDRAM writes, game clock or original ROM mutation.
// CPU2 register banks 0x500000+layer*0x40000, [400 scrollX, C00 scrollY,
// C02 enabled, C04 priority, C06 cycling RGB, C10 brightness] original.
// Preserves native 68000 UDS/LDS byte strobes. Held AS acknowledged once.
module gp2_four_plane_reg_snoop_m293(
 input wire clk,reset,active,
 input wire[23:1]sub_word_addr,
 input wire sub_as_n,sub_rw_n,sub_uds_n,sub_lds_n,
 input wire sub_cs_bg15,sub_dtack_n,
 input wire[15:0]sub_data_out,
 output wire[3:0][15:0] scrollx,scrolly,enable_reg,priority_reg,
 output wire[3:0][15:0] cycle_reg,brightness_reg,
 output reg[15:0]observed_reg_writes=0
);
reg[15:0]sx[0:3],sy[0:3],en[0:3],prio[0:3],cycle[0:3],bright[0:3];
genvar g;
generate for(g=0;g<4;g=g+1)begin : m293_original_plane_regs
 assign scrollx[g]=sx[g];
 assign scrolly[g]=sy[g];
 assign enable_reg[g]=en[g];
 assign priority_reg[g]=prio[g];
 assign cycle_reg[g]=cycle[g];
 assign brightness_reg[g]=bright[g];
end endgenerate
function automatic[15:0] merge(input[15:0]oldv,data,input[1:0]be);
reg[15:0] mask;
begin mask={{8{be[1]}},{8{be[0]}}};merge=(oldv & ~mask)|(data & mask);end
endfunction
wire[23:0]addr={sub_word_addr,1'b0};
wire region=addr>=24'h500000 && addr<24'h600000;
wire[23:0]off=addr-24'h500000;
wire[1:0]idx=off[19:18];
wire[17:0]register_offset=off[17:0];
wire[1:0]be={!sub_uds_n,!sub_lds_n};
wire accepted=active&&!reset&&region&&sub_cs_bg15&&
 !sub_as_n&&!sub_rw_n&&!sub_dtack_n&&(|be);
reg seen=0;
integer i;
always @(posedge clk)begin
 if(reset||!active)begin
  seen<=0;observed_reg_writes<=0;
  for(i=0;i<4;i=i+1)begin
   sx[i]<=0;sy[i]<=0;en[i]<=0;prio[i]<=0;cycle[i]<=0;bright[i]<=0;
  end
 end else begin
  if(sub_as_n)seen<=0;
  else if(accepted&&!seen)begin
   seen<=1;
   case(register_offset)
    18'h00400:begin sx[idx]<=merge(sx[idx],sub_data_out,be);observed_reg_writes<=observed_reg_writes+1'b1;end
    18'h00c00:begin sy[idx]<=merge(sy[idx],sub_data_out,be);observed_reg_writes<=observed_reg_writes+1'b1;end
    18'h00c02:begin en[idx]<=merge(en[idx],sub_data_out,be);observed_reg_writes<=observed_reg_writes+1'b1;end
    18'h00c04:begin prio[idx]<=merge(prio[idx],sub_data_out,be);observed_reg_writes<=observed_reg_writes+1'b1;end
    18'h00c06:begin cycle[idx]<=merge(cycle[idx],sub_data_out,be);observed_reg_writes<=observed_reg_writes+1'b1;end
    18'h00c10:begin bright[idx]<=merge(bright[idx],sub_data_out,be);observed_reg_writes<=observed_reg_writes+1'b1;end
    default:begin end
   endcase
  end
 end
end
endmodule
