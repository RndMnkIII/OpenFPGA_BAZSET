// SPDX-License-Identifier: GPL-3.0-or-later
// BAZSET P517 experimental immutable page cache. Architectural inspiration:
// EmDav openFPGA-CPS3 v0.1.0 third_tail_cache (4 KiB pages, M10K,
// bundled-data toggle CDC). Independently implemented line/stream interface.
// No Pocket production integration. Host adapter owns APF read and abort drain.
module p517_sd_page_cache #(
 parameter integer LINE_ADDR_WIDTH=17,
 parameter bit RETRY_ENABLE=1,
 parameter logic [31:0] ROM_BASE=32'h04e80020
) (
 input logic host_clk,game_clk,reset,
 input logic request,
 input logic [LINE_ADDR_WIDTH-1:0] line_addr,
 output logic valid,
 output logic [127:0] data,
 output logic resp_error,busy,fault,
 output logic fill_request,
 output logic [31:0] fill_offset,
 input logic fill_idle,fill_wr,
 input logic [9:0] fill_word_index,
 input logic [31:0] fill_data,
 input logic fill_done,fill_error
);
 localparam integer TAG_W=LINE_ADDR_WIDTH-7;
 // Four independently tagged 2 KiB sectors; same 8 KiB BRAM capacity.
 // APF still supplies and CRC-checks the entire 4 KiB page.
 (* ramstyle="M10K, no_rw_check" *) logic [31:0] words[0:2047];
 // Asynchronous assertion, local synchronized deassertion.
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [2:0] host_rs,game_rs;
 always_ff @(posedge host_clk or posedge reset)
  if(reset) host_rs<=3'b111; else host_rs<={host_rs[1:0],1'b0};
 always_ff @(posedge game_clk or posedge reset)
  if(reset) game_rs<=3'b111; else game_rs<={game_rs[1:0],1'b0};
 wire host_rst=host_rs[2],game_rst=game_rs[2];
 // The demand tuple {tag,way} stays frozen until the synchronized response
 // toggle arrives. The response error is likewise held through synchronization.
 logic demand,publish,host_error;
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [2:0] demand_sync,publish_sync;
 always_ff @(posedge host_clk or posedge host_rst)
  if(host_rst) demand_sync<=0; else demand_sync<={demand_sync[1:0],demand};
 always_ff @(posedge game_clk or posedge game_rst)
  if(game_rst) publish_sync<=0; else publish_sync<={publish_sync[1:0],publish};
 logic [TAG_W-1:0] demand_tag;
 logic [TAG_W-1:0] tags[0:3];
 logic [3:0] resident,hit;
 logic [1:0] way,age[0:3],victim,hit_way;
 logic [6:0] line_in_page;
 logic [2:0] beat;
 logic [31:0] read_word;
 always_comb begin
  for(int i=0;i<4;i++)hit[i]=resident[i]&&(tags[i]==demand_tag);
  hit_way=hit[0]?2'd0:hit[1]?2'd1:hit[2]?2'd2:2'd3;
  victim=!resident[0]?2'd0:!resident[1]?2'd1:!resident[2]?2'd2:!resident[3]?2'd3:
   age[0]==3?2'd0:age[1]==3?2'd1:age[2]==3?2'd2:2'd3;
 end
 typedef enum logic [2:0] {G_IDLE,G_LOOKUP,G_FILL,G_COMMIT,G_READ,G_RELEASE} gstate_t;
 gstate_t game_state;
 logic game_error;
 assign busy=(game_state!=G_IDLE);
 // Single synchronous read port. No read/write to same active page: game
 // reads only resident pages and after host completion has crossed CDC.
 always_ff @(posedge game_clk)
  if(!game_rst && game_state==G_READ && beat<3'd4)
   read_word<=words[{way,line_in_page,beat[1:0]}];
 always_ff @(posedge game_clk)if(!game_rst&&game_state==G_READ)begin
   case(beat)
    3'd1:data[31:0]<=read_word;
    3'd2:data[63:32]<=read_word;
    3'd3:data[95:64]<=read_word;
    3'd4:data[127:96]<=read_word;
    default:;
   endcase
 end
 // Private request tuple is invisible until the admitted IDLE->LOOKUP
 // edge. Capture in IDLE independent of runtime request/permit; actual
 // admission, demand toggle and valid remain original. Once LOOKUP starts
 // this tuple is held through FILL/COMMIT/READ/RELEASE exactly as before.
 // The host captures only an outstanding synchronized demand, never idle.
 always_ff @(posedge game_clk or posedge game_rst) begin
  if(game_rst)begin demand_tag<=0;line_in_page<=0;end
  else if(game_state==G_IDLE)begin
   line_in_page<=line_addr[6:0];demand_tag<=line_addr[LINE_ADDR_WIDTH-1:7];
  end
 end
 always_ff @(posedge game_clk or posedge game_rst) begin
  if(game_rst) begin
   game_state<=G_IDLE;resident<=0;way<=0;
   for(int i=0;i<4;i++)begin tags[i]<=0;age[i]<=2'(i);end
   demand<=0;beat<=0;
   valid<=0;resp_error<=0;fault<=0;game_error<=0;
  end else begin
   valid<=0;resp_error<=0;
   case(game_state)
    G_IDLE: if(request) begin
     beat<=0;game_state<=G_LOOKUP;
    end
    G_LOOKUP: begin
     if(|hit)begin
      way<=hit_way;
      for(int i=0;i<4;i++)begin
       if(i==int'(hit_way))age[i]<=0;
       else if(age[i]<age[hit_way])age[i]<=age[i]+2'd1;
      end
      game_state<=G_READ;
     end else begin
      way<=victim;resident[victim]<=0;
      demand<=~demand;game_state<=G_FILL;
     end
    end
    G_FILL: if(publish_sync[2]==demand) begin
     // Held error bundle: sample into a single game-domain endpoint.
     game_error<=host_error;game_state<=G_COMMIT;
    end
    G_COMMIT: begin
     if(game_error)begin
      // Error response is completed, not a silent permanent busy.
      // Victim is invalid: no partially written or stale bytes visible.
      fault<=1;resp_error<=1;valid<=1;game_state<=G_RELEASE;
     end else begin
      resident[way]<=1;tags[way]<=demand_tag;
      for(int i=0;i<4;i++)begin
       if(i==int'(way))age[i]<=0;
       else if(age[i]<age[way])age[i]<=age[i]+2'd1;
      end
      beat<=0;game_state<=G_READ;
     end
    end
    G_READ: begin
     // Four 32-bit reads pipelined to one atomic little-byte-order 128-bit line.
     if(beat==3'd4)begin valid<=1;game_state<=G_RELEASE;end
     beat<=beat+3'd1;
    end
    G_RELEASE: if(!request)game_state<=G_IDLE;
    default: game_state<=G_IDLE;
   endcase
  end
 end
 // Host side only accepts fresh fill stream when adapter has drained previous
 // transactions and signalled fill_idle. It verifies count, ascending indexes
 // and final status even if last word and fill_done are simultaneous.
 // Word order/count verified by upstream transport and CRC guard.
 logic [1:0] host_way;
 logic host_half;
 typedef enum logic [1:0] {H_IDLE,H_FILL,H_RETRY_WAIT} hstate_t;
 logic retried;
 logic [7:0] retry_wait;
 hstate_t host_state;
 assign fill_request=(host_state==H_FILL);
 wire good_write=(!host_rst && host_state==H_FILL && fill_wr && fill_word_index[9]==host_half);
 always_ff @(posedge host_clk)
  if(good_write)words[{host_way,fill_word_index[8:0]}]<=fill_data;
 always_ff @(posedge host_clk or posedge host_rst) begin
  if(host_rst)begin
   host_state<=H_IDLE;host_way<=0;host_half<=0;fill_offset<=0;
   publish<=0;host_error<=0;retried<=0;retry_wait<=0;
  end else begin
   case(host_state)
    H_IDLE: if(fill_idle && demand_sync[2]!=publish)begin
     host_way<=way;host_half<=demand_tag[0];
     fill_offset<=ROM_BASE+(32'(demand_tag[TAG_W-1:1])<<12);
     retried<=0;
     host_state<=H_FILL;
    end
    H_FILL:begin
     if(fill_done)begin
      if(RETRY_ENABLE && fill_error && !retried)begin
       retried<=1;retry_wait<=0;host_state<=H_RETRY_WAIT;
      end else begin
       host_error<=fill_error;
       publish<=demand_sync[2];host_state<=H_IDLE;
      end
     end
    end
    H_RETRY_WAIT: begin
     if(fill_idle) host_state<=H_FILL;
     else if(&retry_wait)begin
      host_error<=1;publish<=demand_sync[2];host_state<=H_IDLE;
     end else retry_wait<=retry_wait+1'b1;
    end
    default: host_state<=H_IDLE;
   endcase
  end
 end
endmodule

