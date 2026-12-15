// Asset-independent integrity diagnostic. Expected bytes, backend and control
// are synchronous. Exclusive read ownership must have been explicitly granted
// after uploads drain; retain ownership until done or coordinated reset.
// Verification result is a pulse; bad-block receipt persists until next epoch.
// A capture mismatch is quarantined by the caller; this is not an arbiter.
module generic_integrity_verifier #(
 parameter integer BLOCK_WORDS=64,BLOCKS=16, WORD0_LOW=1,
 parameter integer ADDR_WIDTH=23,TIMEOUT=2048,
 parameter integer TOTAL_WORDS=BLOCK_WORDS*BLOCKS,
 parameter integer IX=$clog2(TOTAL_WORDS+1), BX=$clog2(2*TOTAL_WORDS+1)
)(
 input wire clk,rst,capture_start,byte_valid,
 input wire [BX-1:0] byte_index,input wire [7:0] byte_data,
 input wire verify_request,owner_grant,backend_operational,backend_idle,backend_fault,b_ready,b_ack,
 input wire [ADDR_WIDTH-1:0] base_word_addr,input wire [63:0] b_rdata,
 output wire b_req,b_write, output wire [ADDR_WIDTH-1:0] b_word_addr,
 output wire [1:0] b_we,output wire [15:0] b_wdata,
 output wire capture_done,verify_done,done,passed,fault,busy,
 output wire packer_fault,crc_protocol_fault,feeder_fault,
 output wire [3:0] fault_reason,
 output wire first_bad_valid,output wire [IX-1:0] first_bad_block,bad_blocks,
 output wire [31:0] first_expected,first_observed
);
 wire word_valid,pack_done,pack_busy,crc_busy,read_busy,verify_start,read_valid;
 wire [IX-1:0] word_index,read_index;
 wire [15:0] word_data,read_data;
 wire valid_reference=pack_done&&capture_done&&!packer_fault&&!crc_protocol_fault;
 assign fault=packer_fault||crc_protocol_fault||feeder_fault;
 assign busy=pack_busy||crc_busy||read_busy;
 assign passed=done&&verify_done&&!fault&&bad_blocks==0&&!first_bad_valid;
 generic_byte_word_packer #(.WORDS(TOTAL_WORDS),.WORD0_LOW(WORD0_LOW),.BA(BX),.WA(IX)) pack(
 .clk,.rst,.start(capture_start),.byte_valid,.byte_index,.byte_data,.word_valid,.word_index,.word_data,
 .done(pack_done),.fault(packer_fault),.busy(pack_busy));
 // Source feeds never simultanously permitted by caller. Explicit invalid
 // capture while a read is active poisons CRC/packer rather than silently pass.
 generic_block_crc_sync #(.BLOCK_WORDS(BLOCK_WORDS),.BLOCKS(BLOCKS),.AB(IX)) crc(
 .clk,.rst,.capture_start,.verify_start,.data_valid(word_valid||read_valid),
 .word_index(word_valid?word_index:read_index),.data(word_valid?word_data:read_data),
 .capture_done,.verify_done,.protocol_fault(crc_protocol_fault),.first_bad_valid,.first_bad_block,
 .first_expected,.first_observed,.bad_blocks,.busy(crc_busy));
 generic_readback_feeder #(.TOTAL_WORDS(TOTAL_WORDS),.ADDR_WIDTH(ADDR_WIDTH),.INDEX_WIDTH(IX),.TIMEOUT(TIMEOUT)) feeder(
 .clk,.rst,.start(verify_request),.owner_grant,.backend_operational,.backend_idle,.backend_fault,.b_ready,.b_ack,.base_word_addr,.b_rdata,
 .crc_capture_done(valid_reference),.crc_busy,.crc_protocol_fault(crc_protocol_fault||packer_fault),.crc_verify_done(verify_done),
 .b_req,.b_write,.b_word_addr,.b_we,.b_wdata,.verify_start,.data_valid(read_valid),.word_index(read_index),.data(read_data),
 .busy(read_busy),.done,.fault(feeder_fault),.fault_reason);
 initial if(TOTAL_WORDS!=BLOCK_WORDS*BLOCKS)$fatal(1,"integrity geometry mismatch");
endmodule
