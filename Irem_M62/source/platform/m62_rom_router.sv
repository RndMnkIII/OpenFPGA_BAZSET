// BAZSET Pocket transport: 4-byte header then upstream MRA index-0 image.
// Address routing only; the consumer must acknowledge each held byte.
module m62_rom_router (
 input wire clk, reset, begin_image, end_image,
 input wire byte_valid, output wire byte_ready,
 input wire [7:0] byte_data,
 output reg write_valid, input wire write_ack,
 output reg [19:0] write_addr, output reg [7:0] write_data,
 output wire cpu_write, sound_write, gfx_write, prom_write,
 // Deterministic mode before the first board edge; CE free-runs for SDRAM boot.
 output reg [3:0] hwsel=4'd0, output reg [7:0] dip_a, dip_b,
 output reg complete, error
);
 localparam integer PAYLOAD_BYTES = 20'hA0920;
 reg active=0;
 reg [20:0] count=0;
 reg [7:0] mode=0;
 wire header=count<4;
 assign byte_ready=active&&!error&&!write_valid&&count<PAYLOAD_BYTES+4;
 assign cpu_write=write_valid&&write_addr<20'h20000;
 assign sound_write=write_valid&&write_addr>=20'h20000&&write_addr<20'h30000;
 assign gfx_write=write_valid&&write_addr>=20'h30000&&write_addr<20'hA0000;
 assign prom_write=write_valid&&write_addr>=20'hA0000&&write_addr<20'hA0920;
 always @(posedge clk) begin
  if(reset) begin active<=0;count<=0;mode<=0;hwsel<=0;dip_a<=8'hff;dip_b<=8'hff;
   complete<=0;error<=0;write_valid<=0;write_addr<=0;write_data<=0;end
  else if(begin_image) begin active<=1;count<=0;mode<=0;complete<=0;error<=0;write_valid<=0;end
  else begin
   if(write_valid&&write_ack)write_valid<=0;
   if(byte_valid&&byte_ready)begin
    count<=count+1;
    if(header)case(count)
     0:begin mode<=byte_data;if(byte_data>11||byte_data==8)error<=1;else hwsel<=byte_data[3:0];end
     1:dip_a<=byte_data;
     2:dip_b<=byte_data;
     3:if(byte_data!=8'h62)error<=1;
    endcase
    else begin write_valid<=1;write_addr<=count-4;write_data<=byte_data;end
   end
   if(end_image)begin
    if(active&&count==PAYLOAD_BYTES+4&&(!write_valid||write_ack)&&!error)complete<=1;
    else error<=1;
    active<=0;
   end
   if(active&&byte_valid&&count>=PAYLOAD_BYTES+4)error<=1;
  end
 end
endmodule
