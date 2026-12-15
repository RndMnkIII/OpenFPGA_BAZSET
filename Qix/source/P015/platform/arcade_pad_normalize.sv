// Generic APF digital controller normalization.
// No per-game buttons or gameplay. Unsupported controller types are neutral.
module arcade_pad_normalize(
 input wire [31:0] key,
 output wire connected,
 output wire [3:0] directions,
 output wire [3:0] face,
 output wire [5:0] triggers,
 output wire select_pressed,start_pressed
);
 assign connected=(key[31:28]==4'd1)||(key[31:28]==4'd2)||(key[31:28]==4'd3);
 assign directions=connected?key[3:0]:4'b0;
 assign face=connected?key[7:4]:4'b0;
 assign triggers=connected?key[13:8]:6'b0;
 assign select_pressed=connected&&key[14];
 assign start_pressed=connected&&key[15];
endmodule
