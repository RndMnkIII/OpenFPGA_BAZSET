// SPDX-License-Identifier: GPL-3.0-only
// Four protected 8-byte lines per ADPCM voice, plus two control lines.
// Playback cadence and voice-start timing are never stalled; preload/lookahead
// are opportunistic cache service only. Each voice owns its four slots, so a
// refill can never evict another voice.
module brap_pocket_okicache_mlab #(parameter int SDR_AW=25) (
 input wire clk,input wire rst,input wire [23:0] req_addr,
 input wire req_adpcm,input wire adpcm_capture,input wire [1:0] req_voice,
 input wire [23:0] preload_addr,input wire [3:0] preload_mask,output logic preload_ready,
 input wire [SDR_AW:1] base_addr,
 output logic [7:0] req_data,output logic ready,output logic sdr_req,
 output logic [SDR_AW:1] sdr_addr,input wire sdr_ack,input wire [63:0] sdr_dout,
 output logic [15:0] dbg_bad_count, output logic [15:0] dbg_max_wait,
 output logic [23:0] dbg_first_bad_addr, output logic [1:0] dbg_first_bad_voice,
 output logic dbg_bad_sticky, output logic [3:0] dbg_resident,
 output logic [15:0] dbg_adpcm_count, output logic [15:0] dbg_ctrl_miss, output logic [23:0] dbg_last_addr);

 logic [20:0] tag[0:17]; logic [17:0] valid;
 // 18 logical slots in four 32x16 async-read MLABs. Exact donor hit/tag
 // policy retained. Latest fill forwarding eliminates mixed-port ambiguity.
 wire [63:0] line_q;
 logic [63:0] last_data;
 logic [4:0] last_slot;
 logic last_valid;
 wire fill_we = !rst && waiting && sdr_ack;
 always_ff @(posedge clk) begin
   if(rst) last_valid <= 1'b0;
   else if(fill_we) begin
     last_valid <= 1'b1; last_slot <= fill_slot; last_data <= sdr_dout;
   end
 end
 genvar lane;
 generate
 for(lane=0;lane<4;lane=lane+1) begin : cache_mlab
   altdpram #(.width(16),.widthad(5),.numwords(32),
     .intended_device_family("Cyclone V"),.ram_block_type("MLAB"),
     .lpm_type("altdpram"),.use_eab("ON"),
     .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
     .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),
     .outdata_reg("UNREGISTERED"),.read_during_write_mode_mixed_ports("DONT_CARE"),
     .width_byteena(1)) cache_ram(
     .wren(fill_we),.data(sdr_dout[16*lane+:16]),
     .wraddress(fill_slot),.inclock(clk),.inclocken(1'b1),
     .rden(1'b1),.rdaddress(hit_idx),.wraddressstall(1'b0),
     .rdaddressstall(1'b0),.byteena(1'b1),.outclock(clk),
     .outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(line_q[16*lane+:16]));
 end
 endgenerate
 wire [63:0] selected_line = last_valid && last_slot==hit_idx ? last_data : line_q;
 assign req_data = hit ? selected_line[{req_addr[2:0],3'b000}+:8] : 8'h00;
 logic waiting,req_rearm,fill_ahead; logic [4:0] fill_slot; logic [20:0] fill_tag;
 logic ctrl_repl; logic [3:0] ahead_pending; logic [20:0] ahead_tag[0:3]; logic [1:0] ahead_depth[0:3];
 logic hit; logic [4:0] hit_idx,base_slot,demand_slot;
 logic preload_missing; logic [1:0] preload_voice; logic [4:0] preload_slot;
 logic ahead_any,ahead_hit,ahead_rebase; logic [1:0] ahead_voice; logic [4:0] ahead_slot; logic [20:0] ahead_target;
 integer i,j;
 logic req_adpcm_d; logic [15:0] wait_age;

 function automatic [4:0] vs(input logic [1:0] v,input logic [1:0] n);
  vs = {1'b0,v,n};
 endfunction

 // A voice streams monotonically inside one phrase, but a new phrase can jump
 // anywhere in ROM. Numeric-lowest-tag replacement is therefore NOT an age
 // policy: after a backward jump it selects the freshly fetched current line
 // and the ahead prefetch immediately evicts it. Protect the active four-line
 // runway [current..current+3] instead and only replace stale lines outside it.
 function automatic logic in_runway(input logic [20:0] t,input logic [20:0] b);
  in_runway = (t >= b) && (t <= (b + 21'd3));
 endfunction

 always_comb begin
  base_slot=vs(req_voice,2'd0); hit=1'b0; hit_idx=5'd0;
  if(req_adpcm) begin
   if(valid[vs(req_voice,0)] && tag[vs(req_voice,0)]==req_addr[23:3]) begin hit=1;hit_idx=vs(req_voice,0);end
   else if(valid[vs(req_voice,1)] && tag[vs(req_voice,1)]==req_addr[23:3]) begin hit=1;hit_idx=vs(req_voice,1);end
   else if(valid[vs(req_voice,2)] && tag[vs(req_voice,2)]==req_addr[23:3]) begin hit=1;hit_idx=vs(req_voice,2);end
   else if(valid[vs(req_voice,3)] && tag[vs(req_voice,3)]==req_addr[23:3]) begin hit=1;hit_idx=vs(req_voice,3);end
  end else begin
   if(valid[16] && tag[16]==req_addr[23:3]) begin hit=1;hit_idx=16;end
   else if(valid[17] && tag[17]==req_addr[23:3]) begin hit=1;hit_idx=17;end
  end
  ready=hit;

  preload_missing=1'b0; preload_voice=0;
  for(i=0;i<4;i=i+1) if(preload_mask[i] && !preload_missing) begin
   if(!((valid[vs(i[1:0],0)] && tag[vs(i[1:0],0)]==preload_addr[23:3]) ||
        (valid[vs(i[1:0],1)] && tag[vs(i[1:0],1)]==preload_addr[23:3]) ||
        (valid[vs(i[1:0],2)] && tag[vs(i[1:0],2)]==preload_addr[23:3]) ||
        (valid[vs(i[1:0],3)] && tag[vs(i[1:0],3)]==preload_addr[23:3]))) begin
    preload_missing=1'b1; preload_voice=i[1:0];
   end
  end
  preload_ready=(preload_mask==0)||!preload_missing;
  // Phrase-start preload uses the same protected runway rule as demand/ahead.
  // When full, preserve any line already useful to the new phrase and evict
  // the first stale line outside preload_base..preload_base+3.
  preload_slot=vs(preload_voice,0);
  if(!valid[vs(preload_voice,0)]) preload_slot=vs(preload_voice,0);
  else if(!valid[vs(preload_voice,1)]) preload_slot=vs(preload_voice,1);
  else if(!valid[vs(preload_voice,2)]) preload_slot=vs(preload_voice,2);
  else if(!valid[vs(preload_voice,3)]) preload_slot=vs(preload_voice,3);
  else begin
   if(!in_runway(tag[vs(preload_voice,0)],preload_addr[23:3])) preload_slot=vs(preload_voice,0);
   else if(!in_runway(tag[vs(preload_voice,1)],preload_addr[23:3])) preload_slot=vs(preload_voice,1);
   else if(!in_runway(tag[vs(preload_voice,2)],preload_addr[23:3])) preload_slot=vs(preload_voice,2);
   else if(!in_runway(tag[vs(preload_voice,3)],preload_addr[23:3])) preload_slot=vs(preload_voice,3);
  end

  demand_slot=req_adpcm ? vs(req_voice,0) : (ctrl_repl ? 5'd17:5'd16);
  if(req_adpcm) begin
   if(!valid[vs(req_voice,0)]) demand_slot=vs(req_voice,0);
   else if(!valid[vs(req_voice,1)]) demand_slot=vs(req_voice,1);
   else if(!valid[vs(req_voice,2)]) demand_slot=vs(req_voice,2);
   else if(!valid[vs(req_voice,3)]) demand_slot=vs(req_voice,3);
   else begin
    // Current line is absent. With four unique slots, at least one resident
    // tag must lie outside the desired current..current+3 runway. Evict that
    // stale line, never a useful future line merely because its address is low.
    demand_slot=vs(req_voice,0);
    if(!in_runway(tag[vs(req_voice,0)],req_addr[23:3])) demand_slot=vs(req_voice,0);
    else if(!in_runway(tag[vs(req_voice,1)],req_addr[23:3])) demand_slot=vs(req_voice,1);
    else if(!in_runway(tag[vs(req_voice,2)],req_addr[23:3])) demand_slot=vs(req_voice,2);
    else if(!in_runway(tag[vs(req_voice,3)],req_addr[23:3])) demand_slot=vs(req_voice,3);
   end
  end

  ahead_any=|ahead_pending;
  ahead_voice=ahead_pending[0]?2'd0:ahead_pending[1]?2'd1:ahead_pending[2]?2'd2:2'd3;
  // If this voice has just hit a different current line, ahead_tag is still
  // the previous line until the sequential update below. Do not launch one
  // stale previous-runway prefetch in that single rebase clock.
  ahead_rebase=ahead_any && req_adpcm && hit && (ahead_voice==req_voice) &&
               (ahead_tag[req_voice] != req_addr[23:3]);
  ahead_target=ahead_tag[ahead_voice]+{{19{1'b0}},ahead_depth[ahead_voice]};
  ahead_hit=(valid[vs(ahead_voice,0)]&&tag[vs(ahead_voice,0)]==ahead_target) ||
            (valid[vs(ahead_voice,1)]&&tag[vs(ahead_voice,1)]==ahead_target) ||
            (valid[vs(ahead_voice,2)]&&tag[vs(ahead_voice,2)]==ahead_target) ||
            (valid[vs(ahead_voice,3)]&&tag[vs(ahead_voice,3)]==ahead_target);
  // Diagnostic runway coverage, not mere physical-slot occupancy.
  // During an ADPCM phase use the exact requested line. During the six
  // control slots keep displaying the most recently tracked line for that
  // voice so screenshots remain meaningful.
  for(i=0;i<4;i=i+1) begin
   dbg_resident[i] =
      (valid[vs(req_voice,0)] && tag[vs(req_voice,0)] == ((req_adpcm ? req_addr[23:3] : ahead_tag[req_voice]) + {{19{1'b0}},i[1:0]})) ||
      (valid[vs(req_voice,1)] && tag[vs(req_voice,1)] == ((req_adpcm ? req_addr[23:3] : ahead_tag[req_voice]) + {{19{1'b0}},i[1:0]})) ||
      (valid[vs(req_voice,2)] && tag[vs(req_voice,2)] == ((req_adpcm ? req_addr[23:3] : ahead_tag[req_voice]) + {{19{1'b0}},i[1:0]})) ||
      (valid[vs(req_voice,3)] && tag[vs(req_voice,3)] == ((req_adpcm ? req_addr[23:3] : ahead_tag[req_voice]) + {{19{1'b0}},i[1:0]}));
  end
  ahead_slot=vs(ahead_voice,0);
  if(!valid[vs(ahead_voice,0)]) ahead_slot=vs(ahead_voice,0);
  else if(!valid[vs(ahead_voice,1)]) ahead_slot=vs(ahead_voice,1);
  else if(!valid[vs(ahead_voice,2)]) ahead_slot=vs(ahead_voice,2);
  else if(!valid[vs(ahead_voice,3)]) ahead_slot=vs(ahead_voice,3);
  else begin
   // Prefetch must never evict the line currently feeding this voice. Pick a
   // stale line outside current..current+3. If duplicates somehow consume all
   // four slots, the fallback still avoids the current base tag when possible.
   ahead_slot=vs(ahead_voice,0);
   if(!in_runway(tag[vs(ahead_voice,0)],ahead_tag[ahead_voice])) ahead_slot=vs(ahead_voice,0);
   else if(!in_runway(tag[vs(ahead_voice,1)],ahead_tag[ahead_voice])) ahead_slot=vs(ahead_voice,1);
   else if(!in_runway(tag[vs(ahead_voice,2)],ahead_tag[ahead_voice])) ahead_slot=vs(ahead_voice,2);
   else if(!in_runway(tag[vs(ahead_voice,3)],ahead_tag[ahead_voice])) ahead_slot=vs(ahead_voice,3);
   else if(tag[vs(ahead_voice,0)]==ahead_tag[ahead_voice]) ahead_slot=vs(ahead_voice,1);
  end
 end

 always_ff @(posedge clk) begin
  if(rst) begin
   valid<=0;waiting<=0;req_rearm<=0;fill_ahead<=0;fill_slot<=0;fill_tag<=0;sdr_req<=0;sdr_addr<=0;
   ctrl_repl<=0;ahead_pending<=0; for(j=0;j<4;j=j+1) begin ahead_tag[j]<=0; ahead_depth[j]<=2'd1; end
   dbg_bad_count<=0; dbg_max_wait<=0; dbg_first_bad_addr<=0; dbg_first_bad_voice<=0;
   dbg_bad_sticky<=0; req_adpcm_d<=0; wait_age<=0; dbg_adpcm_count<=0; dbg_ctrl_miss<=0; dbg_last_addr<=0;
  end else begin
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
   if(req_adpcm&&hit) begin
    if(ahead_tag[req_voice] != req_addr[23:3]) begin ahead_tag[req_voice]<=req_addr[23:3]; ahead_depth[req_voice]<=2'd1; end
    ahead_pending[req_voice]<=1'b1;
   end
   // SDRAM mailbox is rising-edge triggered. After ACK, force one full
   // low cycle on sdr_req before allowing another fill request.
   if(req_rearm) req_rearm <= 1'b0;
   if(!waiting && !req_rearm) begin
    if(!hit) begin
     fill_tag<=req_addr[23:3];fill_slot<=demand_slot;fill_ahead<=0;
     sdr_addr<=SDR_AW'(base_addr+SDR_AW'({req_addr[23:3],2'b00}));sdr_req<=1;waiting<=1;
    end else if(preload_missing) begin
     fill_tag<=preload_addr[23:3];fill_slot<=preload_slot;fill_ahead<=0;
     sdr_addr<=SDR_AW'(base_addr+SDR_AW'({preload_addr[23:3],2'b00}));sdr_req<=1;waiting<=1;
    end else if(ahead_any && !ahead_rebase) begin
     if(ahead_hit) begin
      if(ahead_depth[ahead_voice] == 2'd3) begin ahead_pending[ahead_voice]<=0; ahead_depth[ahead_voice]<=2'd1; end
      else ahead_depth[ahead_voice]<=ahead_depth[ahead_voice]+1'b1;
     end else begin
      fill_tag<=ahead_target;fill_slot<=ahead_slot;fill_ahead<=1;
      sdr_addr<=SDR_AW'(base_addr+SDR_AW'({ahead_target,2'b00}));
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

