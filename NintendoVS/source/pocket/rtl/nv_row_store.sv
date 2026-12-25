// On-chip stand-in for the MiSTer DDR3 row port: index-0 bytes 0x20000-0x2FFFF (CHR ROM), 64-bit rows.
module nv_row_store(
 input wire clk,
 input wire wr,input wire [15:0] wr_addr,input wire [7:0] wr_data,
 input wire row_req,input wire [24:0] row_addr,
 output reg [63:0] row_q,output reg row_rdy
);
 reg [12:0] ra; reg r1;
 always @(posedge clk) begin ra<=row_addr[15:3]; r1<=row_req; row_rdy<=r1; end
 genvar i;
 generate for(i=0;i<8;i=i+1) begin : lane
  (* ramstyle="M10K, no_rw_check" *) reg [7:0] m[0:8191];
  always @(posedge clk) begin
   if(wr && wr_addr[2:0]==i) m[wr_addr[15:3]]<=wr_data;
   row_q[i*8+:8]<=m[ra];
  end
 end endgenerate
endmodule
