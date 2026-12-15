module rom_8k(input wrclock,rdclock,wren,input [12:0] wraddress,rdaddress,input [7:0] data,output [7:0] q);
 arcade_sdp_memory #(.AW(13),.INIT_ZERO(1)) mem(wrclock,wren,wraddress,data,rdclock,rdaddress,q);
endmodule
module rom_4k(input wrclock,rdclock,wren,input [11:0] wraddress,rdaddress,input [7:0] data,output [7:0] q);
 arcade_sdp_memory #(.AW(12),.INIT_ZERO(1)) mem(wrclock,wren,wraddress,data,rdclock,rdaddress,q);
endmodule
module rom_32b(input wrclock,rdclock,wren,input [4:0] wraddress,rdaddress,input [7:0] data,output [7:0] q);
 arcade_sdp_memory #(.AW(5),.INIT_ZERO(1)) mem(wrclock,wren,wraddress,data,rdclock,rdaddress,q);
endmodule
module ram_dp_1k(input clock_a,clock_b,wren_a,wren_b,input [9:0] address_a,address_b,input [7:0] data_a,data_b,output [7:0] q_a,q_b);
 arcade_tdp_memory #(.AW(10),.INIT_ZERO(1)) mem(clock_a,wren_a,address_a,data_a,q_a,clock_b,wren_b,address_b,data_b,q_b);
endmodule
module ram_dp_4k(input clock_a,clock_b,wren_a,wren_b,input [11:0] address_a,address_b,input [7:0] data_a,data_b,output [7:0] q_a,q_b);
 arcade_tdp_memory #(.AW(12),.INIT_ZERO(1)) mem(clock_a,wren_a,address_a,data_a,q_a,clock_b,wren_b,address_b,data_b,q_b);
endmodule
