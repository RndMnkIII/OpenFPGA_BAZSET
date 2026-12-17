// SPDX-License-Identifier: GPL-3.0-or-later
// Host wiring only: not an implementation of the i750 execution core.
module deco32_i750_host(
 input wire access_rd,access_wr,
 input wire [9:0] byte_offset,
 input wire [31:0] cpu_wdata,
 input wire [3:0] cpu_mask,
 input wire [15:0] host_rdata,
 output wire [7:0] host_reg,
 output wire host_rd,host_wr,
 output wire [15:0] host_wdata,
 output wire [31:0] cpu_rdata
);
 assign host_reg={byte_offset[8:2],byte_offset[9]};
 assign host_rd=access_rd;
 assign host_wr=access_wr && (byte_offset[9]?(|cpu_mask[3:2]):(|cpu_mask[1:0]));
 assign host_wdata=byte_offset[9]?cpu_wdata[31:16]:cpu_wdata[15:0];
 assign cpu_rdata={host_rdata,host_rdata};
endmodule

module deco32_dvi_control(
 input wire clk,reset,wr,
 input wire [31:0] wdata,
 input wire [3:0] mask,
 output reg [31:0] rdata,
 output reg display_reset,
 output reg display_reset_strobe
);
 always @(posedge clk)begin
   display_reset_strobe<=0;
   if(reset)begin rdata<=0;display_reset<=0;end
   else if(wr)begin
     for(integer j=0;j<4;j=j+1)if(mask[j])rdata[j*8+:8]<=wdata[j*8+:8];
     if(mask[0])begin display_reset<=wdata[0];display_reset_strobe<=1;end
   end
 end
endmodule
