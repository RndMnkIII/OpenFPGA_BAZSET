// Host-neutral Pocket segmented ROM ingress; no APF dependencies.
// Byte offsets within each slot; little-endian 16-bit host writes.
// Slot IDs map exactly to tools/rom_prepare.py manifest order.
// Backend uses 25-bit logical WORD addresses; four 16-bit words per request.
// Caller must quiesce gameplay until loaded=1; loader is not a live update path.
// Unit-test-only SMALL_SLOT_BYTES overrides lengths (never use for production).
module dg_pocket_asset_loader #(
 parameter integer SMALL_SLOT_BYTES=0
)(
 input wire clk,reset,
 input wire session_begin,session_abort,session_commit,
 input wire slot_begin,slot_end,
 input wire [3:0] slot_id,
 input wire [24:0] slot_size_bytes,
 input wire in_valid,
 input wire [24:0] in_byte_offset,
 input wire [15:0] in_word,
 output wire in_ready,
 output reg slot_done,
 output reg [8:0] loaded_slots,
 output reg loaded,fault,
 output wire busy,
 output wire mem_req,mem_write,
 output wire [24:0] mem_addr,
 output wire [2:0] mem_words,
 output wire [63:0] mem_wdata,
 output wire [7:0] mem_mask,
 input wire mem_ready,mem_done,mem_fault
);
 function automatic [24:0] slot_base(input [3:0] id);
 begin
  case(id)
   4'd0:slot_base=25'h0000000;
   4'd1:slot_base=25'h0110000;
   4'd2:slot_base=25'h0200000;
   4'd3:slot_base=25'h04a0000;
   4'd4:slot_base=25'h0980000;
   4'd5:slot_base=25'h0118000;
   4'd6:slot_base=25'h0158000;
   4'd7:slot_base=25'h0198000;
   4'd8:slot_base=25'h1000000;
   default:slot_base=0;
  endcase
 end endfunction
 function automatic [24:0] slot_length(input [3:0] id);
 begin
  if(SMALL_SLOT_BYTES!=0 && id<9) slot_length=25'(SMALL_SLOT_BYTES);
  else case(id)
   4'd0:slot_length=25'h0200000;
   4'd1:slot_length=25'h0010000;
   4'd2:slot_length=25'h0540000;
   4'd3:slot_length=25'h0800000;
   4'd4:slot_length=25'h0c00000;
   4'd5,4'd6,4'd7:slot_length=25'h0080000;
   4'd8:slot_length=25'h0c00000;
   default:slot_length=0;
  endcase
 end endfunction
 reg session,active,ended,pending,offered;
 reg [3:0] selected;
 reg [24:0] accepted,expected,base,group_addr;
 reg [63:0] group_data;
 wire accept=in_valid&&in_ready;
 wire [24:0] accepted_after=accepted+(accept?25'd2:25'd0);
 wire controls_conflict=(session_begin&&(session_abort||session_commit||slot_begin||slot_end))||
                         (session_commit&&(session_abort||slot_begin||slot_end))||
                         (slot_begin&&(slot_end||session_abort))||
                         (slot_end&&session_abort);
 wire bad_begin=slot_begin&&(!session||active||pending||fault||slot_id>=9||
                     loaded_slots[slot_id]||slot_size_bytes!=slot_length(slot_id)||
                     slot_size_bytes[2:0]!=0);
 wire bad_end=slot_end&&(!session||!active||ended||accepted_after!=expected);
 wire bad_commit=session_commit&&(!session||active||pending||loaded_slots!=9'h1ff);
 wire bad_write=(in_valid&&(!session||!active)&&!slot_begin)||
                (accept&&in_byte_offset!=accepted)||
                (in_valid&&active&&!pending&&!ended&&accepted>=expected)||
                (in_valid&&ended&&!pending);
 wire bad_session=session_begin&&(active||pending||session);
 wire bad_mem=mem_done&&pending&&offered&&mem_fault;
 wire bad_event=controls_conflict||bad_begin||bad_end||bad_commit||bad_write||bad_session||bad_mem;
 assign in_ready=session&&active&&!fault&&!ended&&!pending&&accepted<expected;
 assign busy=session||active||pending;
 assign mem_req=pending&&(offered||mem_ready);
 assign mem_addr=group_addr;
 assign mem_wdata=group_data;
 assign mem_words=3'd4;
 assign mem_mask=8'hff;
 assign mem_write=1'b1;
 always @(posedge clk) begin
  if(reset) begin
   session<=0;active<=0;ended<=0;pending<=0;offered<=0;selected<=0;
   accepted<=0;expected<=0;base<=0;group_addr<=0;group_data<=0;
   slot_done<=0;loaded_slots<=0;loaded<=0;fault<=0;
  end else begin
   slot_done<=0;
   // Drain an already-buffered request even if host later faults/aborts.
   // Payload and req stay stable once offered until completion.
   if(mem_req) offered<=1;
   if(mem_done&&pending&&offered) begin pending<=0;offered<=0;end
   if(session_abort||bad_event) begin
    fault<=1;loaded<=0;session<=0;active<=0;ended<=0;
    // Unoffered buffered data can be discarded; in-flight writes must drain.
    if(pending&&!offered&&!mem_req) pending<=0;
   end else if(session_begin) begin
    fault<=0;loaded<=0;session<=1;active<=0;ended<=0;loaded_slots<=0;
    accepted<=0;expected<=0;
   end else if(!fault) begin
    if(slot_begin) begin
     active<=1;ended<=0;selected<=slot_id;accepted<=0;
     expected<=slot_length(slot_id);base<=slot_base(slot_id);
    end
    if(accept) begin
     accepted<=accepted_after;
     if(accepted[2:1]==0) group_addr<=base+{1'b0,accepted[24:1]};
     group_data[accepted[2:1]*16+:16]<=in_word;
     if(accepted[2:1]==3) pending<=1;
    end
    if(slot_end) ended<=1;
    // All bytes verified; last offered burst acknowledged successfully.
    if(active&&ended&&!pending&&accepted==expected) begin
     active<=0;ended<=0;loaded_slots[selected]<=1;slot_done<=1;
    end
    if(session_commit) begin loaded<=1;session<=0;end
   end
  end
 end
endmodule


