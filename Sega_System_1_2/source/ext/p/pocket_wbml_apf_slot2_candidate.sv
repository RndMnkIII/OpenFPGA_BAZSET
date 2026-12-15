// Isolated optional Pocket slot-2 high-score bridge, P001.
// Actual APF command donor instantiation / routing is deliberately outside.
// Slot0 is instance JSON, slot1 game ROM; only slot2/16 bytes at 0x12000000.
// Host writes collect whole MSB-first envelope, then allcomplete publishes it.
// System consumes begin, four words, end while board_ready remains false.
// Host->sys and sys->host 128-bit bundles held stable until toggle ack;
// extra destination settle edge after 2FF. Add physical bundled path constraints.
// session_clear is shared async epoch reset; caller also clears score engine.
// Slot load fault discards optional save without poisoning ROM. No slot2 metadata
// enabled until actual APF command order, reset/quit and board CPU grant qualified.
module pocket_wbml_apf_slot2_candidate #(
 parameter integer READ_TIMEOUT=4096
)(
 input wire host_clk,sys_clk,reset,session_clear,
 input wire host_run,slot2_enabled,
 input wire write_req,input wire [15:0] write_id,input wire [31:0] write_size,
 output wire write_ack,write_ok,
 input wire read_req,input wire [15:0] read_id,
 output wire read_ack,read_ok,
 input wire allcomplete,bridge_wr,input wire [31:0] bridge_addr,bridge_data,
 output wire bridge_select,output wire [31:0] bridge_rd_data,
 output wire allow_run,load_durable,output reg load_fault,
 output wire upload_snapshot_valid,
 input wire board_ready_sys,compatible_sys,engine_save_ready,engine_capture_complete,
 input wire [127:0] engine_save_record,
 output wire engine_load_begin,engine_load_word_valid,engine_load_end,
 output wire [1:0] engine_word_index,output wire [31:0] engine_load_bytes,
 output wire engine_capture_request
);
 wire clear=reset||session_clear;
 (* async_reg="true" *)reg [1:0] hreset,sreset;
 always @(posedge host_clk or posedge clear)if(clear)hreset<=2'b11;else hreset<={hreset[0],1'b0};
 always @(posedge sys_clk or posedge clear)if(clear)sreset<=2'b11;else sreset<={sreset[0],1'b0};
 wire hready=!clear&&!hreset[1],sready=!clear&&!sreset[1];
 localparam [2:0] L_IDLE=0,L_COLLECT=1,L_WAIT=2,L_SETTLE=3,L_DONE=4,L_BAD=5;
 reg [2:0] lstate;
 reg wseen,wgood,load_bad,warmed;
 reg [2:0] load_count;
 reg [127:0] load_h;
 reg load_req_h,load_ack_s,load_success_s;
 (* async_reg="true" *) reg la_meta,la_sync,lr_meta,lr_sync;
 reg [2:0] slstate;
 localparam [2:0] SL_IDLE=0,SL_SETTLE=1,SL_BEGIN=2,SL_WORD=3,SL_END=4;
 reg [1:0] sidx;
 reg [127:0] load_s;
 assign bridge_select=bridge_addr[31:24]==8'h12;
 wire aligned=bridge_addr[23:4]==0&&bridge_addr[1:0]==0;
 wire wr_ours=write_req&&write_id==16'd2;
 assign write_ack=hready&&wr_ours&&wseen;
 assign write_ok=write_ack&&wgood;
 assign allow_run=hready&&(lstate==L_IDLE||lstate==L_DONE||lstate==L_BAD);
 assign load_durable=hready&&lstate==L_DONE;
 assign engine_load_begin=sready&&slstate==SL_BEGIN&&!board_ready_sys;
 assign engine_load_word_valid=sready&&slstate==SL_WORD&&!board_ready_sys;
 assign engine_load_end=sready&&slstate==SL_END&&!board_ready_sys;
 assign engine_word_index=sidx;
 assign engine_load_bytes=load_s[127-32*sidx -:32];
 always @(posedge host_clk or posedge clear)begin
  if(clear)begin
   lstate<=L_IDLE;wseen<=0;wgood<=0;load_bad<=0;warmed<=0;load_count<=0;load_h<=0;
   load_req_h<=0;la_meta<=0;la_sync<=0;load_fault<=0;
  end else if(hreset[1])begin
   lstate<=L_IDLE;wseen<=0;wgood<=0;load_bad<=0;warmed<=0;load_count<=0;load_h<=0;
   load_req_h<=0;la_meta<=0;la_sync<=0;load_fault<=0;
  end else begin
   la_meta<=load_ack_s;la_sync<=la_meta;
   if(!wr_ours)begin wseen<=0;wgood<=0;warmed<=1;end
   else if(!wseen)begin
    wseen<=1;warmed<=0;
    if(warmed&&lstate==L_IDLE&&!host_run&&slot2_enabled&&write_size==16)begin
     wgood<=1;lstate<=L_COLLECT;load_bad<=0;load_count<=0;load_h<=0;
    end else begin wgood<=0;load_fault<=1;end
   end
   case(lstate)
    L_COLLECT:begin
     if(bridge_wr&&bridge_select)begin
      if(!aligned||load_count>=4||bridge_addr[3:2]!=load_count[1:0]||allcomplete||host_run)load_bad<=1;
      else begin load_h[127-32*load_count[1:0] -:32]<=bridge_data;load_count<=load_count+1'b1;end
     end
     if((allcomplete&&!wr_ours)||host_run||!slot2_enabled)begin
      if(allcomplete&&!host_run&&slot2_enabled&&!load_bad&&load_count==4&&!(bridge_wr&&bridge_select))begin
       load_req_h<=~load_req_h;lstate<=L_WAIT;
      end else begin lstate<=L_BAD;load_fault<=1;end
     end
    end
    L_WAIT:if(la_sync==load_req_h)lstate<=L_SETTLE;
    L_SETTLE:if(load_success_s)lstate<=L_DONE;else begin lstate<=L_BAD;load_fault<=1;end
    default:;
   endcase
   // Every extra write in this aperture is contained; ignore other apertures.
   if(bridge_wr&&bridge_select&&lstate!=L_COLLECT)load_fault<=1;
  end
 end
 always @(posedge sys_clk or posedge clear)begin
  if(clear)begin
   lr_meta<=0;lr_sync<=0;slstate<=SL_IDLE;load_s<=0;sidx<=0;load_ack_s<=0;load_success_s<=0;
  end else if(sreset[1])begin
   lr_meta<=0;lr_sync<=0;slstate<=SL_IDLE;load_s<=0;sidx<=0;load_ack_s<=0;load_success_s<=0;
  end else begin
   lr_meta<=load_req_h;lr_sync<=lr_meta;
   if(slstate!=SL_IDLE&&board_ready_sys)begin
    load_success_s<=0;load_ack_s<=lr_sync;slstate<=SL_IDLE;
   end else case(slstate)
    SL_IDLE:if(lr_sync!=load_ack_s)slstate<=SL_SETTLE;
    SL_SETTLE:begin load_s<=load_h;sidx<=0;slstate<=SL_BEGIN;end
    SL_BEGIN:slstate<=SL_WORD;
    SL_WORD:if(sidx==3)slstate<=SL_END;else sidx<=sidx+1'b1;
    SL_END:begin load_success_s<=1;load_ack_s<=lr_sync;slstate<=SL_IDLE;end
    default:slstate<=SL_IDLE;
   endcase
  end
 end
 // Upload always obtains a new immutable snapshot, never returns stale cache on
 // fresh request. If timeout occurs, its eventual reply is orphaned; no new
 // request until previous toggle drained. Real donor 0080 returns only 0 or 1.
 localparam [2:0] R_IDLE=0,R_WAIT=1,R_SETTLE=2,R_ACK=3,R_RELEASE=4;
 localparam integer CTW=$clog2(READ_TIMEOUT+1);
 reg [2:0] rstate;
 reg [CTW-1:0] rtimer;
 reg cap_req_h,cap_ack_s,cap_success_s,read_good,snap_h_valid,rarmed;
 reg [127:0] snapshot_s,snapshot_h;
 (* async_reg="true" *) reg ca_meta,ca_sync,cr_meta,cr_sync,el_meta,el_sync;
 localparam [1:0] SC_IDLE=0,SC_FIRE=1,SC_WAIT=2;
 reg [1:0] scstate;
 wire eligible_s=board_ready_sys&&compatible_sys;
 wire rd_ours=read_req&&read_id==16'd2;
 assign read_ack=hready&&rd_ours&&rstate==R_ACK;
 assign read_ok=read_ack&&read_good;
 assign upload_snapshot_valid=hready&&host_run&&slot2_enabled&&el_sync&&snap_h_valid;
 // Continuous data available BEFORE the bridge read strobe (APF SPI prefetch).
 assign bridge_rd_data=bridge_select&&aligned&&upload_snapshot_valid ?
                       snapshot_h[127-32*bridge_addr[3:2] -:32] :32'd0;
 assign engine_capture_request=sready&&scstate==SC_FIRE&&eligible_s;
 always @(posedge host_clk or posedge clear)begin
  if(clear)begin
   rstate<=R_IDLE;rtimer<=0;cap_req_h<=0;ca_meta<=0;ca_sync<=0;el_meta<=0;el_sync<=0;
   read_good<=0;snap_h_valid<=0;snapshot_h<=0;rarmed<=0;
  end else if(hreset[1])begin
   rstate<=R_IDLE;rtimer<=0;cap_req_h<=0;ca_meta<=0;ca_sync<=0;el_meta<=0;el_sync<=0;
   read_good<=0;snap_h_valid<=0;snapshot_h<=0;rarmed<=0;
  end else begin
   ca_meta<=cap_ack_s;ca_sync<=ca_meta;el_meta<=eligible_s;el_sync<=el_meta;
   if(!host_run||!slot2_enabled||!el_sync)begin snap_h_valid<=0;snapshot_h<=0;end
   case(rstate)
    R_IDLE:if(rd_ours)begin
      snap_h_valid<=0;read_good<=0;rtimer<=0;rarmed<=0;
      if(rarmed&&host_run&&slot2_enabled&&el_sync&&allow_run&&ca_sync==cap_req_h)begin
       cap_req_h<=~cap_req_h;rstate<=R_WAIT;
      end else rstate<=R_ACK;
    end else begin rarmed<=1;if(allcomplete)begin snap_h_valid<=0;snapshot_h<=0;end end
    R_WAIT:if(!rd_ours)rstate<=R_IDLE;
       else if(!host_run||!el_sync||!slot2_enabled)rstate<=R_ACK;
       else if(ca_sync==cap_req_h)rstate<=R_SETTLE;
       else if(rtimer==READ_TIMEOUT-1)rstate<=R_ACK;
       else rtimer<=rtimer+1'b1;
    R_SETTLE:begin
     if(cap_success_s&&host_run&&slot2_enabled&&el_sync)begin
      snapshot_h<=snapshot_s;snap_h_valid<=1;read_good<=1;
     end
     rstate<=R_ACK;
    end
    R_ACK: rstate<=R_RELEASE;
    R_RELEASE:if(!rd_ours)rstate<=R_IDLE;
    default:rstate<=R_IDLE;
   endcase
  end
 end
 always @(posedge sys_clk or posedge clear)begin
  if(clear)begin
   cr_meta<=0;cr_sync<=0;cap_ack_s<=0;cap_success_s<=0;snapshot_s<=0;scstate<=SC_IDLE;
  end else if(sreset[1])begin
   cr_meta<=0;cr_sync<=0;cap_ack_s<=0;cap_success_s<=0;snapshot_s<=0;scstate<=SC_IDLE;
  end else begin
   cr_meta<=cap_req_h;cr_sync<=cr_meta;
   case(scstate)
    SC_IDLE:if(cr_sync!=cap_ack_s)begin
      if(eligible_s)scstate<=SC_FIRE;
      else begin cap_success_s<=0;cap_ack_s<=cr_sync;end
    end
    SC_FIRE:if(eligible_s)scstate<=SC_WAIT;
       else begin cap_success_s<=0;cap_ack_s<=cr_sync;scstate<=SC_IDLE;end
    SC_WAIT:if(!eligible_s)begin cap_success_s<=0;cap_ack_s<=cr_sync;scstate<=SC_IDLE;end
       else if(engine_capture_complete&&engine_save_ready)begin
        snapshot_s<=engine_save_record;cap_success_s<=1;cap_ack_s<=cr_sync;scstate<=SC_IDLE;
       end
    default:scstate<=SC_IDLE;
   endcase
  end
 end
endmodule


