// Dragon Gun Pocket: streaming asset-content integrity gate.
// Reflected CRC-32/ISO-HDLC, poly EDB88320, init/xorout FFFFFFFF.
// Host accepted word low byte then high byte. CRC protects accidental errors;
// PC converter performs stronger SHA256 validation of legal local ROM inputs.
// Observe accepted loader events; loader separately enforces address/length.
// commit_valid gates the loader's actual session_commit. If abort_loader pulses,
// abort its current transaction/session and hold the game reset. Require both
// authenticated and loader.loaded before cold initialization/runtime.
// TEST_SHORT_SLOTS nonzero only for testbench; production must use the default (0).
module dg_pocket_asset_auth #(
 parameter integer TEST_SHORT_SLOTS=0
)(
 input wire clk,reset,
 input wire session_begin,session_abort,
 input wire region_jp,
 input wire slot_begin,
 input wire [3:0] slot_id,
 input wire word_accepted,
 input wire [15:0] in_word,
 input wire slot_done,
 input wire commit_request,loader_fault,
 output wire commit_allow,commit_valid,
 output reg abort_loader,authenticated,fault,
 output reg [8:0] auth_slots
);
 function automatic [31:0] crc_byte(input [31:0] current,input [7:0] b);
  reg [31:0] c;
  integer i;
  begin
   c=current^{24'b0,b};
   for(i=0;i<8;i=i+1)c=(c>>1)^(c[0]?32'hedb88320:32'b0);
   crc_byte=c;
  end
 endfunction
 function automatic [31:0] expected_crc(input [3:0] id,input jp);
 begin
  // Both regional asset sets independently reconstructed and hashed offline.
  if(TEST_SHORT_SLOTS==2)begin
   // Composed memory-stage 16-byte test data: 8 words 0x1000+256*id+w.
   // JP synthetic main CPU uses 0x2000+w.
   case(id)
    4'd0:expected_crc=jp?32'hfa9cd142:32'h3ce9de9a;
    4'd1:expected_crc=32'h63a36fd1;
    4'd2:expected_crc=32'h827cbc0c;
    4'd3:expected_crc=32'hdd360d47;
    4'd4:expected_crc=32'h9ab21df7;
    4'd5:expected_crc=32'hc5f8acbc;
    4'd6:expected_crc=32'h24277f61;
    4'd7:expected_crc=32'h7b6dce2a;
    4'd8:expected_crc=32'hab2f5e01;
    default:expected_crc=0;
   endcase
  end else if(TEST_SHORT_SLOTS==1)begin
   // Short synthetic 8-byte vectors: [id,0,1,2,3,4,5,6]; JP slot0 first byte 16.
   case(id)
    4'd0:expected_crc=jp?32'h29ad38c5:32'h551609ee;
    4'd1:expected_crc=32'h99bc0970;
    4'd2:expected_crc=32'h17330e93;
    4'd3:expected_crc=32'hdb990e0d;
    4'd4:expected_crc=32'hd15c0714;
    4'd5:expected_crc=32'h1df6078a;
    4'd6:expected_crc=32'h93790069;
    4'd7:expected_crc=32'h5fd300f7;
    4'd8:expected_crc=32'h86f3125b;
    default:expected_crc=0;
   endcase
  end else case(id)
   4'd0:expected_crc=32'h2df5e70b; // LNL1 ARM CPU
   4'd1:expected_crc=32'h7a1af51d; // LNL1 HuC6280 sound program
   4'd2:expected_crc=32'ha013f9d0; // LNL1 packed lower tiles
   4'd3:expected_crc=32'h65bb8e6c; // LNL1 sprite page permutation
   4'd4:expected_crc=32'h4cd3f509; // LNL1 upper tiles extension
   4'd5:expected_crc=32'h414f3793; // LNL1 OKI1
   4'd6:expected_crc=32'h6d1b1d2a; // LNL1 OKI2 low half
   4'd7:expected_crc=32'h0a048cb7; // LNL1 OKI2 high half
   4'd8:expected_crc=32'h6522df69; // LNL1 zero sentinel
   default:expected_crc=0;
  endcase
 end endfunction
 reg session,slot_active,jp_latched;
 reg [3:0] selected;
 reg [31:0] crc_state;
 wire [31:0] crc_next=word_accepted?crc_byte(crc_byte(crc_state,in_word[7:0]),in_word[15:8]):crc_state;
 wire bad_session=session_begin&&(session||slot_begin||slot_done||word_accepted||commit_request||session_abort);
 wire bad_slot=slot_begin&&(!session||slot_active||slot_id>=9||auth_slots[slot_id]||slot_done||word_accepted);
 wire bad_word=word_accepted&&(!session||!slot_active);
 wire bad_done=slot_done&&(!session||!slot_active||(~crc_next)!=expected_crc(selected,jp_latched));
 // Gate commit with current status, not merely the previous slot bitmap.
 assign commit_allow=session&&!slot_active&&!fault&&!loader_fault&&!session_abort&&
                     !session_begin&&!slot_begin&&!slot_done&&!word_accepted&&auth_slots==9'h1ff;
 assign commit_valid=commit_request&&commit_allow;
 wire bad_commit=commit_request&&!commit_valid;
 wire own_error=bad_session||bad_slot||bad_word||bad_done||bad_commit;
 always @(posedge clk)begin
  if(reset)begin
   session<=0;slot_active<=0;jp_latched<=0;selected<=0;
   crc_state<=32'hffffffff;auth_slots<=0;abort_loader<=0;authenticated<=0;fault<=0;
  end else begin
   abort_loader<=0;
   if(session_abort||own_error)begin
    if(own_error&&!fault&&!session_abort)abort_loader<=1;
    fault<=1;authenticated<=0;session<=0;slot_active<=0;
   end else if(session_begin)begin
    // Previous loader fault may remain asserted until this same fresh-session edge.
    session<=1;slot_active<=0;jp_latched<=region_jp;selected<=0;
    crc_state<=32'hffffffff;auth_slots<=0;authenticated<=0;fault<=0;
   end else if(loader_fault)begin
    fault<=1;authenticated<=0;session<=0;slot_active<=0;
   end else if(!fault)begin
    if(slot_begin)begin slot_active<=1;selected<=slot_id;crc_state<=32'hffffffff;end
    if(word_accepted)crc_state<=crc_next;
    // slot_done is emitted only after complete, address-checked and acknowledged
    // asset transfer. Any mismatch aborts before session commit and game boot.
    if(slot_done)begin slot_active<=0;auth_slots[selected]<=1;end
    if(commit_valid)begin authenticated<=1;session<=0;end
   end
  end
 end
endmodule

