// SPDX-License-Identifier: GPL-3.0-only
// TESTONLY U720 GP2 external VRAM map, CPU address -> physical 64MiB SDRAM WORD address.
// Must not be added to production QIP until native CPU/JEDEC/MAME tests pass.
module gp2_video_space_addr (
 input wire is_sub,
 input wire[23:1] cpu_addr,
 input wire[23:0] main_cs,
 input wire[4:0] main_aux_cs,
 input wire[6:0] sub_cs,
 output reg mapped,
 output reg[24:0] sdram_word,
 output reg[3:0] region_id
);

always @* begin
 mapped=1'b0; sdram_word=25'd0;region_id=0;
 if(is_sub && sub_cs[2] && cpu_addr[23:21]==3'h2)begin
  mapped=1'b1;region_id=4'd1;
  sdram_word={5'h18,cpu_addr[20:1]};
 end
 else if(!is_sub && main_cs[6] && cpu_addr[23:18]==6'h10)begin
  mapped=1'b1;region_id=4'd2;
  sdram_word={8'hc8,cpu_addr[17:1]};
 end
 else if(!is_sub && main_cs[9] && cpu_addr[23:18]==6'h14)begin
  mapped=1'b1;region_id=4'd3;
  sdram_word={8'hc9,cpu_addr[17:1]};
 end
 else if(!is_sub && main_cs[5] && cpu_addr[23:15]==9'h71)begin
  mapped=1'b1;region_id=4'd4;
  sdram_word={11'h650,cpu_addr[14:1]};
 end
 else if(!is_sub && main_cs[12] && cpu_addr[23:15]==9'h70)begin
  mapped=1'b1;region_id=4'd5;
  sdram_word={11'h651,cpu_addr[14:1]};
 end
 else if(!is_sub && main_cs[2] && cpu_addr[23:13]==11'h181)begin
  mapped=1'b1;region_id=4'd6;
  sdram_word={13'h1948,cpu_addr[12:1]};
 end
 else if(!is_sub && main_cs[3] && cpu_addr[23:5]==19'h18200)begin
  mapped=1'b1;region_id=4'd7;
  sdram_word={21'h194900,cpu_addr[4:1]};
 end
 else if(!is_sub && main_cs[4] && cpu_addr[23:9]==15'h1880)begin
  mapped=1'b1;region_id=4'd8;
  sdram_word={16'hca48,(9'h10+{1'd0,cpu_addr[8:1]})};
 end
 else if(!is_sub && main_aux_cs[1] && cpu_addr[23:13]==11'h180)begin
  mapped=1'b1;region_id=4'd9;
  sdram_word={11'h652,(14'h1110+{2'd0,cpu_addr[12:1]})};
 end
end
endmodule
