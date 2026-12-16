// Pair Love protection history: single complete-word write per RAM per transaction.
// CPU io_req pulses are serialized by maincpu S_MEM2/S_MEM3/S_MEM4/S_DONE.
`default_nettype none
module seta_prot_pairlove (
 input wire clk,req,we,input wire [8:0] addr,input wire [15:0] wdata,
 input wire uds,lds,output wire [15:0] rdata
);
 (* ramstyle="M10K" *) reg [15:0] cur[0:511], old[0:511];
 reg i_req=0,i_we,i_uds,i_lds;
 reg [8:0] i_addr;
 reg [15:0] i_wdata;
 reg s1_req=0,s1_we,s1_uds,s1_lds;
 reg [8:0] s1_addr;
 reg [15:0] s1_wdata,cur_q,old_q;
 always @(posedge clk) begin
  i_req<=req; i_we<=we; i_addr<=addr; i_wdata<=wdata; i_uds<=uds; i_lds<=lds;
  s1_req<=i_req; s1_we<=i_we; s1_addr<=i_addr; s1_wdata<=i_wdata;
  s1_uds<=i_uds; s1_lds<=i_lds;
  // Read only on accepted request. A simultaneous idle read is not CPU-visible.
  if(i_req)begin cur_q<=cur[i_addr]; old_q<=old[i_addr];end
  // Both memories now infer simple dual-port M10K. Commit precedes next bus request.
  if(s1_req) begin
   cur[s1_addr]<=s1_we ? {s1_uds?s1_wdata[15:8]:cur_q[15:8],s1_lds?s1_wdata[7:0]:cur_q[7:0]} : old_q;
   if(s1_we)old[s1_addr]<=cur_q;
  end
 end
 assign rdata=cur_q;
 // synthesis translate_off
 always @(posedge clk) if(req && (i_req || s1_req))
  $fatal(1,"pairlove: overlapping CPU protection transactions");
 // synthesis translate_on
endmodule
`default_nettype wire
