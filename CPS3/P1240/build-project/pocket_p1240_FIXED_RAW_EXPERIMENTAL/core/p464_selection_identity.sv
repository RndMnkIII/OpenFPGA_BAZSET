module p464_selection_identity(
 input logic clk,rst,header_ready,header_bad,
 input logic [2:0] selected_title,input logic [1:0] profile,
 input logic [31:0] profile_size,profile_crc,session_expected_bytes,
 input logic [31:0] computed_crc,total_stream_bytes,readback_bytes,
 input logic [31:0] accepted_bytes,issued_bytes,retired_bytes,
 input logic [1:0] id_session_match,id_accepted_match,id_issued_match,id_retired_match,
 input logic [1:0] id_total_match,id_crc_match,
 input logic id_readback_match,
 input logic verify_req,verify_valid,verify_ok,setup_done,runtime_release,
 input logic stream_retire,healthy,
 output logic identity_verified
);
 localparam logic[31:0] RAW_SIZE=32'd84410400,RAW_CRC=32'h882a5183,RAW_PAYLOAD=RAW_SIZE-32;
 localparam logic[31:0] HOT_SIZE=32'd85458976,HOT_CRC=32'h8ded50bf;
 wire raw_match=profile_size==RAW_SIZE&&profile_crc==RAW_CRC;
 wire hot_match=profile_size==HOT_SIZE&&profile_crc==HOT_CRC;
 // Exact same accepted tuples, without variable-size subtraction or wide
 // variable-to-variable comparison on the active runtime gate.
 wire common_match=header_ready&&!header_bad&&selected_title==3'd5&&profile==2'd3&&id_readback_match;
 wire raw_evidence=raw_match&&id_session_match[0]&&id_crc_match[0]&&
                   id_total_match[0]&&id_accepted_match[0]&&id_issued_match[0]&&id_retired_match[0];
 wire hot_evidence=hot_match&&id_session_match[1]&&id_crc_match[1]&&
                   id_total_match[1]&&id_accepted_match[1]&&id_issued_match[1]&&id_retired_match[1];
 wire exact_match=common_match&&(raw_evidence||hot_evidence);
 logic verified_latched;
 wire proof=verify_req&&verify_valid&&verify_ok&&exact_match;
 wire invalidate=!healthy||!exact_match||stream_retire||(verify_valid&&!verify_ok) ||
                 (verified_latched&&(!setup_done||!runtime_release));
 always_ff @(posedge clk or posedge rst) begin
   if(rst)verified_latched<=0;
   else if(invalidate)verified_latched<=0;
   else if(proof)verified_latched<=1;
 end
 // The loader itself consumes the supervisor report before setup_done rises.
 // No header-only or stale proof is sufficient.
 assign identity_verified=verified_latched&&!rst&&!invalidate&&setup_done&&runtime_release;
endmodule