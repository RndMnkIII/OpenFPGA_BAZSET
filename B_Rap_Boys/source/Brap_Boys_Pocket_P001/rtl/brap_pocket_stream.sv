// Platform-neutral validated word-stream adapter. No game data included.
module brap_pocket_stream #(
 parameter [31:0] EXPECTED_BYTES=32'h00f68834
)(
 input wire clk, reset, begin_load, abort_load,
 input wire [31:0] asset_bytes,
 input wire in_valid, in_last,
 input wire [15:0] in_word,
 input wire ioctl_wait, rom_loaded, overflow,
 output wire begin_ready, in_ready, ioctl_download, ioctl_wr,
 output wire [15:0] ioctl_dout,
 output wire [26:0] ioctl_addr,
 output wire complete, failed
);
 localparam [2:0] IDLE=0,LOAD=1,DRAIN=2,DONE=3,FAIL=4;
 reg [2:0] state=IDLE;
 reg [26:0] pos=0;
 wire expected_last=({5'd0,pos}+32'd2==EXPECTED_BYTES);
 wire beat=in_valid&&in_ready;
 wire good=expected_last==in_last;
 assign begin_ready=(state==IDLE)&&!reset;
 assign in_ready=(state==LOAD)&&!ioctl_wait&&!reset&&!abort_load&&!overflow;
 assign ioctl_download=(state==LOAD)&&!reset;
 assign ioctl_wr=beat&&good;
 assign ioctl_addr=pos;
 assign ioctl_dout=in_word;
 assign complete=(state==DONE)&&!abort_load&&!overflow&&!reset;
 assign failed=(state==FAIL)||abort_load||overflow;
 always @(posedge clk) begin
  if(reset)begin state<=IDLE;pos<=0;end
  else if(abort_load||overflow)state<=FAIL;
  else case(state)
   IDLE:if(begin_load)begin
    if(asset_bytes==EXPECTED_BYTES)begin state<=LOAD;pos<=0;end
    else state<=FAIL;
   end
   LOAD:if(beat)begin
    if(!good)state<=FAIL;
    else if(expected_last)state<=DRAIN;
    else pos<=pos+27'd2;
   end
   DRAIN:if(rom_loaded)state<=DONE;
   DONE:state<=DONE;
   default:state<=FAIL;
  endcase
 end
endmodule
