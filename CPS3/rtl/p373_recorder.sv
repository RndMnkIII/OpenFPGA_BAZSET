// Passive recorder: all inputs synchronous to sys clock. No game feedback.
module p373_recorder(
 input logic clk,rst,enable,game_running,frame_pulse,line_pulse,line_miss,
 input logic cpu_ce,cpu_stall,gfx_wait,mem_req,mem_done,
 input logic [2:0] owner,
 input logic [1:0] bank,
 input logic [25:0] addr,
 input logic runtime_fault,
 output logic recording,valid,
 output logic [31:0] frames,misses,cpu_offered,cpu_blocked,gfx_wait_cycles,
 output logic [15:0] max_mem_wait,
 output logic [31:0] first_frame,first_context,
 output logic [15:0] fault_flags, output logic [8:0] first_line
);
 logic [15:0] age;
 logic [8:0] line_no;
 logic seen,frame_seen;
 function automatic [31:0] inc32(input [31:0] a);
  inc32=(&a)?a:a+1'b1;
 endfunction
 always_ff @(posedge clk) begin
  if(rst) begin
   recording<=0;valid<=0;frames<=0;misses<=0;cpu_offered<=0;cpu_blocked<=0;
   gfx_wait_cycles<=0;max_mem_wait<=0;first_frame<=0;first_context<=0;
   fault_flags<=0;age<=0;line_no<=0;seen<=0;frame_seen<=0;first_line<=0;
  end else if(enable && !recording) begin
   recording<=1;valid<=0;frames<=0;misses<=0;cpu_offered<=0;cpu_blocked<=0;
   gfx_wait_cycles<=0;max_mem_wait<=0;first_frame<=0;first_context<=0;
   fault_flags<=0;age<=0;line_no<=0;seen<=0;frame_seen<=0;first_line<=0;
  end else if(!enable && recording) begin
   recording<=0;valid<=1;
  end else if(recording) begin
   if(runtime_fault) fault_flags[0]<=1;
   if((&cpu_offered)||(&cpu_blocked)||(&gfx_wait_cycles)||(&frames)||(&misses)||(&max_mem_wait)) fault_flags[2]<=1;
   if(game_running) begin
    if(frame_pulse) begin frames<=inc32(frames);line_no<=0;frame_seen<=1;end
    else if(line_pulse && !(&line_no)) line_no<=line_no+1'b1;
    if(cpu_ce) begin
     cpu_offered<=inc32(cpu_offered);
     if(cpu_stall) cpu_blocked<=inc32(cpu_blocked);
    end
    if(gfx_wait) gfx_wait_cycles<=inc32(gfx_wait_cycles);
    if(mem_req) begin
     if(!(&age)) age<=age+1'b1;
     if(age>=max_mem_wait) max_mem_wait<=(&age)?age:age+1'b1;
    end
    if(mem_done || !mem_req) age<=0;
    if(line_pulse && line_miss) begin
     misses<=inc32(misses);
     fault_flags[1]<=1;
     if(!seen) begin
      seen<=1;first_frame<=frames;first_line<=frame_pulse ? 9'd0 : !frame_seen ? 9'h1ff : (&line_no) ? line_no : line_no+1'b1;
      // Context of the active request, never claim it caused the miss.
      first_context<={mem_req,owner,bank,addr};
     end
    end
   end else age<=0;
  end
 end
endmodule
