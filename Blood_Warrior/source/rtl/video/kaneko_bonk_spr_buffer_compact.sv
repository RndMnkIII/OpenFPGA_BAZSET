// Source-only experiment; Blood Warrior's actual KC002 sequential parser.
// One snapshot bank. Capture live RAM at the donor's exact clocks, then delay
// writes so the previous snapshot has been consumed before overwrite.
// Contract: production frame_pipe launches parser two clocks after frame_start,
// parser consumes one consecutive word per clk, and frame_start spacing exceeds
// 4096+LAG+2. Not an arbitrary asynchronous random-read replacement.
`timescale 1ns/1ps
`default_nettype none
module kaneko_bonk_spr_buffer_compact #(parameter integer LAG=4)(
 input wire clk,input wire rst,input wire frame_start,
 output logic [11:0] live_addr,input wire [15:0] live_data,
 input wire [11:0] render_addr,output wire [15:0] render_data,
 output wire busy
);
 (* ramstyle="M10K, no_rw_check" *) logic [15:0] snapshot[0:4095];
 logic [15:0] pipeline[0:LAG-1];
 logic [LAG-1:0] valid_pipe;
 logic [11:0] idx,write_addr;
 logic render_valid,pending_valid,render_valid_q;
 logic [15:0] read_q;
 typedef enum logic[1:0]{IDLE,PRIME,COPY} st_t;
 st_t st;
 assign busy=(st!=IDLE);
 assign render_data=render_valid_q?read_q:16'd0;
 // Unconditional registered read for block RAM inference.
 // The read pipeline samples only the old word before each overwrite.
 always_ff @(posedge clk) begin
  read_q <= snapshot[render_addr];
  render_valid_q <= render_valid;
  if(!rst && valid_pipe[LAG-1]) snapshot[write_addr]<=pipeline[LAG-1];
 end
 integer j;
 always_ff @(posedge clk) begin
  if(rst)begin
   st<=IDLE;idx<=0;live_addr<=0;write_addr<=0;
   render_valid<=0;pending_valid<=0;valid_pipe<='0;
  end else begin
   pipeline[0]<=live_data;valid_pipe[0]<=st==COPY;
   for(j=1;j<LAG;j=j+1)begin
    pipeline[j]<=pipeline[j-1];valid_pipe[j]<=valid_pipe[j-1];
   end
   if(valid_pipe[LAG-1])begin
    write_addr<=write_addr+1'b1;
    if(write_addr==12'hfff)pending_valid<=1;
   end
   case(st)
    IDLE:if(frame_start)begin
     if(pending_valid)begin render_valid<=1;pending_valid<=0;end
     write_addr<=0;idx<=0;live_addr<=0;st<=PRIME;
    end
    PRIME:begin live_addr<=12'd1;st<=COPY;end
    COPY:if(idx==12'hfff)st<=IDLE;
         else begin idx<=idx+1'b1;live_addr<=idx+12'd2;end
    default:st<=IDLE;
   endcase
  end
 end
endmodule
`default_nettype wire
