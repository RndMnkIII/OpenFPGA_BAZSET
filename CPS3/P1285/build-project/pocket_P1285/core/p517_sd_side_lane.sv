// P517 isolated side request steering; no production integration.
// P516 profile0-2 legacy bypass retained; profile3 uses a separate SD-only
// lane2 read path. No SD fill ever becomes a serialized memory request.
module p517_sd_side_lane(
 input logic clk,rst,
 input logic [1:0] profile,input logic p2_si,
 input logic sd_enable,side_enable,side_profile0,side_hot_layout,
 input logic [7:0] ext_rd,ext_wr,
 input logic [7:0][26:0] ext_addr,
 input logic main_active,input logic [2:0] main_owner,
 input logic [7:0] main_ack,main_dst,main_dok,main_rdy,
 input logic [15:0] main_data,
 output logic [7:0] arb_req,ext_ack,ext_dst,ext_dok,ext_rdy,
 output logic [15:0] lane1_data,lane2_data,lane3_data,
 output logic legacy_rd,output logic [26:0] legacy_addr,
 input logic legacy_ack,legacy_dok,legacy_rdy,
 input logic [15:0] legacy_data,
 output logic sd_request,output logic [18:0] sd_line_addr,
 input logic sd_valid,sd_resp_error,
 input logic [127:0] sd_data,
 output logic fault,sd_active
);
 logic [7:0] cold_region;
 logic [1:0] cold_slot[0:7];
 genvar k;
 generate for(k=0;k<8;k++)begin:sd_dec
 p519_sd_regions d(.profile,.p2_si,.region(ext_addr[k][25:21]-5'd16),.cold(cold_region[k]),.slot(cold_slot[k]));
 end endgenerate
 logic [1:0] request_slot;
 logic [1:0] sd_owner;
 logic [2:0] candidates,pending_candidates;
 logic mailbox_ready;
 // Rotate ONLY after an actual completed SD line. All held request,
 // mailbox snapshot, response and existing legacy/main masks stay intact.
 logic [1:0] rr_next;
 function automatic logic [1:0] choose_sd_owner(input logic [2:0] c,input logic [1:0] first);
  begin
   case(first)
    2'd2:choose_sd_owner=c[1]?2'd2:c[2]?2'd3:c[0]?2'd1:2'd0;
    2'd3:choose_sd_owner=c[2]?2'd3:c[0]?2'd1:c[1]?2'd2:2'd0;
    default:choose_sd_owner=c[0]?2'd1:c[1]?2'd2:c[2]?2'd3:2'd0;
   endcase
  end
 endfunction
 wire [1:0] pending_owner=choose_sd_owner(pending_candidates,rr_next);
 wire [1:0] active_owner=mailbox_ready?sd_owner:pending_owner;
 logic [16:0] addr1_q,addr2_q,addr3_q;
 logic [1:0] slot1_q,slot2_q,slot3_q;
 logic [7:0] denied_q;
 logic sticky_fault;
 assign fault=sticky_fault||(|denied_q);
 assign sd_active=(|pending_candidates)||mailbox_ready;
 assign legacy_active=legacy_pending||legacy_hold;
 wire legacy_active,legacy_claim,legacy_eligible;
 logic legacy_hold,legacy_pending_req,legacy_pending_range,legacy_pending_permit;
 wire legacy_pending=legacy_pending_req&&legacy_pending_range&&legacy_pending_permit;
 logic legacy_lane2;
 logic [7:0] legacy_mask,legacy_active_mask,sd_mask,tail,denied,resident_ng;
 logic sd_ack,sd_dok,sd_rdy,sd_stream_error,sd_done;
 logic [16:0] sd_addr;
 logic [26:0] sd_req_addr;
 logic [15:0] sd_word;
 // In original source ext_addr[26:1] is a halfword bus; this prototype
 // accepts equivalent byte address {ext_addrN,1'b0}.
 assign legacy_lane2=side_profile0;
 assign legacy_mask=legacy_lane2?8'h04:8'h08;
 wire legacy_req_pred=legacy_lane2?(ext_rd[2]&&!ext_wr[2]):(ext_rd[3]&&!ext_wr[3]);
 wire legacy_range_pred=legacy_lane2?(ext_addr[2][26:24]==3'd6):
      (ext_addr[3][26:24]==3'd1&&(profile!=1||!side_hot_layout||ext_addr[3][23])&&
       (profile!=3||ext_addr[3][23:21]!=3'd0)&&
       !(profile==2&&p2_si&&ext_addr[3][23:20]==4'd0)&& // P1270: SI hot code is in SDRAM
       !(&ext_addr[3][22:4]));
 wire legacy_permit_pred=side_enable&&!legacy_active&&
       !(main_active&&main_owner==(legacy_lane2?3'd2:3'd3));
 assign legacy_eligible=side_enable&&legacy_req_pred&&legacy_range_pred;
 assign legacy_claim=legacy_eligible&&!legacy_active&&
       !(main_active&&main_owner==(legacy_lane2?3'd2:3'd3));
 assign legacy_active_mask=legacy_active?legacy_mask:8'h00;
 assign legacy_rd=legacy_active&&(legacy_lane2?ext_rd[2]:ext_rd[3]);
 assign legacy_addr=legacy_lane2?ext_addr[2]:ext_addr[3];

 always_comb begin
   for(int i=0;i<8;i++)begin
     // P1209: all currently cold region codes require byte addr[26] for valid absolute range.
     tail[i]=sd_enable&&(ext_rd[i]||ext_wr[i])&&cold_region[i]&&ext_addr[i][26];
     // P1138 retain former SD-tail request guards in resident NG region15/16.
     // Legal reads can now arbitrate through main; malformed requests
     // remain denied and take the original denied_q/sticky-fault path.
     resident_ng[i]=sd_enable&&(ext_rd[i]||ext_wr[i])&&profile==0&&!p2_si&&
       (ext_addr[i][26:21]==6'd31||ext_addr[i][26:21]==6'd32);
   end
   denied=tail|resident_ng;
   for(int i=1;i<=3;i++)if(ext_rd[i]&&!ext_wr[i]&&ext_addr[i][3:0]==0)denied[i]=0;
   candidates[2]=tail[3]&&!denied[3]&&!(main_active&&main_owner==3)&&!legacy_active&&!legacy_claim;
   candidates[1]=tail[2]&&!denied[2]&&!(main_active&&main_owner==2);
   candidates[0]=tail[1]&&!denied[1]&&!(main_active&&main_owner==1);
 end
 assign sd_mask=sd_active?(8'b1<<active_owner):8'h00;
 // Always remove tail requests, even on the claim cycle or after guard fault.
 // An existing legal main transaction retains its completion handshake.
// The former immediate claim_mask is a subset of tail by construction.
 assign arb_req=(ext_rd|ext_wr)&~tail&~denied&~sd_mask
   &~((legacy_active||legacy_claim)?legacy_mask:8'h00);
 assign ext_ack=(main_ack&~legacy_active_mask&~sd_mask&~denied) |
   ((legacy_active&&legacy_ack)?legacy_mask:8'h00) |
   ((sd_active&&sd_ack&&!fault)?sd_mask:8'h00);
 assign ext_dst=main_dst&~legacy_active_mask&~sd_mask&~denied;
 assign ext_dok=(main_dok&~legacy_active_mask&~sd_mask&~denied) |
   ((legacy_active&&legacy_dok)?legacy_mask:8'h00) |
   ((sd_active&&sd_dok&&!fault)?sd_mask:8'h00);
 assign ext_rdy=(main_rdy&~legacy_active_mask&~sd_mask&~denied) |
   ((legacy_active&&legacy_rdy)?legacy_mask:8'h00) |
   ((sd_active&&sd_rdy&&!fault)?sd_mask:8'h00);
 assign lane1_data=sd_active&&active_owner==1?sd_word:main_data;
 assign lane2_data=sd_active&&active_owner==2?sd_word:(legacy_active&&legacy_lane2?legacy_data:main_data);
 assign lane3_data=sd_active&&active_owner==3?sd_word:(legacy_active&&!legacy_lane2?legacy_data:main_data);

 `ifdef SIMULATION
 always_ff @(posedge clk)if(!rst)for(int i=0;i<8;i++)begin
   if(tail[i] !== (sd_enable&&(ext_rd[i]||ext_wr[i])&&cold_region[i]&&
      ext_addr[i]>=27'h2000000&&ext_addr[i]<(profile==3?27'h6000000:profile==2?27'h5000000:27'h4400000)))
      $fatal(1,"P1209 SD region range assumption broken");
 end
 `endif
 // Existing P516 word streamer, unchanged. Cache holds line while request
 // stays high through the eighth word. Fault never becomes a fake completion.
 assign sd_done=sd_valid&&!sd_resp_error&&!fault;
 p099_read_stream stream(.clk,.rst,.rd(mailbox_ready&&!fault),.addr({6'b0,sd_addr,4'b0}),
   .dout(sd_word),.ack(sd_ack),.dok(sd_dok),.rdy(sd_rdy),.req(sd_request),
   .error(sd_stream_error),.req_addr(sd_req_addr),.done(sd_done),.data(sd_data));
 assign sd_line_addr={request_slot,sd_req_addr[20:4]};
 // Free-running local snapshots have no global claim/priority/data mux.
 // pending_candidates and all snapshots are captured on the same edge.
 // The explicit held-owner mux is evaluated on the following cycle.
 always_ff @(posedge clk)begin
   addr1_q<=ext_addr[1][20:4];addr2_q<=ext_addr[2][20:4];addr3_q<=ext_addr[3][20:4];
   slot1_q<=cold_slot[1];slot2_q<=cold_slot[2];slot3_q<=cold_slot[3];
   if(rst)begin
     legacy_hold<=0;legacy_pending_req<=0;legacy_pending_range<=0;legacy_pending_permit<=0;
     pending_candidates<=0;mailbox_ready<=0;sd_addr<=0;request_slot<=0;sd_owner<=0;rr_next<=2'd1;
     denied_q<=0;sticky_fault<=0;
   end else begin
     // Preserve the legacy claim edge and immediate main-path mask. Register
     // independent predicates instead of one wide eligibility/owner cone.
     legacy_pending_req<=legacy_req_pred;
     legacy_pending_range<=legacy_range_pred;
     legacy_pending_permit<=legacy_permit_pred;
     if(legacy_pending)legacy_hold<=!legacy_rdy;
     else if(legacy_hold&&legacy_rdy)legacy_hold<=0;
     // Eligibility sampled independently. No priority mux on this first edge.
     if(!sd_active&&!fault)pending_candidates<=candidates;
     else pending_candidates<=0;
     if(|pending_candidates)begin
       sd_owner<=pending_owner;
       case(pending_owner)
         2'd1:begin sd_addr<=addr1_q;request_slot<=slot1_q;end
         2'd2:begin sd_addr<=addr2_q;request_slot<=slot2_q;end
         default:begin sd_addr<=addr3_q;request_slot<=slot3_q;end
       endcase
       mailbox_ready<=1;
     end else if(mailbox_ready&&sd_rdy&&!fault)begin
       mailbox_ready<=0;
       rr_next <= (sd_owner == 2'd3) ? 2'd1 : (sd_owner + 2'd1);
     end
     // Per-lane fault capture avoids a deep, global combinational cone into
     // the sticky FF; the output remains asserted on the original edge.
     denied_q<=denied;
     if((|denied_q)||(sd_valid&&sd_resp_error)||sd_stream_error)sticky_fault<=1;
   end
 end
endmodule
