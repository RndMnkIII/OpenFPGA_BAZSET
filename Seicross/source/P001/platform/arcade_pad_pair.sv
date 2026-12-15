// Platform-side controller transfer; registered host key words only.
// Normalize before crossing to avoid carrying unused 30 packet bits.
module arcade_pad_pair(
 input wire host_clk,sys_clk,config_reset,
 input wire [31:0] key1,key2,
 output wire [15:0] pressed1,pressed2,
 output wire connected1,connected2
);
 wire [15:0] host_pressed1,host_pressed2;
 wire host_connected1,host_connected2;
 arcade_pad_normalize n1(.key(key1),.connected(host_connected1),
  .directions(host_pressed1[3:0]),.face(host_pressed1[7:4]),.triggers(host_pressed1[13:8]),
  .select_pressed(host_pressed1[14]),.start_pressed(host_pressed1[15]));
 arcade_pad_normalize n2(.key(key2),.connected(host_connected2),
  .directions(host_pressed2[3:0]),.face(host_pressed2[7:4]),.triggers(host_pressed2[13:8]),
  .select_pressed(host_pressed2[14]),.start_pressed(host_pressed2[15]));
 arcade_av_mailbox #(.W(34)) key_mail(.src_clk(host_clk),.dst_clk(sys_clk),
  .reset(config_reset),.src_data({host_connected1,host_pressed1,host_connected2,host_pressed2}),
  .dst_data({connected1,pressed1,connected2,pressed2}));
endmodule
