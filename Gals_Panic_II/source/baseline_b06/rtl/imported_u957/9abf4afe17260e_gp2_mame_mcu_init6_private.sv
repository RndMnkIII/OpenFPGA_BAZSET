// U781 MAME galpani2.cpp MCU INIT @main CPU byte 0x640001:
// For 6 bytes: MAIN RAM[0x100010+i] => SUB RAM[0x100000+i]
// Signal CPU2 IRQ7. This is the ONLY known/implemented MCU command here.
// Other MCU NMI1 and NMI2 commands must remain unsupported; do not fake ACK.
module gp2_mame_mcu_init6 #(parameter BAD_REVERSE_COPY=0)(
 input wire clk48,reset,active,rom_loaded,ioctl_download,
 input wire init_write_lsb, // GP2 main CPU actual 0x640001, LDSn qualified externally
 input wire sub_iack7, // only authentic FC7/AS CPU2 interrupt acknowledge
 output reg m_read_req,output reg[15:0]m_read_word_offset,
 input wire m_read_ack,input wire[15:0]m_read_data,
 output reg s_write_req,output reg[15:0]s_write_word_offset,
 output reg[15:0]s_write_data,
 input wire s_write_ack,
 output reg sub_irq7,
 output wire busy,output reg done_pulse,
 output reg[7:0]completed_transactions
);
localparam IDLE=0,MAIN_REQ=1,MAIN_WAIT_LOW=2,SUB_REQ=3,
 SUB_WAIT_LOW=4,RAISE_IRQ=5;
reg[2:0]state=IDLE;
reg[1:0]wordindex=0;
reg[15:0]sample=0;
wire enabled=active&&rom_loaded&&!reset&&!ioctl_download;
assign busy=state!=IDLE;
always @*begin
 m_read_req=state==MAIN_REQ;
 s_write_req=state==SUB_REQ;
 m_read_word_offset=16'h0008+wordindex;
 s_write_word_offset=BAD_REVERSE_COPY ? (16'h0002-wordindex):
   {14'd0,wordindex};
 s_write_data=sample;
end
always @(posedge clk48)begin
 if(!enabled)begin
  state<=IDLE;wordindex<=0;sample<=0;
  sub_irq7<=0;done_pulse<=0;completed_transactions<=0;
 end else begin
  done_pulse<=0;
  if(sub_irq7&&sub_iack7)sub_irq7<=0;
  case(state)
  IDLE:if(init_write_lsb)begin wordindex<=0;state<=MAIN_REQ;end
  MAIN_REQ:if(m_read_ack)begin sample<=m_read_data;state<=MAIN_WAIT_LOW;end
  MAIN_WAIT_LOW:if(!m_read_ack)state<=SUB_REQ;
  SUB_REQ:if(s_write_ack)state<=SUB_WAIT_LOW;
  SUB_WAIT_LOW:if(!s_write_ack)begin
   if(wordindex==2)state<=RAISE_IRQ;
   else begin wordindex<=wordindex+1'b1;state<=MAIN_REQ;end
  end
  RAISE_IRQ:begin
   sub_irq7<=1;done_pulse<=1;
   completed_transactions<=completed_transactions+1'b1;
   state<=IDLE;
  end
  default:state<=IDLE;
  endcase
 end
end
endmodule
