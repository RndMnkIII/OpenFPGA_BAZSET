// SPDX-License-Identifier: GPL-3.0-or-later
// Preserve ordinary controls; arm pauses and service actions only after a
// released observation in a valid, running epoch. Held inputs at boot are inert.
module zt_pocket_pad_p005(
 input wire clk_sys, reset, enable,service_enable,
 input wire [31:0] pad1,pad2,pad3,pad4,
 output wire [15:0] joy0,joy1,joy2,joy3
);
 wire [15:0] raw0,raw1,raw2,raw3;
 zt_pocket_pad_map rawmap(.enable(1'b1),.service_enable(1'b1),.pad1(pad1),.pad2(pad2),.pad3(pad3),.pad4(pad4),.joy0(raw0),.joy1(raw1),.joy2(raw2),.joy3(raw3));
 reg pause_armed=0,credit_armed=0,test_armed=0;
 wire pause_any=raw0[12]||raw1[12]||raw2[12]||raw3[12];
 always @(posedge clk_sys) begin
  if(reset||!enable) begin pause_armed<=0; credit_armed<=0; test_armed<=0; end
  else begin
   if(!pause_any) pause_armed<=1;
   if(!service_enable) begin credit_armed<=0; test_armed<=0; end
   else begin
    if(!raw0[13]) credit_armed<=1;
    if(!raw0[14]) test_armed<=1;
   end
  end
 end
 wire run=enable&&!reset;
 wire [15:0] mask0={1'b1,svc_test,svc_credit,pause_armed,12'hfff};
 wire [15:0] maskn={1'b1,2'b00,pause_armed,12'hfff};
 wire svc_test=service_enable&&test_armed;
 wire svc_credit=service_enable&&credit_armed;
 assign joy0=run?(raw0&mask0):16'b0;
 assign joy1=run?(raw1&maskn):16'b0;
 assign joy2=run?(raw2&maskn):16'b0;
 assign joy3=run?(raw3&maskn):16'b0;
endmodule
