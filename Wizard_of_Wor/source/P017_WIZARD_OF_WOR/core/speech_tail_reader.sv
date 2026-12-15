// SPDX-License-Identifier: BSD-3-Clause
// Reads 64 externally loaded 8-byte records from a synchronous 32-bit asset store.
// Each row is low 32 bits followed by upper 16 bits + reserved zeros.
module speech_tail_reader #(
 parameter integer BASE_WORD=8192,
 parameter integer AW=14
)(
 input wire clk,reset,active,
 output wire reading,
 output wire [AW-1:0] index,
 input wire [31:0] word_data,
 input wire word_valid,
 output reg load_en,
 output reg [5:0] load_addr,
 output reg [47:0] load_data,
 output reg done,error
);
 localparam LO_REQ=0,LO_CAP=1,HI_REQ=2,HI_CAP=3,FIN=4;
 reg [2:0] state;
 reg [5:0] row;
 reg [31:0] low_word;
 assign reading=active&&!done&&!error;
 assign index=BASE_WORD+{row,1'b0}+((state==HI_REQ)||(state==HI_CAP));
 always @(posedge clk) begin
  if(reset||!active) begin
   state<=LO_REQ;row<=0;low_word<=0;load_en<=0;
   load_addr<=0;load_data<=0;done<=0;error<=0;
  end else begin
   load_en<=0;
   case(state)
    LO_REQ: state<=LO_CAP;
    LO_CAP: if(word_valid)begin low_word<=word_data;state<=HI_REQ;end
    HI_REQ: state<=HI_CAP;
    HI_CAP: if(word_valid)begin
      if(word_data[31:13]!=0)begin error<=1;state<=FIN;end
      else begin
       load_data<={word_data[15:0],low_word};load_addr<=row;load_en<=1;
       if(row==63)state<=FIN;
       else begin row<=row+1'b1;state<=LO_REQ;end
      end
    end
    FIN: if(!error) done<=1;
    default:begin error<=1;state<=FIN;end
   endcase
  end
 end
endmodule
