// One APF primary ROM slot; retain segmented loader and per-segment CRC checks.
// First two big-endian host words: DGR1 magic, region 0=US or 1=JP.
// No memory session starts before an exact-size slot and validated header.
module dg_pocket_single_rom_bridge #(
 parameter integer TEST_SLOT_BYTES=0
)(
 input wire clk,reset,host_valid,
 input wire [2:0] host_op,
 input wire [15:0] host_slot_id,
 input wire [47:0] host_size_bytes,
 input wire [31:0] host_byte_offset,host_wdata,
 input wire host_auth_ok,
 output wire host_ready,
 output reg host_done,host_error,region_jp,
 input wire load_ready,load_busy,load_fault,
 input wire [8:0] loaded_slots,
 input wire assets_loaded,slot_done,
 output wire session_begin,session_abort,session_commit,slot_begin,slot_end,
 output wire [3:0] slot_id,
 output wire [24:0] slot_size_bytes,
 output wire asset_auth_ok,in_valid,
 output wire [24:0] in_byte_offset,
 output wire [15:0] in_word,
 input wire in_ready
);
 localparam [2:0] BEGIN=0,SLOT=1,WRITE=2,COMPLETE=3,ABORT=4;
 localparam [3:0] IDLE=0,EXPECT_SLOT=1,MAGIC=2,REGION=3,
                  SEND=4,WAIT_REPLY=5,DATA=6,COMPLETE_READY=7,FAILED=8;
 localparam [47:0] TOTAL_BYTES=TEST_SLOT_BYTES!=0 ? 48'(8+9*TEST_SLOT_BYTES) : 48'h0000028d0008;
 reg [3:0] state,segment;
 reg [23:0] absolute_words;
 reg [22:0] local_words;
 reg [2:0] inner_op;
 reg [31:0] inner_data;
 reg inner_active,initial_open;
 wire iv=state==SEND;
 wire ir,idone,ierr;
 function automatic [24:0] length(input [3:0] n);
 begin
  if(TEST_SLOT_BYTES!=0)length=25'(TEST_SLOT_BYTES);
  else case(n)
   0:length=25'h0200000;1:length=25'h0010000;2:length=25'h0540000;
   3:length=25'h0800000;4:length=25'h0c00000;
   5,6,7:length=25'h0080000;8:length=25'h0c00000;
   default:length=0;
  endcase
 end endfunction
 wire [24:0] segment_bytes=length(segment);
 wire final_word=local_words=={1'b0,segment_bytes[24:2]}-1'b1;
 wire offset_ok=host_byte_offset=={6'b0,absolute_words,2'b00};
 assign host_ready=(state==IDLE && (host_op!=BEGIN || load_ready))||
     state==EXPECT_SLOT||state==MAGIC||state==REGION||state==DATA||
     state==COMPLETE_READY||state==FAILED;
 dg_pocket_apf_asset_bridge #(.BRIDGE_LITTLE_ENDIAN(0)) inner(
  .clk,.reset,.host_valid(iv),.host_op(inner_op),
  .host_slot_id(16'd16+{12'b0,segment}),.host_size_bytes({23'b0,segment_bytes}),
  .host_byte_offset({7'b0,local_words,2'b00}),.host_wdata(inner_data),
  .host_auth_ok,.host_ready(ir),.host_done(idone),.host_error(ierr),
  .load_ready,.load_busy,.load_fault,.loaded_slots,.assets_loaded,.slot_done,
  .session_begin,.session_abort,.session_commit,.slot_begin,.slot_end,.slot_id,
  .slot_size_bytes,.asset_auth_ok,.in_valid,.in_byte_offset,.in_word,.in_ready);
 task automatic reject;
 begin host_done<=1;host_error<=1;state<=FAILED;end endtask
 always @(posedge clk) begin
  if(reset)begin
   state<=IDLE;segment<=0;absolute_words<=0;local_words<=0;
   inner_op<=0;inner_data<=0;inner_active<=0;initial_open<=0;
   host_done<=0;host_error<=0;region_jp<=0;
  end else begin
   host_done<=0;host_error<=0;
   if(state==SEND)begin if(ir)state<=WAIT_REPLY;end
   else if(state==WAIT_REPLY)begin
    if(idone)begin
     if(ierr)begin inner_active<=0;reject();end
     else case(inner_op)
      BEGIN:begin inner_active<=1;inner_op<=SLOT;state<=SEND;end
      SLOT:begin initial_open<=0;host_done<=1;state<=DATA;end
      WRITE:begin
       absolute_words<=absolute_words+1'b1;
       if(final_word)begin
        local_words<=0;
        if(segment==8)begin host_done<=1;state<=COMPLETE_READY;end
        else begin segment<=segment+1'b1;inner_op<=SLOT;state<=SEND;end
       end else begin local_words<=local_words+1'b1;host_done<=1;state<=DATA;end
      end
      COMPLETE,ABORT:begin inner_active<=0;host_done<=1;state<=IDLE;end
      default:reject();
     endcase
    end
   end else if(host_valid&&host_ready)begin
    if(host_op==ABORT)begin
     if(inner_active&&!load_fault)begin inner_op<=ABORT;state<=SEND;end
     else begin inner_active<=0;host_done<=1;state<=IDLE;end
    end else case(state)
     IDLE:if(host_op==BEGIN&&!load_fault)begin
      segment<=0;absolute_words<=0;local_words<=0;initial_open<=0;
      host_done<=1;state<=EXPECT_SLOT;
     end else reject();
     EXPECT_SLOT:if(host_op==SLOT&&host_slot_id==0&&host_size_bytes==TOTAL_BYTES)begin
      host_done<=1;state<=MAGIC;
     end else reject();
     MAGIC:if(host_op==WRITE&&offset_ok&&host_wdata==32'h44475232)begin
      absolute_words<=1;host_done<=1;state<=REGION;
     end else reject();
     REGION:if(host_op==WRITE&&offset_ok&&host_wdata<=1&&!load_fault)begin
      region_jp<=host_wdata[0];absolute_words<=2;
      inner_op<=BEGIN;initial_open<=1;state<=SEND;
     end else reject();
     DATA:if(host_op==WRITE&&offset_ok&&!load_fault)begin
      inner_data<=host_wdata;inner_op<=WRITE;state<=SEND;
     end else reject();
     COMPLETE_READY:if(host_op==COMPLETE&&(&loaded_slots)&&host_auth_ok&&!load_fault&&
                         {6'b0,absolute_words,2'b0}==TOTAL_BYTES)begin
      inner_op<=COMPLETE;state<=SEND;
     end else reject();
     default:reject();
    endcase
   end
  end
 end
endmodule
