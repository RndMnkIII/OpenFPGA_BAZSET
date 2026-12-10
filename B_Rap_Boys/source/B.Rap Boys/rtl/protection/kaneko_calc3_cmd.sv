// SPDX-License-Identifier: GPL-3.0-only
// CALC3 command parser: four-strobe arm, 00FF init, N-transfer descriptor emission.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_cmd(
 input wire clk,input wire reset,input wire [3:0] com_strobe,input wire run_tick,
 input wire [15:0] mcu_crc,input wire [7:0] dsw_data,
 output wire eeprom_rd_en,output wire [5:0] eeprom_rd_addr,input wire [15:0] eeprom_rd_data,
 output logic ram_en,output logic ram_we,output logic [15:0] ram_addr,
 output logic [7:0] ram_wdata,input wire [7:0] ram_rdata,input wire ram_ready,
 output logic init_done,
 output logic [15:0] dsw_addr,eeprom_addr,command_offset,poll_addr,checksum_addr,
 output logic [31:0] write_addr,
 output logic transfer_valid,input wire transfer_ready,
 output logic [7:0] transfer_table,transfer_unk,
 output logic [15:0] transfer_addr
);
 typedef enum logic [4:0] {IDLE,WR_DSW,RD_CMD_H,RD_CMD_L,CLR_H,CLR_L,
   RD_PARAM_H,RD_PARAM_L,WR_CRC_H,WR_CRC_L,EE_WAIT,EE_H,EE_L,
   X_P1_H,X_P1_L,X_P2_H,X_P2_L,X_WAIT,DONE} state_t;
 state_t state; logic [3:0] armed; logic [15:0] tmp_word;
 logic [2:0] param_index; logic [15:0] active_cmd_offset;
 logic [15:0] command_word; logic [15:0] x_param1;
 logic [15:0] x_index,x_total; logic finishing_init; logic [5:0] ee_idx;
 assign eeprom_rd_en=(state==EE_WAIT)||(state==EE_H)||(state==EE_L);
 assign eeprom_rd_addr=ee_idx;

 task automatic latch_param(input [2:0] n,input [15:0] v);
  begin case(n)
   1:dsw_addr<=v; 2:eeprom_addr<=v; 3:command_offset<=v; 4:poll_addr<=v;
   5:checksum_addr<=v; 6:write_addr[31:16]<=v; 7:write_addr[15:0]<=v;
   default:; endcase end
 endtask
 function automatic [15:0] xbase(input [15:0] idx);
   xbase=active_cmd_offset+16'd2+(idx<<2);
 endfunction
 always_comb begin
  ram_en=0;ram_we=0;ram_addr=0;ram_wdata=0;
  case(state)
   WR_DSW:begin ram_en=1;ram_we=1;ram_addr=dsw_addr;ram_wdata=dsw_data;end
   RD_CMD_H:begin ram_en=1;ram_addr=active_cmd_offset;end
   RD_CMD_L:begin ram_en=1;ram_addr=active_cmd_offset+1;end
   CLR_H:begin ram_en=1;ram_we=1;ram_addr=active_cmd_offset;end
   CLR_L:begin ram_en=1;ram_we=1;ram_addr=active_cmd_offset+1;end
   RD_PARAM_H:begin ram_en=1;ram_addr={12'h0,param_index,1'b0};end
   RD_PARAM_L:begin ram_en=1;ram_addr={12'h0,param_index,1'b0}+1;end
   WR_CRC_H:begin ram_en=1;ram_we=1;ram_addr=checksum_addr;ram_wdata=mcu_crc[15:8];end
   WR_CRC_L:begin ram_en=1;ram_we=1;ram_addr=checksum_addr+1;ram_wdata=mcu_crc[7:0];end
   EE_H:begin ram_en=1;ram_we=1;ram_addr=eeprom_addr+{9'd0,ee_idx,1'b0};ram_wdata=eeprom_rd_data[15:8];end
   EE_L:begin ram_en=1;ram_we=1;ram_addr=eeprom_addr+{9'd0,ee_idx,1'b0}+1'b1;ram_wdata=eeprom_rd_data[7:0];end
   X_P1_H:begin ram_en=1;ram_addr=xbase(x_index);end
   X_P1_L:begin ram_en=1;ram_addr=xbase(x_index)+1;end
   X_P2_H:begin ram_en=1;ram_addr=xbase(x_index)+2;end
   X_P2_L:begin ram_en=1;ram_addr=xbase(x_index)+3;end
   default:;
  endcase
 end
 always_ff @(posedge clk) begin
  if(reset) begin
   state<=IDLE;armed<=0;active_cmd_offset<=0;command_offset<=0;init_done<=0;
   dsw_addr<=0;eeprom_addr<=0;poll_addr<=0;checksum_addr<=0;write_addr<=0;
   tmp_word<=0;param_index<=1;command_word<=0;x_param1<=0;x_index<=0;x_total<=0;
   transfer_valid<=0;transfer_table<=0;transfer_unk<=0;transfer_addr<=0;finishing_init<=0;ee_idx<=0;
  end else begin
   armed<=armed|com_strobe;
   case(state)
    IDLE:if(run_tick&&((armed|com_strobe)==4'hf))begin active_cmd_offset<=command_offset;state<=(dsw_addr!=0)?WR_DSW:RD_CMD_H;end
    WR_DSW:if(ram_ready)state<=RD_CMD_H;
    RD_CMD_H:if(ram_ready)begin tmp_word[15:8]<=ram_rdata;state<=RD_CMD_L;end
    RD_CMD_L:if(ram_ready)begin
     command_word<={tmp_word[15:8],ram_rdata};
     if({tmp_word[15:8],ram_rdata}==0) state<=DONE;
     else if({tmp_word[15:8],ram_rdata}==16'h00ff) begin
      finishing_init<=1;param_index<=1;state<=RD_PARAM_H;
     end else begin
      finishing_init<=0;x_total<={tmp_word[15:8],ram_rdata};x_index<=0;state<=X_P1_H;
     end
    end
    // Completion is exposed to the 68000 only after every side effect is done.
    CLR_H:if(ram_ready)state<=CLR_L;
    CLR_L:if(ram_ready)begin
     if(finishing_init) init_done<=1;
     state<=DONE;
    end
    RD_PARAM_H:if(ram_ready)begin tmp_word[15:8]<=ram_rdata;state<=RD_PARAM_L;end
    RD_PARAM_L:if(ram_ready)begin
     latch_param(param_index,{tmp_word[15:8],ram_rdata});
     if(param_index==7) state<=WR_CRC_H;
     else begin param_index<=param_index+1'b1;state<=RD_PARAM_H;end
    end
    WR_CRC_H:if(ram_ready) state<=WR_CRC_L;
    WR_CRC_L:if(ram_ready) begin ee_idx<=0;state<=EE_WAIT;end
    EE_WAIT:state<=EE_H;
    EE_H:if(ram_ready) state<=EE_L;
    EE_L:if(ram_ready) begin
     if(ee_idx==6'd63) state<=CLR_H;
     else begin ee_idx<=ee_idx+1'b1;state<=EE_WAIT;end
    end
    X_P1_H:if(ram_ready)begin tmp_word[15:8]<=ram_rdata;state<=X_P1_L;end
    X_P1_L:if(ram_ready)begin x_param1<={tmp_word[15:8],ram_rdata};state<=X_P2_H;end
    X_P2_H:if(ram_ready)begin tmp_word[15:8]<=ram_rdata;state<=X_P2_L;end
    X_P2_L:if(ram_ready)begin
     transfer_table<=x_param1[15:8];transfer_unk<=x_param1[7:0];
     transfer_addr<={tmp_word[15:8],ram_rdata};transfer_valid<=1;state<=X_WAIT;
    end
    X_WAIT:if(transfer_valid&&transfer_ready)begin
     transfer_valid<=0;
     if(x_index+1>=x_total)state<=CLR_H;
     else begin x_index<=x_index+1'b1;state<=X_P1_H;end
    end
    DONE:begin active_cmd_offset<=command_offset;state<=IDLE;end
    default:state<=IDLE;
   endcase
  end
 end
endmodule
`default_nettype wire
