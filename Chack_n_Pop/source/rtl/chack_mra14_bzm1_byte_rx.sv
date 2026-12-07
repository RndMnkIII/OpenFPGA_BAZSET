// Adapted from GPL-compatible BAZSET Chase H.Q. MRA14 implementation.
// Chase H.Q. source-level isolated candidate, 8bit HPS index249.
// Adapted from BAZSET Agress receiver, exact donor SHA256 b351e1cee07123240b31b5b0a0f7992daa3a0ce373070a5373142d5fb20e52a5
// BAZSET Agress experimental BZM1 stock MiSTer HPS byte-wide receiver.
// Standalone production-eligible primitive; NOT connected to Agress pause/OSD.
// Target: jtframe_mister WIDE(0), hps_dout[7:0], 27bit byte offset, ioctl index 249.
// Based on BAZSET Kaneko16 U1235 CRC/atomic-reload architecture; adapted to 8-bit.
// Exposes validity only on COMPLETE packet+CRC. No stale metadata on ROM0 switch.
module chack_mra14_bzm1_byte_rx #(
  parameter integer INDEX = 249,
  parameter integer MAX_BYTES = 2048
)(
  input wire clk,reset,
  input wire ioctl_download,ioctl_wr,
  input wire [15:0] ioctl_index,
  input wire [26:0] ioctl_addr,
  input wire [7:0] ioctl_dout,
  input wire [10:0] rd_addr,
  output reg [7:0] rd_data,
  output reg metadata_valid,
  output reg [15:0] payload_len,
  output reg packet_error
);
  (* ramstyle = "M10K" *) reg [7:0] packet_ram[0:MAX_BYTES-1];
  always @(posedge clk) rd_data <= packet_ram[rd_addr];
  function automatic [31:0] crc_byte(input [31:0] old_crc,input [7:0] b);
    integer j;
    reg [31:0] c;
    begin
      c=old_crc^{24'b0,b};
      for(j=0;j<8;j=j+1)
        if(c[0]) c=(c>>1)^32'hEDB88320;
        else c=c>>1;
      crc_byte=c;
    end
  endfunction
  wire pkt_sel = ioctl_download && ioctl_index==INDEX;
  wire rom0_sel = ioctl_download && ioctl_index==0;
  reg pkt_d,rom0_d;
  reg [11:0] byte_count;
  reg [31:0] declared_len,declared_crc,crc_state;
  reg failed,magic_ok;
  reg final_good;
  wire [31:0] expected_end=32'd12+declared_len;
  always @(posedge clk) begin
    if(reset) begin
      pkt_d<=0;rom0_d<=0;byte_count<=0;
      declared_len<=0;declared_crc<=0;crc_state<=32'hffffffff;
      failed<=0;magic_ok<=1;metadata_valid<=0;payload_len<=0;
      packet_error<=0;
    end else begin
      pkt_d<=pkt_sel;rom0_d<=rom0_sel;
      if(rom0_sel&&!rom0_d) begin
        metadata_valid<=0;payload_len<=0; // previous game's text never leaks
      end
      if(pkt_sel&&!pkt_d) begin
        metadata_valid<=0;payload_len<=0;packet_error<=0;
        byte_count<=0;declared_len<=0;declared_crc<=0;
        crc_state<=32'hffffffff;failed<=0;magic_ok<=1;
        if(ioctl_wr) begin
          if(ioctl_addr!=0) failed<=1;
          else begin
            packet_ram[0]<=ioctl_dout;
            byte_count<=1;
            if(ioctl_dout!=8'h42) magic_ok<=0;
          end
        end
      end else if(pkt_sel&&ioctl_wr) begin
        if(ioctl_addr!=byte_count || ioctl_addr>=MAX_BYTES || failed)
          failed<=1;
        else begin
          packet_ram[byte_count[10:0]]<=ioctl_dout;
          byte_count<=byte_count+12'd1;
          case(byte_count)
            12'd0: if(ioctl_dout!=8'h42) magic_ok<=0; // B
            12'd1: if(ioctl_dout!=8'h5a) magic_ok<=0; // Z
            12'd2: if(ioctl_dout!=8'h4d) magic_ok<=0; // M
            12'd3: if(ioctl_dout!=8'h31) magic_ok<=0; // 1
            12'd4: declared_len[ 7: 0]<=ioctl_dout;
            12'd5: declared_len[15: 8]<=ioctl_dout;
            12'd6: declared_len[23:16]<=ioctl_dout;
            12'd7: declared_len[31:24]<=ioctl_dout;
            12'd8: declared_crc[ 7: 0]<=ioctl_dout;
            12'd9: declared_crc[15: 8]<=ioctl_dout;
            12'd10:declared_crc[23:16]<=ioctl_dout;
            12'd11:declared_crc[31:24]<=ioctl_dout;
            default: begin
              if(declared_len!=0 && declared_len<=MAX_BYTES-12
                 && {20'b0,byte_count}<expected_end)
                crc_state<=crc_byte(crc_state,ioctl_dout);
              else failed<=1;
            end
          endcase
        end
      end
      if(pkt_d&&!pkt_sel) begin
        final_good=!failed && magic_ok && declared_len!=0
          && declared_len<=MAX_BYTES-12
          && {20'b0,byte_count}==expected_end
          && (~crc_state)==declared_crc;
        metadata_valid<=final_good;
        payload_len<=final_good ? declared_len[15:0] : 16'd0;
        packet_error<=!final_good;
      end
    end
  end
endmodule
