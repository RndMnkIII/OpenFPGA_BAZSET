// GPL-3.0. CPU-only tile/sprite tail RAM on port 2's SDRAM aperture.
// Ten independent 8192-word pages. Same byte-lane semantics as the
// prior tail controller. No video requests; CPU DTACK waits until completion.
module seta_tail_sdram (
 input wire clk,reset,req,we,uds,lds,
 input wire [16:0] addr,input wire [15:0] wdata,
 output reg [15:0] rdata,output wire busy,
 output wire g_req,output wire [25:0] g_addr,
 input wire g_valid,input wire [63:0] g_data,
 output wire wr_req,output wire [25:0] wr_addr,
 output wire [15:0] wr_data,output wire wr_we16,input wire wr_busy
);
 localparam [25:0] BASE=26'h1f00000;
 localparam IDLE=0,READ=1,WRITE_REQ=2,WRITE_WAIT=3;
 reg [1:0] state=IDLE;
 reg [16:0] q_addr;
 reg [15:0] q_data;
 reg q_uds,q_lds;
 wire [25:0] byte_addr=BASE+{8'd0,q_addr,1'b0};
 assign busy=req || state!=IDLE;
 assign g_req=state==READ;
 assign g_addr={byte_addr[25:3],3'b0};
 assign wr_req=state==WRITE_REQ;
 assign wr_addr=byte_addr|{25'd0,q_uds&&!q_lds};
 assign wr_we16=q_uds&&q_lds;
 assign wr_data=wr_we16?q_data:{8'd0,q_uds?q_data[15:8]:q_data[7:0]};
 always @(posedge clk) begin
  if(reset)begin state<=IDLE;rdata<=0;q_addr<=0;q_data<=0;q_uds<=0;q_lds<=0;end
  else case(state)
   IDLE: if(req)begin
    q_addr<=addr;q_data<=wdata;q_uds<=uds;q_lds<=lds;
    if(!we)state<=READ;
    else if(uds||lds)state<=WRITE_REQ;
   end
   READ: if(g_valid)begin rdata<=g_data[{q_addr[1:0],4'b0}+:16];state<=IDLE;end
   WRITE_REQ: if(wr_busy)state<=WRITE_WAIT;
   WRITE_WAIT: if(!wr_busy)state<=IDLE;
  endcase
 end
endmodule
