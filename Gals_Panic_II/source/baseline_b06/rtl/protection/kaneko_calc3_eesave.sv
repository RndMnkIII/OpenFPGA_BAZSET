// SPDX-License-Identifier: GPL-3.0-only
// CALC3 mode-08 EEPROM save: 64 words from shared MCU RAM back to 93C46.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_eesave(
 input wire clk,input wire reset,input wire pause,input wire start,input wire [15:0] src_base,
 output logic busy,output logic done,
 output logic ram_en,output logic [15:0] ram_addr,input wire [7:0] ram_rdata,
 output logic ee_we,output logic [5:0] ee_addr,output logic [15:0] ee_data
);
 typedef enum logic [2:0] {E_IDLE,E_HREQ,E_HCAP,E_LREQ,E_LCAP,E_WRITE} st_t;
 st_t st; logic [5:0] idx; logic [7:0] hi,lo; logic [15:0] src_base_q;
 always_comb begin
  ram_en=0;ram_addr=0;ee_we=0;ee_addr=idx;ee_data={hi,lo};busy=(st!=E_IDLE);
  if(!pause) case(st)
   E_HREQ,E_HCAP:begin ram_en=1;ram_addr=src_base_q+{9'd0,idx,1'b0};end
   E_LREQ,E_LCAP:begin ram_en=1;ram_addr=src_base_q+{9'd0,idx,1'b0}+1'b1;end
   E_WRITE:ee_we=1;
   default:;
  endcase
 end
 always_ff @(posedge clk) begin
  if(reset)begin st<=E_IDLE;idx<=0;hi<=0;lo<=0;src_base_q<=0;done<=0;end else if(!pause) begin
   done<=0;
   case(st)
   E_IDLE:if(start)begin idx<=0;src_base_q<=src_base;st<=E_HREQ;end
   E_HREQ:st<=E_HCAP;
   E_HCAP:begin hi<=ram_rdata;st<=E_LREQ;end
   E_LREQ:st<=E_LCAP;
   E_LCAP:begin lo<=ram_rdata;st<=E_WRITE;end
   E_WRITE:if(idx==6'd63)begin st<=E_IDLE;done<=1;end else begin idx<=idx+1'b1;st<=E_HREQ;end
   default:st<=E_IDLE;
   endcase
  end
 end
endmodule
`default_nettype wire
