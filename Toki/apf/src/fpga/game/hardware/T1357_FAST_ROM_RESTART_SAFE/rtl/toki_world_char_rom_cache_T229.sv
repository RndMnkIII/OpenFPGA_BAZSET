// Pocket P003 character ROM, lossless local asset dictionary.
// Original 4,096 tiles -> 2,080 unique pairs of 16-byte planes.
// Keep precisely the legacy 2-clock word path and CURRENT lane select.
// All graphics data is uploaded; no ROM artwork embedded.
module toki_world_char_rom_cache_T229 (
 input wire clk_sys,reset,rom_ready,
 input wire upload_valid,input wire [23:0] upload_addr,input wire [15:0] upload_data,
 input wire [15:0] text_half_byte_addr,
 output wire [7:0] text_lower_byte,text_upper_byte,
 output reg ready,busy,error,
 output reg [31:0] downloaded_words,
 output wire [31:0] completed_bursts,
 output wire [24:1] phy_addr3,output wire [3:0] phy_len3,output wire phy_req3,
 input wire phy_ack3,phy_burst_valid,phy_burst_owner,input wire [15:0] phy_burst_data
);
 localparam [23:0] BASE=24'h148000;
 localparam [15:0] MAP_BASE=16'd8,DICT_BASE=16'd4104,DICT_END=16'd37384;
 localparam [11:0] TILE_COUNT=12'd2080;
 localparam [31:0] EXPECTED_CRC=32'h9eae18f8;
 (* ramstyle="M10K" *) reg [11:0] tile_map[0:4095];
 (* ramstyle="M10K" *) reg [15:0] lower[0:16639],upper[0:16639];
 wire in_range=upload_addr>=BASE&&upload_addr<24'h158000;
 wire accept=!reset&&upload_valid&&in_range;
 wire [15:0] offset=upload_addr[15:0]-BASE[15:0];
 wire [15:0] map_offset=offset-MAP_BASE;
 wire [15:0] dict_offset=offset-DICT_BASE;
 wire map_write=accept&&offset>=MAP_BASE&&offset<DICT_BASE;
 wire dict_write=accept&&offset>=DICT_BASE&&offset<DICT_END;
 wire sequence_ok=downloaded_words<65536&&offset==downloaded_words[15:0];
 wire [31:0] crc;
 function automatic [15:0] header_word(input [2:0] n);
  case(n)
   0:header_word=16'h5443;
   1:header_word=16'h4433;
   2:header_word=16'd1;
   3:header_word=16'd2080;
   default:header_word=0;
  endcase
 endfunction
 wire malformed=(offset<MAP_BASE&&upload_data!=header_word(offset[2:0]))||
                (map_write&&upload_data>=16'd2080)||
                (offset>=DICT_END&&upload_data!=0);
 // Dedicated synchronous read/write processes preserve M10K inference.
 always @(posedge clk_sys)begin
  if(map_write&&sequence_ok&&!malformed)tile_map[map_offset[11:0]]<=upload_data[11:0];
  if(dict_write&&sequence_ok)begin
   if(dict_offset[0])upper[dict_offset[15:1]]<=upload_data;
   else lower[dict_offset[15:1]]<=upload_data;
  end
 end
 reg [11:0] tile_q;
 reg [2:0] row_q;
 reg [15:0] lower_q,upper_q;
 reg lane_q=0,output_q=0;
 wire [14:0] word_addr={tile_q,row_q};
 always @(posedge clk_sys)begin
  tile_q<=tile_map[text_half_byte_addr[15:4]];
  row_q<=text_half_byte_addr[3:1];
  lower_q<=lower[word_addr];upper_q<=upper[word_addr];
  lane_q<=text_half_byte_addr[0];
  output_q<=ready;
 end
 assign text_lower_byte=output_q?(lane_q?lower_q[7:0]:lower_q[15:8]):8'd0;
 assign text_upper_byte=output_q?(lane_q?upper_q[7:0]:upper_q[15:8]):8'd0;
 assign phy_addr3=0;assign phy_len3=8;assign phy_req3=0;assign completed_bursts=0;
 toki_sound_rom_crc_probe_ctx #(.WORDS(65536),.EXPECTED_CRC(EXPECTED_CRC)) integrity(
 .context_capture(1'b0),.context_restore(1'b0),.context_reset(1'b0),
 .clk(clk_sys),.reset(reset),.accept_word(accept&&sequence_ok),.ready(ready),.data(upload_data),
 .passed(),.failed(),.observed_crc(crc),.count());
 always @(posedge clk_sys)begin
  if(reset)begin ready<=0;busy<=0;error<=0;downloaded_words<=0;end
  else begin
   if(accept)begin
    busy<=1;
    if(!sequence_ok||malformed)begin error<=1;ready<=0;end
    if(sequence_ok)downloaded_words<=downloaded_words+1'b1;
   end
   if(rom_ready)begin
    busy<=0;
    if(downloaded_words==65536&&!error&&!accept&&crc==EXPECTED_CRC)ready<=1;
    else begin ready<=0;error<=1;end
   end
  end
 end
endmodule
