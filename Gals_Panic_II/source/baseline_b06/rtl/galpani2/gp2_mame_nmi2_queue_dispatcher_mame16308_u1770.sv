// MAME galpani2.cpp CPU2 0x780001 NMI2 rising bit0 trigger.
// CPU2 workRAM byte 0x101012 LEN, byte 0x101013+4*n COMMAND,
// word 0x101014+4*n ptr, word 0x100000|ptr image_id.
// NMI2 0x0c only: external U799 794-image lookup + 3 writes/ACK.
// MAME PR16308: unknown nonzero command marks its descriptor FFFF and clears queue.
// Never invent unsupported command data or trigger image decoding; keep telemetry unsupported.
// All word offsets refer to CPU2 0x100000 work RAM and native BIG endian.
// Separate external RAM2 controller must arbitrate with actual CPUs/MCU.
module gp2_mame_nmi2_queue_dispatcher(
 input wire clk,reset,active,game_ready,ioctl_download,
 input wire trigger_write, input wire[7:0]trigger_data,
 output wire read_req,output reg[15:0]read_word_offset,
 input wire read_ack,input wire[15:0]read_data,
 output wire clear_req,output wire[15:0]clear_word_offset,
 output wire[15:0]clear_word_data,output wire[1:0]clear_byte_en,
 input wire clear_ack,
 output wire job_start,output reg[7:0]job_command,
 output reg[15:0]job_descriptor_offset,job_image_id,
 input wire job_done,
 output wire busy,output reg done,output reg unsupported,
 output reg invalid_descriptor,output reg[7:0]jobs_dispatched
);
localparam IDLE=0,READ_LEN=1,WAIT_LEN_ACK_LOW=2,READ_CMD=3,
 WAIT_CMD_ACK_LOW=4,READ_POINTER=5,WAIT_PTR_ACK_LOW=6,
 READ_IMAGE=7,WAIT_IMG_ACK_LOW=8,DISPATCH=9,WAIT_JOB=10,
 NEXT_SLOT=11,CLEAR_LEN=12,WAIT_CLR_ACK_LOW=13,DONE=14,
 REJECT=15;
reg[3:0]state=IDLE;
reg old_nmi2_level=0;
 // M146: one authentic new rising NMI2 edge may arrive while the real
 // physically ACKed MCU job is in flight. Latch ONE pending edge instead
 // of dropping it; no fake queue ACK/descriptor completion is permitted.
 // A 2nd event during existing backlog is not silently marked complete.
 reg pending_nmi2_rise=0;
 wire new_nmi2_rise=trigger_write&&trigger_data[0]&&!old_nmi2_level;
reg[7:0]length=0,byte_slot=0;
reg[15:0]ptr=0;
wire enabled=active&&game_ready&&!reset&&!ioctl_download;
assign read_req=state==READ_LEN||state==READ_CMD||
 state==READ_POINTER||state==READ_IMAGE;
assign clear_req=state==CLEAR_LEN;
assign clear_word_offset=16'h0809;
assign clear_word_data=16'd0;
assign clear_byte_en=2'b10; // only length HIGH byte; preserve command low.
assign job_start=state==DISPATCH;
assign busy=state!=IDLE;
always @*begin
 read_word_offset=16'h0809;
 case(state)
 READ_CMD:read_word_offset=16'h0809+{7'd0,byte_slot[7:1]};
 READ_POINTER:read_word_offset=16'h080a+{7'd0,byte_slot[7:1]};
 READ_IMAGE:read_word_offset=ptr>>1;
 default:read_word_offset=16'h0809;
 endcase
end
always @(posedge clk)begin
 if(!enabled)begin
  state<=IDLE;old_nmi2_level<=0;pending_nmi2_rise<=0;done<=0;unsupported<=0;
  invalid_descriptor<=0;jobs_dispatched<=0;
  byte_slot<=0;length<=0;ptr<=0;
  job_command<=0;job_descriptor_offset<=0;job_image_id<=0;
 end else begin
  done<=0;
  if(trigger_write)old_nmi2_level<=trigger_data[0];
  if(new_nmi2_rise && state!=IDLE)pending_nmi2_rise<=1;
  case(state)
  IDLE:if(new_nmi2_rise||pending_nmi2_rise)begin
   // If a pending NMI2 is serviced alongside a new edge, retain one
   // pending edge. Otherwise clear it and handle exactly one job now.
   pending_nmi2_rise<=new_nmi2_rise&&pending_nmi2_rise;
   unsupported<=0;invalid_descriptor<=0;
   jobs_dispatched<=0;byte_slot<=0;state<=READ_LEN;
  end
  READ_LEN:if(read_ack)begin
   length<=read_data[15:8];state<=WAIT_LEN_ACK_LOW;
  end
  WAIT_LEN_ACK_LOW:if(!read_ack)begin
   if(length==0)state<=DONE;
   else state<=READ_CMD;
  end
  READ_CMD:if(read_ack)begin
   job_command<=read_data[7:0];
   state<=WAIT_CMD_ACK_LOW;
  end
  WAIT_CMD_ACK_LOW:if(!read_ack)begin
   // MAME: zero commands do not set completion flag.
   if(job_command==8'h00)state<=NEXT_SLOT;
   else begin
    if(job_command!=8'h0c)unsupported<=1;
    state<=READ_POINTER;
   end
  end
  READ_POINTER:if(read_ack)begin
   ptr<=read_data;
   job_descriptor_offset<=read_data;
   state<=WAIT_PTR_ACK_LOW;
  end
  WAIT_PTR_ACK_LOW:if(!read_ack)begin
   if(ptr[0])begin invalid_descriptor<=1;state<=REJECT;end
   else if(job_command!=8'h0c)state<=DISPATCH;
   else state<=READ_IMAGE;
  end
  READ_IMAGE:if(read_ack)begin
   job_image_id<=read_data;state<=WAIT_IMG_ACK_LOW;
  end
  WAIT_IMG_ACK_LOW:if(!read_ack)state<=DISPATCH;
  DISPATCH:state<=WAIT_JOB;
  WAIT_JOB:if(job_done)begin
   jobs_dispatched<=jobs_dispatched+1'b1;
   state<=NEXT_SLOT;
  end
  NEXT_SLOT:if(({1'b0,byte_slot}+9'd4)>={1'b0,length})state<=CLEAR_LEN;
  else begin byte_slot<=byte_slot+8'd4;state<=READ_CMD;end
  CLEAR_LEN:if(clear_ack)state<=WAIT_CLR_ACK_LOW;
  WAIT_CLR_ACK_LOW:if(!clear_ack)state<=DONE;
  DONE:begin done<=1;state<=IDLE;end
  REJECT:begin state<=IDLE;end
  default:state<=IDLE;
  endcase
 end
end
endmodule
