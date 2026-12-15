// SPDX-License-Identifier: GPL-3.0-or-later
// Generic immutable-memory read router. One physical transaction outstanding.
// Each consumer retains one 32-bit aligned line; no stale OK on address change.
module rom_read_router #(
 parameter integer CLIENTS=5, AW=20, IW=$clog2(CLIENTS)
)(
 input wire clk,reset,enable,
 input wire [CLIENTS-1:0] cs,
 input wire [CLIENTS*AW-1:0] byte_addr,
 output wire [CLIENTS-1:0] ok,
 output wire [CLIENTS*32-1:0] line_data,
 output reg mem_req, output reg [AW-3:0] mem_word_addr,
 input wire mem_accept,mem_rvalid,input wire [31:0] mem_rdata,
 output wire idle
);
 reg [CLIENTS-1:0] valid;
 reg [AW-3:0] tags[0:CLIENTS-1];
 reg [31:0] lines[0:CLIENTS-1];
 reg [IW-1:0] owner,rr;
 reg waiting;
 wire [CLIENTS-1:0] need;
 genvar g;
 generate for(g=0;g<CLIENTS;g=g+1) begin: clients
  wire [AW-3:0] addr=byte_addr[g*AW+2+:AW-2];
  assign ok[g]=enable&&cs[g]&&valid[g]&&tags[g]==addr;
  assign need[g]=enable&&cs[g]&&!ok[g];
  assign line_data[g*32+:32]=lines[g];
 end endgenerate
 integer k,idx;
 reg found;
 reg [IW-1:0] pick;
 always @* begin
  found=0;pick=0;
  for(k=0;k<CLIENTS;k=k+1)begin
   idx=int'(rr)+k;
   if(idx>=CLIENTS)idx=idx-CLIENTS;
   if(!found&&need[idx])begin found=1;pick=IW'(idx);end
  end
 end
 assign idle=!mem_req&&!waiting;
 always @(posedge clk) begin
  if(reset) begin
   valid<=0;mem_req<=0;waiting<=0;owner<=0;rr<=0;mem_word_addr<=0;
  end else begin
   if(!enable) valid<=0;
   if((waiting||(mem_req&&mem_accept))&&mem_rvalid) begin
    if(enable) begin valid[owner]<=1;tags[owner]<=mem_word_addr;lines[owner]<=mem_rdata;end
    waiting<=0;mem_req<=0;
    if(owner==IW'(CLIENTS-1))rr<=0;else rr<=owner+1'b1;
   end else if(mem_req&&mem_accept)begin mem_req<=0;waiting<=1;end
   else if(idle&&found)begin
    owner<=pick;mem_word_addr<=byte_addr[pick*AW+2+:AW-2];mem_req<=1;
   end
  end
 end
endmodule

