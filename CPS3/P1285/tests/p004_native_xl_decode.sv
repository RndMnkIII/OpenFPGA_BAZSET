// Native XL word/BA address reconstruction, not physical bank allocation.
module p004_native_xl_decode(input wire [24:1] native_addr,input wire [1:0] native_ba,
 output wire [26:0] logical_addr);
assign logical_addr={native_addr[24],native_ba,native_addr[23:1],1'b0};
endmodule
