// Original application register, no framework memory overlap.
// Default upright, 1C/1C, base bonus selector 0, three lives.
module bazset_board_config_reg(
 input wire clk,reset,write_valid,read_valid,
 input wire [31:0] addr,write_data,
 output wire endpoint_wr,endpoint_rd,
 output wire read_config,
 output wire [31:0] config_read_data,
 output reg [7:0] board_config
);
 localparam [31:0] CONFIG=32'h10000000;
 wire selected=addr==CONFIG;
 assign endpoint_wr=write_valid&&!selected&&!reset;
 assign endpoint_rd=read_valid&&!selected&&!reset;
 // The SDK samples data before asserting its read notification.
 assign read_config=selected&&!reset;
 assign config_read_data=selected&&!reset?{24'd0,board_config}:32'd0;
 always @(posedge clk)begin
   if(reset)board_config<=8'h80;
   else if(write_valid&&selected)board_config<=write_data[7:0];
 end
endmodule
