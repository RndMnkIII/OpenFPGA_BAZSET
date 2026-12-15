// Toybox EEPROM commands 02/42/43.
// 02: EEPROM -> shared RAM (64 words at destination)
// 42: shared RAM -> EEPROM
// 43: restore Bonk factory EEPROM image.
`timescale 1ns/1ps
module kaneko_toybox_eeprom_dma(
 input wire clk,input wire rst,input wire load_req,input wire save_req,input wire default_req,input wire [15:0] dest,
 output logic mcu_en,output logic mcu_we,output logic [15:0] mcu_addr,output logic [7:0] mcu_din,input wire [7:0] mcu_dout,
 output logic [5:0] bk_addr,input wire [15:0] bk_q,output logic int_we,output logic [5:0] int_addr,output logic [15:0] int_din,
 output logic busy,output logic done
);
 logic [15:0] defaults[0:63]; initial $readmemh("rtl/protection/bonk_eeprom_default.hex",defaults);
 typedef enum logic[3:0]{IDLE,LREAD,LHI,LLO,SRE,SWHI,SRDLO,SWEEP,DWRITE,NEXT} st_t;
 st_t st;logic [5:0] idx;logic [7:0] hi;logic [1:0] mode;
 always_comb begin
  mcu_en=0;mcu_we=0;mcu_addr=dest+{9'd0,idx,1'b0};mcu_din=0;
  bk_addr=idx;int_we=0;int_addr=idx;int_din=0;
  case(st)
   LHI:begin mcu_en=1;mcu_we=1;mcu_din=bk_q[15:8];end
   LLO:begin mcu_en=1;mcu_we=1;mcu_addr=dest+{9'd0,idx,1'b0}+1'b1;mcu_din=bk_q[7:0];end
   SRE,SWHI:begin mcu_en=1;mcu_addr=dest+{9'd0,idx,1'b0};end
   SRDLO,SWEEP:begin mcu_en=1;mcu_addr=dest+{9'd0,idx,1'b0}+1'b1;end
   DWRITE:begin int_we=1;int_din=defaults[idx];end
   // Intel altsyncram shared MCU RAM uses the LIVE byte-address parity to
   // mux independent even and odd M10K read ports. Maintain odd selector
   // during NEXT when latching the preceding SWEEP odd-byte response.
   NEXT:if(mode==2'd2)begin
    mcu_addr=dest+{9'd0,idx,1'b0}+1'b1;
    int_we=1;int_din={hi,mcu_dout};
   end
   default:;
  endcase
 end
 always_ff @(posedge clk) begin
  done<=0;
  if(rst)begin st<=IDLE;idx<=0;hi<=0;busy<=0;mode<=0;end else case(st)
   IDLE:begin busy<=0;if(load_req)begin busy<=1;idx<=0;mode<=1;st<=LREAD;end else if(save_req)begin busy<=1;idx<=0;mode<=2;st<=SRE;end else if(default_req)begin busy<=1;idx<=0;mode<=3;st<=DWRITE;end end
   LREAD:st<=LHI; LHI:st<=LLO; LLO:st<=NEXT;
   SRE:st<=SWHI; SWHI:begin hi<=mcu_dout;st<=SRDLO;end SRDLO:st<=SWEEP; SWEEP:st<=NEXT;
   DWRITE:st<=NEXT;
   NEXT:begin
    if(idx==6'd63)begin busy<=0;done<=1;st<=IDLE;end
    else begin idx<=idx+1'b1;if(mode==1)st<=LREAD;else if(mode==2)st<=SRE;else st<=DWRITE;end
   end
   default:st<=IDLE;
  endcase
 end
endmodule
