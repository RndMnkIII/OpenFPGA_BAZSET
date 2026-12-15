// Generic diagnostic stream comparator; no host, CPU, or SDR protocol assumptions.
// Both feeds must present the same ordered little-endian 16-bit words.
// Start events are mutually exclusive with data_valid. An epoch is discarded
// on reset. Verification is repeatable after complete capture.
module generic_block_crc_sync #(
 parameter integer BLOCK_WORDS=64, BLOCKS=16,
 parameter integer AB=$clog2(BLOCK_WORDS*BLOCKS+1)
)(
 input wire clk,rst,capture_start,verify_start,data_valid,
 input wire [AB-1:0] word_index,
 input wire [15:0] data,
 output reg capture_done,verify_done,protocol_fault,
 output reg first_bad_valid,
 output reg [AB-1:0] first_bad_block,
 output reg [31:0] first_expected,first_observed,
 output reg [AB-1:0] bad_blocks,
 output wire busy
);
 localparam integer TOTAL=BLOCK_WORDS*BLOCKS;
 localparam integer RAM_AW=BLOCKS>1?$clog2(BLOCKS):1;
 (* ramstyle = "M10K" *) reg [31:0] reference_crc [0:BLOCKS-1];
 reg [31:0] crc, expected_crc;
 reg [AB-1:0] pos, block_num, in_block;
 reg [1:0] state;
 localparam IDLE=0,CAPTURE=1,VERIFY=2;
 assign busy=state!=IDLE;
 function automatic [31:0] crc_word(input [31:0] prev,input [15:0] word_in);
   reg [31:0] c; integer i;
   begin c=prev;
    for(i=0;i<16;i=i+1) c=(c>>1)^((c[0]^word_in[i])?32'hEDB88320:32'h0);
    crc_word=c;
   end
 endfunction
 wire [31:0] advanced=crc_word(crc,data);
 // Synchronous prefetch, independent of CRC comparator; one RAM port for
 // reads and writes. Capture/verification are mutually exclusive.
 wire accepted=!rst&&!protocol_fault&&!capture_start&&!verify_start&&
               data_valid&&state!=IDLE&&word_index==pos;
 wire block_end=accepted&&in_block==BLOCK_WORDS-1;
 wire start_verify=!rst&&!protocol_fault&&verify_start&&!capture_start&&
                   !data_valid&&state==IDLE&&capture_done;
 // One shared narrow address and unconditional registered read for
 // direct single-port RAM inference in older synthesis tools.
 wire ram_we=block_end&&state==CAPTURE;
 wire ram_next=block_end&&state==VERIFY&&block_num<BLOCKS-1;
 wire [RAM_AW-1:0] ram_addr=(start_verify||state==IDLE)?{RAM_AW{1'b0}}:
                       (ram_next?RAM_AW'(block_num+1'b1):RAM_AW'(block_num));
 always @(posedge clk) begin
   if(ram_we) reference_crc[ram_addr]<=~advanced;
   expected_crc<=reference_crc[ram_addr];
 end
 always @(posedge clk) begin
  if(rst) begin
    state<=IDLE; crc<=32'hffffffff; pos<=0; block_num<=0; in_block<=0;
    capture_done<=0; verify_done<=0; protocol_fault<=0;
    first_bad_valid<=0; first_bad_block<=0; first_expected<=0; first_observed<=0; bad_blocks<=0;
  end else if(!protocol_fault) begin
   if(capture_start||verify_start) begin
    if(state!=IDLE||data_valid||(capture_start&&verify_start)||(verify_start&&!capture_done)) begin
      protocol_fault<=1; state<=IDLE; verify_done<=0;
    end else begin
      state<=capture_start?CAPTURE:VERIFY; pos<=0; block_num<=0; in_block<=0; crc<=32'hffffffff;
      if(capture_start) capture_done<=0;
      verify_done<=0; first_bad_valid<=0; first_bad_block<=0; first_expected<=0; first_observed<=0; bad_blocks<=0;
    end
   end else if(data_valid) begin
    if(state==IDLE||word_index!=pos) begin
      protocol_fault<=1; state<=IDLE; verify_done<=0;
    end else begin
      pos<=pos+1'b1;
      if(in_block==BLOCK_WORDS-1) begin
        in_block<=0; crc<=32'hffffffff; block_num<=block_num+1'b1;
        if(state==VERIFY&&expected_crc!=(~advanced)) begin
          bad_blocks<=bad_blocks+1'b1;
          if(!first_bad_valid) begin
            first_bad_valid<=1;first_bad_block<=block_num;
            first_expected<=expected_crc;first_observed<=~advanced;
          end
        end
        if(pos==TOTAL-1) begin
          state<=IDLE; if(state==CAPTURE) capture_done<=1; else verify_done<=1;
        end
      end else begin in_block<=in_block+1'b1;crc<=advanced; end
    end
   end
  end
 end
 initial if(BLOCK_WORDS<1||BLOCKS<1||AB<$clog2(TOTAL+1)) $fatal(1,"invalid generic block geometry");
endmodule
