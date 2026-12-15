// Generic 8 KiB page compaction for a sparse 16-bit address space.
// Configuration is a four-page map, not game logic. Absent pages read zero.
module sparse32k_address(
 input wire [11:0] populated_pages,
 input wire [15:0] logical_address,
 output reg mapped,
 output reg [14:0] packed_address
);
 integer i;
 always @* begin
  mapped=0;packed_address=0;
  for(i=0;i<4;i=i+1) if(logical_address[15:13]==populated_pages[3*i+:3])begin
   mapped=1;packed_address={i[1:0],logical_address[12:0]};
  end
 end
endmodule
