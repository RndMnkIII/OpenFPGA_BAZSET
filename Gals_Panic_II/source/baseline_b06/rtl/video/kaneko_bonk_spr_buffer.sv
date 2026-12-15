// Bonk/GTMR buffered sprite RAM semantics.
// MAME scanline 224 renders the previously buffered copy, then snapshots live
// sprite RAM for the following render.  Keep render and fill ownership explicit.
`timescale 1ns/1ps
`default_nettype none
module kaneko_bonk_spr_buffer(
 input wire clk,input wire rst,input wire frame_start,
 output logic [11:0] live_addr,input wire [15:0] live_data,
 input wire [11:0] render_addr,output logic [15:0] render_data,
 output wire busy
);
 (* ramstyle="M10K" *) logic [15:0] buf0[0:4095],buf1[0:4095];
 logic render_bank,fill_bank,pending_bank,pending_valid;
 logic [1:0] bank_valid;logic [11:0] idx;
 typedef enum logic[1:0]{IDLE,PRIME,COPY} st_t;st_t st;
 assign busy=(st!=IDLE);
 logic [15:0] buf0_q,buf1_q;
 logic render_bank_q,render_valid_q;
 // One synchronous read and one synchronous write PER memory bank.
 always_ff @(posedge clk) begin
   buf0_q<=buf0[render_addr];
   buf1_q<=buf1[render_addr];
   if(!rst&&st==COPY&&!fill_bank)buf0[idx]<=live_data;
   if(!rst&&st==COPY&& fill_bank)buf1[idx]<=live_data;
 end
 always_comb render_data=render_valid_q ?
                           (render_bank_q?buf1_q:buf0_q) : 16'd0;
 always_ff @(posedge clk) begin
  // Synchronous read on EACH BRAM independently, registered read select.
 // As in original, all outputs reflect pre-edge memory and control.
 render_bank_q<=render_bank;
 render_valid_q<=bank_valid[render_bank];
  if(rst)begin
   st<=IDLE;render_bank<=0;fill_bank<=1;pending_bank<=0;pending_valid<=0;
   bank_valid<=2'b00;idx<=0;live_addr<=0;
  end else case(st)
   IDLE:if(frame_start)begin
    // Promote only a snapshot that completed during the preceding frame.
    if(pending_valid)begin render_bank<=pending_bank;pending_valid<=0;fill_bank<=~pending_bank;end
    else fill_bank<=~render_bank;
    idx<=0;live_addr<=0;st<=PRIME;
   end
   PRIME:begin
    // This edge reads word 0. Request word 1 before COPY consumes word 0
    // on the next edge; the live RAM output is registered for one clock.
    live_addr<=12'd1;st<=COPY;
   end
   COPY:begin
    // Separate bank write gates live in each RAM's own clocked port.
    if(idx==12'hfff)begin
     bank_valid[fill_bank]<=1'b1;pending_bank<=fill_bank;pending_valid<=1'b1;st<=IDLE;
    // Keep the read address one word ahead of the current write index.
    // Updating it to idx+1 here repeats word 0 and shifts every later word.
    end else begin idx<=idx+1'b1;live_addr<=idx+12'd2;end
   end
   default:st<=IDLE;
  endcase
 end
endmodule
`default_nettype wire
