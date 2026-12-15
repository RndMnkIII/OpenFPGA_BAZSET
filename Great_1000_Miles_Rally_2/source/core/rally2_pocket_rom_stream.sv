module rally2_pocket_rom_stream(
 input wire clk,reset,begin_load,input wire [31:0] asset_bytes,
 input wire in_valid,input wire [15:0] in_word,input wire in_last,abort_load,
 output wire in_ready,output reg busy=0,complete=0,failed=0,
 input wire ioctl_wait,rom_loaded,load_error,
 output wire ioctl_download,ioctl_wr,output wire [26:0] ioctl_addr,
 output wire [15:0] ioctl_dout
);
localparam [26:0] SIZE=27'h2920000;
reg [26:0] count=0;
reg active=0,draining=0;
assign ioctl_download=active;
assign in_ready=active&&!ioctl_wait&&!failed&&!abort_load&&!load_error;
wire beat=in_valid&&in_ready;
wire last_expected=(count==SIZE-2);
assign ioctl_wr=beat&&(in_last==last_expected);
assign ioctl_addr=count;
assign ioctl_dout=in_word;
always @(posedge clk) begin
 if(reset)begin busy<=0;complete<=0;failed<=0;count<=0;active<=0;draining<=0;end
 else if(abort_load||load_error)begin failed<=1;busy<=0;active<=0;draining<=0;complete<=0;end
 else if(begin_load&&!busy&&!complete&&!failed)begin
  if(asset_bytes!=SIZE) failed<=1;
  else begin count<=0;active<=1;busy<=1;end
 end else if(beat)begin
  if(in_last!=last_expected)begin active<=0;busy<=0;failed<=1;end
  else begin count<=count+2;if(in_last)begin active<=0;draining<=1;end end
 end else if(draining&&rom_loaded)begin draining<=0;busy<=0;complete<=1;end
end
endmodule
