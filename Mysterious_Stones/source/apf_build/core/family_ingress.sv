// Platform-only byte stream decoder, independent of board/game implementation.
// Format: ID, DIP1, DIP2, reserved(0), fixed 0x30020 payload, CRC32 big endian.
module family_ingress(
 input wire clk, reset, begin_load, finish_load, byte_valid,
 input wire [7:0] byte_data,
 output reg ready=0, output reg fault=0, output reg loading=0,
 output reg [7:0] game_id=0, output reg [7:0] dsw1=8'hfb, output reg [7:0] dsw2=8'h1f,
 output wire ioctl_download, ioctl_wr,
 output wire [7:0] ioctl_index, ioctl_dout,
 output wire [24:0] ioctl_addr
);
 localparam [18:0] PAYLOAD=19'h30020, TOTAL=PAYLOAD+19'd8;
 reg [18:0] count=0;
 reg [31:0] crc=32'hffffffff, trailer=0;
 reg publish=0;
 function automatic [31:0] crc_byte(input [31:0] old,input [7:0] b);
 reg [31:0] c; integer i;
 begin c=old ^ {24'd0,b}; for(i=0;i<8;i=i+1) c=(c>>1) ^ (c[0]?32'hedb88320:32'd0); crc_byte=c; end
 endfunction
 wire payload_write=loading && byte_valid && !fault && !begin_load && count>=4 && count<PAYLOAD+19'd4;
 assign ioctl_download=payload_write || publish;
 assign ioctl_wr=ioctl_download;
 assign ioctl_index=publish ? 8'd1 : 8'd0;
 assign ioctl_addr=publish ? 25'd0 : {6'd0,count}-25'd4;
 assign ioctl_dout=publish ? game_id : byte_data;
 always @(posedge clk) begin
   if(reset) begin
     ready<=0; fault<=0; loading<=0; count<=0; crc<=32'hffffffff;
     trailer<=0; publish<=0; game_id<=0; dsw1<=8'hfb; dsw2<=8'h1f;
   end else if(begin_load) begin
     ready<=0; fault<=loading; loading<=!loading; count<=0;
     crc<=32'hffffffff; trailer<=0; publish<=0;
   end else begin
     if(publish) begin publish<=0; ready<=1; end
     if(byte_valid) begin
       if(!loading || count>=TOTAL || finish_load) begin fault<=1; ready<=0; loading<=0; publish<=0; end
       else begin
         count<=count+1'b1;
         if(count<PAYLOAD+19'd4) crc<=crc_byte(crc,byte_data);
         else trailer<={trailer[23:0],byte_data};
         case(count)
           0: begin game_id<=byte_data; if(byte_data>2) fault<=1; end
           1: dsw1<=byte_data;
           2: dsw2<=byte_data;
           3: if(byte_data!=0) fault<=1;
         endcase
       end
     end
     if(finish_load) begin
       loading<=0;
       if(loading && !fault && !byte_valid && count==TOTAL && trailer==~crc) publish<=1;
       else begin fault<=1; ready<=0; publish<=0; end
     end
   end
 end
endmodule
