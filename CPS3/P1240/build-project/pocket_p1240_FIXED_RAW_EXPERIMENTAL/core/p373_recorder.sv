// Passive recorder: all inputs synchronous to sys clock. No game feedback.
module p373_recorder(
 input logic clk,rst,enable,game_running,frame_pulse,line_pulse,line_miss,
 input logic cpu_ce,cpu_stall,gfx_wait,mem_req,mem_done,
 input logic [2:0] owner,
 input logic [1:0] bank,
 input logic [25:0] addr,
 input logic runtime_fault,
 input logic [7:0] fault_sources,
 input logic [15:0] qos_snapshot,
 output logic recording,valid,
 output logic [31:0] frames,misses,cpu_offered,cpu_blocked,gfx_wait_cycles,
 output logic [23:0] counter_hi,
 output logic [15:0] max_mem_wait,
 output logic [31:0] first_frame,first_context,
 output logic [31:0] fault_flags, output logic [8:0] first_line
);
 logic [15:0] age;
 logic [8:0] line_no;
 logic seen,frame_seen;
 // Public report fields are initialized before any capture and thereafter
 // retained on diagnostic source reset. A new START reinitializes every bit.
 initial begin
  frames=0;misses=0;cpu_offered=0;cpu_blocked=0;gfx_wait_cycles=0;
  counter_hi=0;max_mem_wait=0;first_frame=0;first_context=0;fault_flags=0;first_line=0;
 end
 function automatic [31:0] inc32(input [31:0] a);
  inc32=(&a)?a:a+1'b1;
 endfunction
 always_ff @(posedge clk) begin
  if(rst) begin
   // Do not erase sealed report data while host's synced valid can be stale.
   recording<=0;valid<=0;age<=0;line_no<=0;seen<=0;frame_seen<=0;
  end else if(enable && !recording) begin
   recording<=1;valid<=0;frames<=0;misses<=0;cpu_offered<=0;cpu_blocked<=0;
   gfx_wait_cycles<=0;counter_hi<=0;max_mem_wait<=0;first_frame<=0;first_context<=0;
   fault_flags<={qos_snapshot,fault_sources[7:1],1'b0,fault_sources[0],qos_snapshot[15:12],2'b0,runtime_fault};age<=0;line_no<=0;seen<=0;frame_seen<=0;first_line<=0;
  end else if(!enable && recording) begin
   recording<=0;valid<=1;
  end else if(recording) begin
   if(runtime_fault) fault_flags[0]<=1;
   fault_flags[15:9]<=fault_flags[15:9]|fault_sources[7:1];
   fault_flags[7]<=fault_flags[7]|fault_sources[0];
   fault_flags[31:28]<=fault_flags[31:28]|qos_snapshot[15:12];
   if(!fault_flags[31]&&qos_snapshot[15])fault_flags[27:16]<=qos_snapshot[11:0];
   if((&{counter_hi[7:0],cpu_offered})||(&{counter_hi[15:8],cpu_blocked})||(&{counter_hi[23:16],gfx_wait_cycles})||(&frames)||(&misses)) fault_flags[2]<=1;
   // Bit 8 is a censored maximum wait only, not loss of duration-counter precision.
   // Mark on the threshold edge itself, so Stop at the next edge still retains it.
   if((&max_mem_wait)||(game_running&&mem_req&&(&age[15:1]))) fault_flags[8]<=1;
   if(game_running) begin
    if(frame_pulse) begin frames<=inc32(frames);line_no<=0;frame_seen<=1;end
    else if(line_pulse && !(&line_no)) line_no<=line_no+1'b1;
    if(cpu_ce) begin
     begin if(!(&{counter_hi[7:0],cpu_offered}))begin cpu_offered<=cpu_offered+1'b1;if(&cpu_offered)counter_hi[7:0]<=counter_hi[7:0]+1'b1;end end
     if(cpu_stall) begin if(!(&{counter_hi[15:8],cpu_blocked}))begin cpu_blocked<=cpu_blocked+1'b1;if(&cpu_blocked)counter_hi[15:8]<=counter_hi[15:8]+1'b1;end end
    end
    if(gfx_wait) begin if(!(&{counter_hi[23:16],gfx_wait_cycles}))begin gfx_wait_cycles<=gfx_wait_cycles+1'b1;if(&gfx_wait_cycles)counter_hi[23:16]<=counter_hi[23:16]+1'b1;end end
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
