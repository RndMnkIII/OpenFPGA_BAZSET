// Passive ordered byte-stream to word-stream packer for diagnostic CRC capture.
// Only feed accepted bytes from the independent expected stream. This module
// never backpressures or writes the memory bus. WORD0_LOW=1 means lower byte
// index maps to word[7:0], otherwise word[15:8]; match the actual memory mapper.
module generic_byte_word_packer #(
 parameter integer WORDS=1024, WORD0_LOW=1,
 parameter integer BA=$clog2(2*WORDS+1), WA=$clog2(WORDS+1)
)(
 input wire clk,rst,start,byte_valid,
 input wire [BA-1:0] byte_index,
 input wire [7:0] byte_data,
 output reg word_valid,
 output reg [WA-1:0] word_index,
 output reg [15:0] word_data,
 output reg done,fault,
 output reg busy
);
 reg [BA-1:0] pos;
 reg [7:0] first;
 always @(posedge clk) begin
  if(rst) begin
   busy<=0;done<=0;fault<=0;word_valid<=0;word_index<=0;word_data<=0;pos<=0;first<=0;
  end else begin
   word_valid<=0;
   if(!fault) begin
    if(start) begin
     if(busy||byte_valid) begin busy<=0;done<=0;fault<=1;end
     else begin busy<=1;done<=0;pos<=0;first<=0;end
    end else if(byte_valid) begin
     if(!busy||byte_index!=pos) begin busy<=0;done<=0;fault<=1;end
     else begin
      pos<=pos+1'b1;
      if(!pos[0]) first<=byte_data;
      else begin
       word_valid<=1;word_index<=pos>>1;
       word_data<=WORD0_LOW?{byte_data,first}:{first,byte_data};
       if(pos==2*WORDS-1) begin busy<=0;done<=1;end
      end
     end
    end
   end
  end
 end
 initial if(WORDS<1||BA<$clog2(2*WORDS+1)||WA<$clog2(WORDS+1)||(WORD0_LOW!=0&&WORD0_LOW!=1))
  $fatal(1,"invalid byte packer parameters");
endmodule
