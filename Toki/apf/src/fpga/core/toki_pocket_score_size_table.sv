// P014 APF data-slot table publication. Score slot ID 1 is located by ID,
// never by JSON order. No writes before a complete validated score record.
// APF owns every other slot and the file flush operation.
module toki_pocket_score_size_table(
 input wire clk,enable,input wire [31:0] rd_data,
 output wire [9:0] addr,output wire wr_en,output wire [31:0] wr_data,
 output reg done=0,output reg found=0
);
 localparam IDLE=0,WAIT1=1,WAIT2=2,CHECK_ID=3,WRITE_SIZE=4,FINISHED=5;
 reg [2:0] s=IDLE;reg [4:0] slot=0;
 assign addr={4'd0,slot,s==WRITE_SIZE};
 assign wr_en=enable&&s==WRITE_SIZE;
 assign wr_data=32'd200;
 always @(posedge clk)begin
  if(!enable)begin s<=IDLE;slot<=0;done<=0;found<=0;end
  else case(s)
   IDLE:begin slot<=0;done<=0;found<=0;s<=WAIT1;end
   WAIT1:s<=WAIT2;
   WAIT2:s<=CHECK_ID;
   CHECK_ID:if(rd_data==32'd1)begin found<=1;s<=WRITE_SIZE;end
    else if(slot==31)begin done<=1;s<=FINISHED;end
    else begin slot<=slot+1'b1;s<=WAIT1;end
   WRITE_SIZE:begin done<=1;s<=FINISHED;end
   FINISHED:;
   default:s<=IDLE;
  endcase
 end
endmodule

