// SPDX-License-Identifier: GPL-3.0-only
// Four protected 8-byte lines per ADPCM voice, plus two control lines.
// Playback cadence and voice-start timing are never stalled; preload/lookahead
// are opportunistic cache service only. Each voice owns its four slots, so a
// refill can never evict another voice.
module gp2_pocket_okicache_p009 #(parameter int SDR_AW=25, parameter int ADDR_BITS=24) (
 input wire clk,input wire rst,input wire [23:0] req_addr,
 input wire req_adpcm,input wire adpcm_capture,input wire [1:0] req_voice,
 input wire [23:0] preload_addr,input wire [3:0] preload_mask,output logic preload_ready,
 input wire [SDR_AW:1] base_addr,
 output logic [7:0] req_data,output logic ready,output logic sdr_req,
 output logic [SDR_AW:1] sdr_addr,input wire sdr_ack,input wire [63:0] sdr_dout
`ifdef BW_SIM_DIAGNOSTICS
 , output logic [15:0] dbg_bad_count, output logic [15:0] dbg_max_wait,
 output logic [23:0] dbg_first_bad_addr, output logic [1:0] dbg_first_bad_voice,
 output logic dbg_bad_sticky, output logic [3:0] dbg_resident,
 output logic [15:0] dbg_adpcm_count, output logic [15:0] dbg_ctrl_miss, output logic [23:0] dbg_last_addr
`endif
);

 logic [ADDR_BITS-4:0] tag[0:17]; logic [17:0] valid;
 // The entire burst is committed on one edge. One wide memory expresses
 // identical port geometry and enables width packing, unlike 8 isolated RAMs.
 wire [63:0] line_read;
 logic waiting,req_rearm,fill_ahead; logic [4:0] fill_slot; logic [ADDR_BITS-4:0] fill_tag;
 logic ctrl_repl; logic [3:0] ahead_pending; logic [ADDR_BITS-4:0] ahead_tag[0:3]; logic [1:0] ahead_depth[0:3];
 logic hit; logic [4:0] hit_idx,base_slot,selected_slot;
 logic preload_missing; logic [1:0] preload_voice; 
 logic ahead_any,ahead_hit,ahead_rebase; logic [1:0] ahead_voice;  logic [ADDR_BITS-4:0] ahead_target;
 logic [1:0] selected_voice;
 // The ahead-hit result is only consumed when the arbitration selected the
 // ahead voice. Share the selected replacement metadata read port there.
 logic [ADDR_BITS-4:0] selected_tag[0:3];
 logic [3:0] selected_valid;

 logic [ADDR_BITS-4:0] selected_base,launch_tag;
 logic [SDR_AW:1] launch_addr;
 integer i,j;
 `ifdef BW_SIM_DIAGNOSTICS
 logic req_adpcm_d; logic [15:0] wait_age;
`endif

 gp2_oki_payload_mlab_p009 payload(.clk(clk),.rst(rst),.write_en(waiting&&sdr_ack),
  .write_addr(fill_slot),.read_addr(hit_idx),.write_data(sdr_dout),.read_data(line_read));
 function automatic [4:0] vs(input logic [1:0] v,input logic [1:0] n);
  vs = {1'b0,v,n};
 endfunction

 // A voice streams monotonically inside one phrase, but a new phrase can jump
 // anywhere in ROM. Numeric-lowest-tag replacement is therefore NOT an age
 // policy: after a backward jump it selects the freshly fetched current line
 // and the ahead prefetch immediately evicts it. Protect the active four-line
 // runway [current..current+3] instead and only replace stale lines outside it.
 // Shared upper-word range: four adjacent tags can span at most two
 // groups of four. Preserve the original empty range on 21-bit wrap.
 function automatic logic in_runway(input logic [ADDR_BITS-4:0] t,input logic [ADDR_BITS-4:0] b,input logic [ADDR_BITS-6:0] next_high,input logic wrap_range);
  in_runway = !wrap_range && ((t[ADDR_BITS-4:2]==b[ADDR_BITS-4:2] && t[1:0]>=b[1:0]) ||
                  (t[ADDR_BITS-4:2]==next_high && t[1:0]<b[1:0]));
 endfunction

 logic [ADDR_BITS-6:0] selected_next_high;
 logic selected_wrap;

`ifdef BW_SIM_DIAGNOSTICS
 wire [ADDR_BITS-4:0] diag_base=req_adpcm?req_addr[ADDR_BITS-1:3]:ahead_tag[req_voice];
 wire [ADDR_BITS-6:0] diag_next_high=diag_base[ADDR_BITS-4:2]+1'b1;
 function automatic [3:0] resident_onehot(input logic [ADDR_BITS-4:0] t,input logic [ADDR_BITS-4:0] b,input logic [ADDR_BITS-6:0] next_high);
  reg [1:0] offset;
  begin
   offset=t[1:0]-b[1:0];
   resident_onehot=(t[ADDR_BITS-4:2]==(t[1:0]<b[1:0]?next_high:b[ADDR_BITS-4:2])) ? (4'b0001<<offset) : 4'b0000;
  end
 endfunction
`endif
 assign req_data=hit ? line_read[{req_addr[2:0],3'b000} +: 8] : 8'h00;
 always_comb begin
  base_slot=vs(req_voice,2'd0); hit=1'b0; hit_idx=5'd0;
  if(req_adpcm) begin
   if(valid[vs(req_voice,0)] && tag[vs(req_voice,0)]==req_addr[ADDR_BITS-1:3]) begin hit=1;hit_idx=vs(req_voice,0);end
   else if(valid[vs(req_voice,1)] && tag[vs(req_voice,1)]==req_addr[ADDR_BITS-1:3]) begin hit=1;hit_idx=vs(req_voice,1);end
   else if(valid[vs(req_voice,2)] && tag[vs(req_voice,2)]==req_addr[ADDR_BITS-1:3]) begin hit=1;hit_idx=vs(req_voice,2);end
   else if(valid[vs(req_voice,3)] && tag[vs(req_voice,3)]==req_addr[ADDR_BITS-1:3]) begin hit=1;hit_idx=vs(req_voice,3);end
  end else begin
   if(valid[16] && tag[16]==req_addr[ADDR_BITS-1:3]) begin hit=1;hit_idx=16;end
   else if(valid[17] && tag[17]==req_addr[ADDR_BITS-1:3]) begin hit=1;hit_idx=17;end
  end
  ready=hit;

  preload_missing=1'b0; preload_voice=0;
  for(i=0;i<4;i=i+1) if(preload_mask[i] && !preload_missing) begin
   if(!((valid[vs(i[1:0],0)] && tag[vs(i[1:0],0)]==preload_addr[ADDR_BITS-1:3]) ||
        (valid[vs(i[1:0],1)] && tag[vs(i[1:0],1)]==preload_addr[ADDR_BITS-1:3]) ||
        (valid[vs(i[1:0],2)] && tag[vs(i[1:0],2)]==preload_addr[ADDR_BITS-1:3]) ||
        (valid[vs(i[1:0],3)] && tag[vs(i[1:0],3)]==preload_addr[ADDR_BITS-1:3]))) begin
    preload_missing=1'b1; preload_voice=i[1:0];
   end
  end
  preload_ready=(preload_mask==0)||!preload_missing;
  ahead_any=|ahead_pending;
  ahead_voice=ahead_pending[0]?2'd0:ahead_pending[1]?2'd1:ahead_pending[2]?2'd2:2'd3;
  // If this voice has just hit a different current line, ahead_tag is still
  // the previous line until the sequential update below. Do not launch one
  // stale previous-runway prefetch in that single rebase clock.
  ahead_rebase=ahead_any && req_adpcm && hit && (ahead_voice==req_voice) &&
               (ahead_tag[req_voice] != req_addr[ADDR_BITS-1:3]);
  ahead_target=ahead_tag[ahead_voice]+{{(ADDR_BITS-5){1'b0}},ahead_depth[ahead_voice]};

`ifdef BW_SIM_DIAGNOSTICS
  // Diagnostic runway coverage, not mere physical-slot occupancy.
  // During an ADPCM phase use the exact requested line. During the six
  // control slots keep displaying the most recently tracked line for that
  // voice so screenshots remain meaningful.
  dbg_resident=4'b0000;
  for(i=0;i<4;i=i+1) begin
   if(valid[vs(req_voice,i[1:0])])
     dbg_resident=dbg_resident|resident_onehot(tag[vs(req_voice,i[1:0])],diag_base,diag_next_high);
  end
`endif
  // Exactly one refill may be launched per cycle. Compute its replacement
  // policy once, after the original demand > preload > ahead arbitration.
  selected_voice=!hit?req_voice:preload_missing?preload_voice:ahead_voice;
  selected_tag[0]=tag[vs(selected_voice,0)];
  selected_tag[1]=tag[vs(selected_voice,1)];
  selected_tag[2]=tag[vs(selected_voice,2)];
  selected_tag[3]=tag[vs(selected_voice,3)];
  selected_valid={valid[vs(selected_voice,3)],valid[vs(selected_voice,2)],
                  valid[vs(selected_voice,1)],valid[vs(selected_voice,0)]};
  ahead_hit=(selected_valid[0]&&selected_tag[0]==ahead_target) ||
            (selected_valid[1]&&selected_tag[1]==ahead_target) ||
            (selected_valid[2]&&selected_tag[2]==ahead_target) ||
            (selected_valid[3]&&selected_tag[3]==ahead_target);
  selected_base=!hit?req_addr[ADDR_BITS-1:3]:preload_missing?preload_addr[ADDR_BITS-1:3]:ahead_tag[ahead_voice];
  selected_next_high=selected_base[ADDR_BITS-4:2]+1'b1;
  selected_wrap=(&selected_base[ADDR_BITS-4:2]) && (|selected_base[1:0]);
  selected_slot=vs(selected_voice,0);
  if(!hit&&!req_adpcm) selected_slot=ctrl_repl?5'd17:5'd16;
  else if(!selected_valid[0]) selected_slot=vs(selected_voice,0);
  else if(!selected_valid[1]) selected_slot=vs(selected_voice,1);
  else if(!selected_valid[2]) selected_slot=vs(selected_voice,2);
  else if(!selected_valid[3]) selected_slot=vs(selected_voice,3);
  else if(!in_runway(selected_tag[0],selected_base,selected_next_high,selected_wrap)) selected_slot=vs(selected_voice,0);
  else if(!in_runway(selected_tag[1],selected_base,selected_next_high,selected_wrap)) selected_slot=vs(selected_voice,1);
  else if(!in_runway(selected_tag[2],selected_base,selected_next_high,selected_wrap)) selected_slot=vs(selected_voice,2);
  else if(!in_runway(selected_tag[3],selected_base,selected_next_high,selected_wrap)) selected_slot=vs(selected_voice,3);
  else if(hit&&!preload_missing&&selected_tag[0]==selected_base) selected_slot=vs(selected_voice,1);
  launch_tag=!hit?req_addr[ADDR_BITS-1:3]:preload_missing?preload_addr[ADDR_BITS-1:3]:ahead_target;
  launch_addr=SDR_AW'(base_addr+SDR_AW'({launch_tag,2'b00}));

 end

 always_ff @(posedge clk) begin
  if(rst) begin
   valid<=0;waiting<=0;req_rearm<=0;fill_ahead<=0;fill_slot<=0;fill_tag<=0;sdr_req<=0;sdr_addr<=0;
   ctrl_repl<=0;ahead_pending<=0; for(j=0;j<4;j=j+1) begin ahead_tag[j]<=0; ahead_depth[j]<=2'd1; end
`ifdef BW_SIM_DIAGNOSTICS
   dbg_bad_count<=0; dbg_max_wait<=0; dbg_first_bad_addr<=0; dbg_first_bad_voice<=0;
   dbg_bad_sticky<=0; req_adpcm_d<=0; wait_age<=0; dbg_adpcm_count<=0; dbg_ctrl_miss<=0; dbg_last_addr<=0;
`endif
  end else begin
`ifdef BW_SIM_DIAGNOSTICS
   req_adpcm_d <= req_adpcm;
   if(adpcm_capture) dbg_adpcm_count <= dbg_adpcm_count + 1'b1; // wrapping heartbeat
   if(!req_adpcm && !hit && !waiting) begin if(dbg_ctrl_miss!=16'hffff) dbg_ctrl_miss<=dbg_ctrl_miss+1'b1; end
   if(waiting) begin
    if(wait_age != 16'hffff) wait_age <= wait_age + 1'b1;
   end else wait_age <= 0;
   if(waiting && sdr_ack && wait_age > dbg_max_wait) dbg_max_wait <= wait_age;
   if(adpcm_capture && !hit) begin
    dbg_last_addr <= req_addr;
    if(dbg_bad_count != 16'hffff) dbg_bad_count <= dbg_bad_count + 1'b1;
    if(!dbg_bad_sticky) begin dbg_first_bad_addr<=req_addr; dbg_first_bad_voice<=req_voice; end
    dbg_bad_sticky<=1'b1;
   end
`endif
   if(req_adpcm&&hit) begin
    if(ahead_tag[req_voice] != req_addr[ADDR_BITS-1:3]) begin ahead_tag[req_voice]<=req_addr[ADDR_BITS-1:3]; ahead_depth[req_voice]<=2'd1; end
    ahead_pending[req_voice]<=1'b1;
   end
   // SDRAM mailbox is rising-edge triggered. After ACK, force one full
   // low cycle on sdr_req before allowing another fill request.
   if(req_rearm) req_rearm <= 1'b0;
   if(!waiting && !req_rearm) begin
    if(!hit) begin
     fill_tag<=req_addr[ADDR_BITS-1:3];fill_slot<=selected_slot;fill_ahead<=0;
     sdr_addr<=launch_addr;sdr_req<=1;waiting<=1;
    end else if(preload_missing) begin
     fill_tag<=preload_addr[ADDR_BITS-1:3];fill_slot<=selected_slot;fill_ahead<=0;
     sdr_addr<=launch_addr;sdr_req<=1;waiting<=1;
    end else if(ahead_any && !ahead_rebase) begin
     if(ahead_hit) begin
      if(ahead_depth[ahead_voice] == 2'd3) begin ahead_pending[ahead_voice]<=0; ahead_depth[ahead_voice]<=2'd1; end
      else ahead_depth[ahead_voice]<=ahead_depth[ahead_voice]+1'b1;
     end else begin
      fill_tag<=ahead_target;fill_slot<=selected_slot;fill_ahead<=1;
      sdr_addr<=launch_addr;
      sdr_req<=1;waiting<=1;
      if(ahead_depth[ahead_voice] == 2'd3) begin ahead_pending[ahead_voice]<=0; ahead_depth[ahead_voice]<=2'd1; end
      else ahead_depth[ahead_voice]<=ahead_depth[ahead_voice]+1'b1;
     end
    end
   end
   if(waiting&&sdr_ack) begin
    tag[fill_slot]<=fill_tag;valid[fill_slot]<=1;sdr_req<=0;waiting<=0;req_rearm<=1'b1;
    if(fill_slot>=16) ctrl_repl<=~ctrl_repl;
    if(!fill_ahead&&fill_slot<16) begin
     ahead_tag[fill_slot[3:2]]<=fill_tag; ahead_depth[fill_slot[3:2]]<=2'd1; ahead_pending[fill_slot[3:2]]<=1;
    end
   end
  end
 end
endmodule

