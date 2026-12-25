// Pocket APF controller and settings snapshot crossing.
// Raw key format: Analogue Bus Communication/PAD [31:28] type, [15:0] buttons.
// Input domains must submit coherent snapshots with valid held until ready.
// Both cold resets assert together; use locally synchronized release and
// do not assert CPU mailbox reset on ordinary game reset.
module dg_pocket_control_mailbox #(
 parameter integer W=1, parameter [W-1:0] RESET_VALUE={W{1'b0}}
)(
 input wire src_clk,src_reset,src_valid,input wire [W-1:0] src_data,
 output wire src_ready,
 input wire dst_clk,dst_reset,
 output reg [W-1:0] dst_data,output reg dst_update
);
 reg [W-1:0] held;
 reg req,ack,capture_pending;
 (* ASYNC_REG="TRUE", altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS; -name DONT_MERGE_REGISTER ON; -name PRESERVE_REGISTER ON" *) reg [1:0] req_sync,ack_sync;
 assign src_ready=!src_reset&&(req==ack_sync[1]);
 always @(posedge src_clk) begin
  if(src_reset)begin held<=RESET_VALUE;req<=0;ack_sync<=0;end
  else begin
   ack_sync<={ack_sync[0],ack};
   if(src_valid&&src_ready)begin held<=src_data;req<=~req;end
  end
 end
 always @(posedge dst_clk) begin
  if(dst_reset)begin dst_data<=RESET_VALUE;req_sync<=0;ack<=0;capture_pending<=0;dst_update<=0;end
  else begin
   req_sync<={req_sync[0],req};
   dst_update<=0;
   // Bundled data has been held throughout two request synchronizer cycles
   // and one additional settling cycle; source cannot overwrite before ACK.
   if(req_sync[1]!=ack)begin
    if(!capture_pending)capture_pending<=1;
    else begin dst_data<=held;dst_update<=1;ack<=req_sync[1];capture_pending<=0;end
   end else capture_pending<=0;
  end
 end
endmodule

module dg_pocket_apf_controls(
 input wire pad_clk,pad_reset,pad_valid,
 input wire [31:0] cont1_key,cont2_key,cont1_joy,cont2_joy,
 output wire pad_ready,
 input wire cfg_clk,cfg_reset,cfg_valid,
 input wire [3:0] cfg_speed_ui,input wire cfg_test_mode,input wire [15:0] cfg_dip_switch,
 output wire cfg_ready,
 input wire cpu_clk,cpu_cold_reset,
 output wire [3:0] p1_dirs,p2_dirs,speed_ui,
 output wire [31:0] analog_xy,
 output wire [1:0] fire,bomb,start,coin,pause,
 output wire service_coin,test_mode,
 output wire [15:0] dip_switch,
 output wire pad_update,cfg_update
);
 // Ignore keyboard, mouse, reserved or absent controllers as joypads.
 wire [3:0] t1=cont1_key[31:28],t2=cont2_key[31:28];
 wire pad1=(t1==1)||(t1==2)||(t1==3);
 wire pad2=(t2==2)||(t2==3);
 wire [15:0] k1=pad1?cont1_key[15:0]:16'd0;
 wire [15:0] k2=pad2?cont2_key[15:0]:16'd0;
 // APF analog is unsigned, center 0x80; convert to signed offset.
 // No analog device => signed 0, never false full-strength negative motion.
 wire [15:0] a1=(t1==3)?{cont1_joy[15:8]^8'h80,cont1_joy[7:0]^8'h80}:16'd0;
 wire [15:0] a2=(t2==3)?{cont2_joy[15:8]^8'h80,cont2_joy[7:0]^8'h80}:16'd0;
 // Dragon Gun dirs [3:0]={up,down,left,right};
 // A fire, B bomb, L1 pause, R1 service, Select coin, Start start.
 wire [50:0] pad_tuple={
  k1[0],k1[1],k1[2],k1[3],k2[0],k2[1],k2[2],k2[3],a2,a1,
  k2[4],k1[4],k2[5],k1[5],k2[15],k1[15],k2[14],k1[14],
  k2[8],k1[8],(k1[9]||k2[9])};
 wire [3:0] speed_safe=(cfg_speed_ui>=1&&cfg_speed_ui<=10)?cfg_speed_ui:4'd5;
 wire [20:0] cfg_tuple={speed_safe,cfg_test_mode,cfg_dip_switch};
 dg_pocket_control_mailbox #(.W(51)) pads(
  .src_clk(pad_clk),.src_reset(pad_reset),.src_valid(pad_valid),.src_data(pad_tuple),.src_ready(pad_ready),
  .dst_clk(cpu_clk),.dst_reset(cpu_cold_reset),
  .dst_data({p1_dirs,p2_dirs,analog_xy,fire,bomb,start,coin,pause,service_coin}),.dst_update(pad_update));
 dg_pocket_control_mailbox #(.W(21),.RESET_VALUE({4'd5,1'b0,16'hfeff})) settings(
  .src_clk(cfg_clk),.src_reset(cfg_reset),.src_valid(cfg_valid),.src_data(cfg_tuple),.src_ready(cfg_ready),
  .dst_clk(cpu_clk),.dst_reset(cpu_cold_reset),
  .dst_data({speed_ui,test_mode,dip_switch}),.dst_update(cfg_update));
endmodule
