// Connect a previously existing native hardware binding to the Pocket board port.
// All board configuration and auxiliary controls are externally supplied and
// must remain synchronous/stable for the load/run session; no game logic.
module pocket_native_attachment(
 input wire sys_clk,config_reset,board_reset,
 input wire [7:0] board_select,byte_index,
 input wire [15:0] pressed1,pressed2,
 input wire [3:0] service_pressed,
 input wire [7:0] axis_x,axis_y,
 input wire pause,
 input wire write_enable,
 input wire [26:0] write_addr,
 input wire [7:0] write_data,
 output wire pixel_ce,hs,vs,de,
 output wire [23:0] rgb,
 output wire signed [15:0] audio_l,audio_r,
 output reg address_fault=0
);
 // Controls are already synchronized by the APF mailbox. R toggles pause; X advances test; L starts P2.
 reg pause_latched=0, pause_prev=0;
 always @(posedge sys_clk or posedge config_reset) begin
  if(config_reset) begin pause_latched<=0; pause_prev<=0; end
  else begin pause_prev<=pressed1[9]; if(board_reset) pause_latched<=0; else if(pressed1[9]&&!pause_prev) pause_latched<=!pause_latched; end
 end
 wire bad_address=|write_addr[26:25];
 always @(posedge sys_clk or posedge config_reset)
  if(config_reset)address_fault<=0;
  else if(write_enable&&bad_address)address_fault<=1;
 native_hardware_binding native(
 .clk_20m(sys_clk),.config_reset(config_reset),.run_allowed(!board_reset&&!address_fault),
 .board_select(board_select),.p1_pressed(pressed1[3:0]),.p2_pressed(pressed2[3:0]),
 .service_pressed(service_pressed | {3'b0,pressed1[6]}),.coin_pressed({pressed2[14],pressed1[14]}),
 .start_pressed({pressed2[15]|pressed1[8],pressed1[15]}),.p1_actions(pressed1[5:4]),.p2_actions(pressed2[5:4]),
 .axis_x(axis_x),.axis_y(axis_y),.pause(pause|pause_latched),.byte_addr(write_addr[24:0]),
 .byte_data(write_data),.byte_index(byte_index),.byte_write(write_enable&&!bad_address&&!address_fault),
 .pixel_ce(pixel_ce),.hs(hs),.vs(vs),.de(de),.rgb(rgb),.audio_l(audio_l),.audio_r(audio_r));
endmodule
