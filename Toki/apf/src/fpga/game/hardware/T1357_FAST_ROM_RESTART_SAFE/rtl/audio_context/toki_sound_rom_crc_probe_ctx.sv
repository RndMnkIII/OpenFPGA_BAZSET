// Passive startup ROM data integrity monitor; no change to cache or game path.
module toki_sound_rom_crc_probe_ctx #(parameter integer WORDS=36864, parameter [31:0] EXPECTED_CRC=0)(input wire context_capture,context_restore,context_reset,

 input wire clk,reset,accept_word,ready,
 input wire [15:0] data,
 output wire [31:0] observed_crc, output wire passed,output wire failed,output reg [31:0] count=0
);
reg [31:0] crc=32'hffffffff;
function automatic [31:0] crc_byte(input [31:0] c,input [7:0] b);
 integer i;reg [31:0] x;
 begin x=c^{24'b0,b};for(i=0;i<8;i=i+1)x=(x>>1)^(x[0]?32'hedb88320:32'b0);crc_byte=x;end
endfunction
always @(posedge clk)begin
 if(reset)begin crc<=32'hffffffff;count<=0;end
 else if(accept_word)begin crc<=crc_byte(crc_byte(crc,data[15:8]),data[7:0]);count<=count+1'b1;end
end
assign observed_crc=~crc;
assign passed=ready && count==WORDS && (~crc)==EXPECTED_CRC;
assign failed=ready && !passed;
endmodule
