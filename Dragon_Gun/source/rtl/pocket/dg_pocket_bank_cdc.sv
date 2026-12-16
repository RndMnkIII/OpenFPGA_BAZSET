// Four independent held-request CDC lanes from 56MHz stage to 96MHz banks.
// Both clocks use coordinated cold reset; source must hold req until done,
// then deassert it for at least one source edge. Exactly one in-flight/lane.
// Bundled data is held in source registers across request synchronization
// and until acknowledgement; held response similarly crosses back. Add
// fitted max-delay constraints on bundled buses; only toggle synchronizers
// are asynchronous false-path candidates.
// VALID_MODE 0=legacy disabled, 1=PSRAM, 2=SRAM, 3=SDRAM.
module dg_pocket_bank_cdc_lane #(parameter integer VALID_MODE=0)(
 input wire stage_clk,stage_reset,stage_req,stage_write,
 input wire [24:0] stage_addr,input wire [2:0] stage_words,
 input wire [63:0] stage_wdata,input wire [7:0] stage_mask,
 output reg stage_done,output wire stage_fault,output wire [63:0] stage_rdata,
 input wire bank_clk,bank_reset,
 output reg bank_req,output wire bank_write,output reg bank_valid,
 output wire [24:0] bank_addr,output wire [2:0] bank_words,
 output wire [63:0] bank_wdata,output wire [7:0] bank_mask,
 input wire bank_done,bank_fault,input wire [63:0] bank_rdata
);
 reg [100:0] request_hold;
 reg [64:0] response_hold;
 // Source-domain terminal-window predicate mirrors selected Q012 exactly.
 wire stage_ok_length=(stage_words==1||stage_words==2||stage_words==4);
 wire stage_psram_terminal=(&stage_addr[21:0])||
   ((stage_words==2)&&(&stage_addr[21:1]))||
   ((stage_words==4)&&(&stage_addr[21:2]));
 wire stage_sram_overrun=((stage_words==2)&&(&stage_addr[16:0]))||
   ((stage_words==4)&&(&stage_addr[16:2])&&(|stage_addr[1:0]));
 wire stage_psram_safe=(stage_addr[24:23]==0)&&!stage_psram_terminal;
 wire stage_sram_safe=(stage_addr[24:17]==0)&&!stage_sram_overrun;
 // Q090: prevalidate SDRAM before CDC, then hold validity with payload.
 wire stage_sdram_overrun=((stage_words==2)&&(&stage_addr))||
   ((stage_words==4)&&(&stage_addr[24:2])&&(|stage_addr[1:0]));
 wire stage_valid=(VALID_MODE==0)?1'b0:
      (stage_ok_length&&((VALID_MODE==1)?stage_psram_safe:
                         (VALID_MODE==3)?!stage_sdram_overrun:stage_sram_safe));
 reg request_valid_hold;
 reg req_toggle,ack_toggle;
 (* ASYNC_REG="TRUE", altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS; -name DONT_MERGE_REGISTER ON; -name PRESERVE_REGISTER ON" *) reg [1:0] req_sync,ack_sync;
 reg [1:0] src_state,dst_state;
 wire [24:0] held_addr;
 wire held_write;
 wire [2:0] held_words;
 wire [7:0] held_mask;
 assign {held_write,held_addr,held_words,bank_wdata,held_mask}=request_hold;
 // Q117: SDRAM lane only. Capture the immutable bundled address at the
 // existing D4 bank-request/validity edge; D5 adapter consumption is unchanged.
 // Address is not a meaningful output before bank_req asserts. Other lanes
 // retain the original direct held-bus topology.
 generate if(VALID_MODE==3)begin:sd_local_addr
   reg [24:0] addr_hold;
   reg write_hold;
   reg [2:0] words_hold;
   reg [7:0] mask_hold;
   // Q157: localize all request controls on existing D4 edge. D5
   // consumes the same address, length and mask; held write data remains direct.
   always @(posedge bank_clk)begin
    if(bank_reset)begin addr_hold<=0;write_hold<=0;words_hold<=0;mask_hold<=0;end
    else if(dst_state==1)begin addr_hold<=held_addr;write_hold<=held_write;words_hold<=held_words;mask_hold<=held_mask;end
   end
   assign bank_addr=addr_hold;
   assign bank_write=write_hold;
   assign bank_words=words_hold;
   assign bank_mask=mask_hold;
 end else begin:legacy_addr
   assign bank_addr=held_addr;
   assign bank_write=held_write;
   assign bank_words=held_words;
   assign bank_mask=held_mask;
 end endgenerate
 // Q157: terminate SDRAM returned bundle in the stage domain on the existing
 // src_state=2 settle edge. Data and stage_done update together; downstream
 // consumes the same next edge, including FAST_GFX. No extra handshake cycle.
 generate if(VALID_MODE==3)begin:sd_local_return
   reg [64:0] response_stage;
   always @(posedge stage_clk)begin
    if(stage_reset)response_stage<=0;
    else if(src_state==2)response_stage<=response_hold;
   end
   assign {stage_fault,stage_rdata}=response_stage;
 end else if(VALID_MODE==1||VALID_MODE==2)begin:local_return_fault
   // Q160: terminate non-SDRAM fault bit on the existing settle edge.
   // The data bundle remains held and unchanged; only validity/fault is
   // consumed on done. Localizing 1 bit per lane avoids remote fault
   // fanout into guards and selected_data zeroing, without a new cycle.
   reg response_fault_stage;
   always @(posedge stage_clk)begin
    if(stage_reset)response_fault_stage<=0;
    else if(src_state==2)response_fault_stage<=response_hold[64];
   end
   assign stage_fault=response_fault_stage;
   assign stage_rdata=response_hold[63:0];
 end else begin:legacy_return
   assign {stage_fault,stage_rdata}=response_hold;
 end endgenerate
 always @(posedge stage_clk)begin
  if(stage_reset)begin
   request_hold<=0;request_valid_hold<=0;req_toggle<=0;ack_sync<=0;src_state<=0;stage_done<=0;
  end else begin
   ack_sync<={ack_sync[0],ack_toggle};stage_done<=0;
   case(src_state)
    0:if(stage_req)begin
      request_hold<={stage_write,stage_addr,stage_words,stage_wdata,stage_mask};
      request_valid_hold<=stage_valid; // same source launch/hold lifetime
      req_toggle<=~req_toggle;src_state<=1;
    end
    1:if(ack_sync[1]==req_toggle)src_state<=2;
    2:begin stage_done<=1;src_state<=3;end // extra data settle edge
    3:if(!stage_req)src_state<=0;
   endcase
  end
 end
 always @(posedge bank_clk)begin
  if(bank_reset)begin
   response_hold<=0;ack_toggle<=0;req_sync<=0;dst_state<=0;bank_req<=0;bank_valid<=0;
  end else begin
   req_sync<={req_sync[0],req_toggle};
   case(dst_state)
    0:if(req_sync[1]!=ack_toggle)dst_state<=1;
    1:begin
      bank_req<=1;bank_valid<=request_valid_hold;dst_state<=2;
    end // D4 existing settle/req edge, validity now bank-local for D5
    2:if(bank_done)begin
      response_hold<={bank_fault,bank_rdata};bank_req<=0;
      ack_toggle<=req_sync[1];dst_state<=0;
    end
    default:dst_state<=0;
   endcase
  end
 end
endmodule

module dg_pocket_bank_cdc(
 input wire stage_clk,stage_reset,bank_clk,bank_reset,
 input wire [3:0] phy_req,phy_write,input wire [99:0] phy_addr,
 input wire [11:0] phy_words,input wire [255:0] phy_wdata,input wire [31:0] phy_mask,
 output wire [3:0] phy_done,phy_fault,output wire [255:0] phy_rdata,
 output wire [3:0] bank_req,bank_write,bank_valid,output wire [99:0] bank_addr,
 output wire [11:0] bank_words,output wire [255:0] bank_wdata,output wire [31:0] bank_mask,
 input wire [3:0] bank_done,bank_fault,input wire [255:0] bank_rdata
);
 genvar i;
 generate for(i=0;i<4;i=i+1)begin:lane
  dg_pocket_bank_cdc_lane #(.VALID_MODE(i==0?3:(i==3?2:1))) cdc(
   .stage_clk,.stage_reset,.stage_req(phy_req[i]),.stage_write(phy_write[i]),
   .stage_addr(phy_addr[i*25+:25]),.stage_words(phy_words[i*3+:3]),
   .stage_wdata(phy_wdata[i*64+:64]),.stage_mask(phy_mask[i*8+:8]),
   .stage_done(phy_done[i]),.stage_fault(phy_fault[i]),.stage_rdata(phy_rdata[i*64+:64]),
   .bank_clk,.bank_reset,.bank_req(bank_req[i]),.bank_write(bank_write[i]),.bank_valid(bank_valid[i]),
   .bank_addr(bank_addr[i*25+:25]),.bank_words(bank_words[i*3+:3]),
   .bank_wdata(bank_wdata[i*64+:64]),.bank_mask(bank_mask[i*8+:8]),
   .bank_done(bank_done[i]),.bank_fault(bank_fault[i]),.bank_rdata(bank_rdata[i*64+:64]));
 end endgenerate
endmodule
