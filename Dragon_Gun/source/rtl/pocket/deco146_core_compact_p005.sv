// SPDX-License-Identifier: GPL-3.0-or-later
// Behavior from pinned BSD-3-Clause MAME deco146.cpp, David Haywood and Charles MacDonald.
// Board uses reversed 10-bit external address lines, no magic read XOR.
module deco146_core_compact_p005 #(
 parameter TABLE_FILE="rtl/pocket/deco146_table_compact_p005.hex"
)(
 input wire clk,reset,start,we,
 input wire [14:0] raw_addr,
 input wire [15:0] wdata,
 input wire [1:0] mask,
 input wire [15:0] port_a,port_b,port_c,
 input wire sound_read,
 output reg [7:0] sound_data,
 output reg sound_pending,output wire diag_sound_write,
 output reg [15:0] rdata,
 output reg done,busy
);
 wire [14:0] chip_addr;
 assign chip_addr[14:11]=raw_addr[14:11];
 assign chip_addr[0]=1'b0;
 genvar g;
 generate for(g=1;g<=10;g=g+1)begin:rev
   assign chip_addr[g]=raw_addr[11-g];
 end endgenerate

 reg bank;
 reg [15:0] xor_word,nand_word,latch_data;
 reg [10:0] latch_addr;
 reg latch_valid;
 reg [3:0] regions[0:5];
 reg phase;
 wire [15:0] descriptor;
 wire [8:0] location;
 wire [15:0] result;
 reg [15:0] port_word;
 reg source_is_port;
 wire [15:0] mem_inverted;
 wire [15:0] source_word=source_is_port?port_word:~mem_inverted;
 wire mem_write=!reset&&start&&!busy&&we&&chip_addr[14:11]!=8&&chip_addr[14:11]==regions[0];
 // Stored bits inverted: initialized zero block memory implements blank ffff.
 // Byte banks retain byte-write semantics; reads share the existing phase.
 deco146_work_packed_p005 work_ram(.clk(clk),.mask(mem_write?mask:2'b00),
 .wa({bank,chip_addr[7:1]}),.ra({bank,location[7:1]}),.wd(~wdata),.q(mem_inverted));
 assign diag_sound_write=!reset&&start&&!busy&&we&&chip_addr[14:11]!=8&&chip_addr[14:11]==regions[0]&&chip_addr[7:0]==8'h64;
 wire ce=start && !busy && !we && chip_addr[14:11]==regions[0] && chip_addr[14:11]!=8 && !(latch_valid && latch_addr==chip_addr[10:0]);
 deco146_descriptor_compact_p005 #(.TABLE_FILE(TABLE_FILE)) rom(.clk(clk),.ce(ce),.index(chip_addr[10:1]),.descriptor(descriptor));
 deco146_transform_compact_p005 transform(.descriptor(descriptor),.source_word(source_word),.xor_word(xor_word),.nand_word(nand_word),.location(location),.result(result));
 always @(posedge clk)begin
   done<=0;
   if(reset)begin
     bank<=0;xor_word<=0;nand_word<=0;latch_addr<=0;latch_data<=0;latch_valid<=0;
     sound_data<=0;sound_pending<=0;rdata<=0;busy<=0;phase<=0;
     for(integer j=0;j<6;j=j+1)regions[j]<=0;
   end else begin
     if(sound_read)sound_pending<=0;
     if(busy)begin
       if(!phase)begin
         source_is_port<=location==9'h100||location==9'h101||location==9'h102;
         case(location)
           9'h100:port_word<=port_a;
           9'h101:port_word<=port_b;
           9'h102:port_word<=port_c;
           default:port_word<=0;
         endcase
         phase<=1;
       end else begin
         rdata<=result;done<=1;busy<=0;phase<=0;
         if(location==9'h078)bank<=~bank;
       end
     end else if(start)begin
       if(chip_addr[14:11]==8)begin
         if(we && chip_addr[3:0]>=2 && chip_addr[3:0]<=12)regions[(chip_addr[3:0]-2)>>1]<=wdata[3:0];
         rdata<=0;done<=1;
       end else if(chip_addr[14:11]!=regions[0])begin rdata<=0;done<=1;end
       else if(we)begin
         latch_addr<=chip_addr[10:0];latch_data<=wdata;latch_valid<=1;
         case(chip_addr[7:0])
           8'h2c:begin if(mask[0])xor_word[7:0]<=wdata[7:0];if(mask[1])xor_word[15:8]<=wdata[15:8];end
           8'h36:begin if(mask[0])nand_word[7:0]<=wdata[7:0];if(mask[1])nand_word[15:8]<=wdata[15:8];end
           8'h64:begin sound_data<=wdata[7:0];sound_pending<=1;end
           default:;
         endcase
         done<=1;
       end else if(latch_valid && latch_addr==chip_addr[10:0])begin
         rdata<=latch_data;latch_valid<=0;done<=1;
       end else begin latch_valid<=0;busy<=1;phase<=0;end
     end
   end
 end
endmodule
