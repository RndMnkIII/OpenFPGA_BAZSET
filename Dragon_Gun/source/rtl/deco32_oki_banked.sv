// Banked OKI6295 interface using DG007 verified ADPCM donor.
// Up to four 256 KiB sample banks, zero-wait memory contract for cache backend.
module deco32_oki_banked(
 input wire clk,reset,sample_enable,command_write,
 input wire [7:0] command,
 input wire [1:0] bank,
 output wire [19:0] table_addr,
 input wire [47:0] table_data,
 output wire [19:0] addr0,addr1,addr2,addr3,
 input wire [7:0] data0,data1,data2,data3,
 output wire [7:0] status,
 output wire signed [15:0] pcm,
 output wire pcm_valid,
 output wire [3:0] busy
);
 wire [6:0] id;
 wire [17:0] va0,va1,va2,va3;
 assign table_addr={bank,8'b0,id,3'b0};
 assign addr0={bank,va0};assign addr1={bank,va1};assign addr2={bank,va2};assign addr3={bank,va3};
 toki_okim6295_4voice chip(.clk_sys(clk),.reset(reset),.sample_enable(sample_enable),
 .command_write(command_write),.command(command),.sample_table_index(id),
 .sample_table_start(table_data[41:24]),.sample_table_end(table_data[17:0]),
 .voice_rom_addr0(va0),.voice_rom_addr1(va1),.voice_rom_addr2(va2),.voice_rom_addr3(va3),
 .voice_rom_data0(data0),.voice_rom_data1(data1),.voice_rom_data2(data2),.voice_rom_data3(data3),
 .status(status),.mixed_pcm16(pcm),.mix_valid(pcm_valid),.voice_busy(busy),
 .ignored_busy_starts(),.rejected_invalid_commands());
endmodule
