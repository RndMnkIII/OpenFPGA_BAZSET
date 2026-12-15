// Original generic external word store; no initialized asset bytes.
// Bridge-side command interface is abstract, not a full APF command handler.
// WORDS >= 2. Payload addresses are word indices; caller checks bridge byte lanes.
module external_word_store #(parameter integer WORDS=8,
 parameter integer AW=$clog2(WORDS))(
 input wire bridge_clk, core_clk, reset_n,
 input wire begin_load, push_word, commit_load, start_run, stop_run,
 input wire [31:0] word_index, word_data,
 output reg reject, output wire loaded, output wire busy,
 output wire core_active, input wire core_read,
 input wire [AW-1:0] core_index,
 output reg [31:0] core_data, output reg core_valid
);
 localparam EMPTY=0, LOAD=1, READY=2, STARTING=3, RUN=4, STOPPING=5;
 reg [2:0] state;
 reg [31:0] count;
 reg permit, pending_stop;
 (* async_reg = "true" *) reg active_b1, active_b2;
 (* async_reg = "true" *) reg permit_c1, permit_c2;
 (* ramstyle = "M10K" *) reg [31:0] mem[0:WORDS-1];

 // Async assertion, two core-clock cycles of synchronized release.
 (* async_reg = "true" *) reg [1:0] core_reset_sync=0;
 always @(posedge core_clk or negedge reset_n)
   if(!reset_n) core_reset_sync<=0; else core_reset_sync<={core_reset_sync[0],1'b1};
 wire core_reset_n=core_reset_sync[1];

 wire valid_push = reset_n && state==LOAD && push_word &&
   !begin_load && !commit_load && !start_run && !stop_run &&
   word_index==count && count<WORDS;
 assign core_active = permit_c2;
 assign loaded = state==READY || state==STARTING || state==RUN || state==STOPPING;
 assign busy = state==LOAD || state==STARTING || state==STOPPING;

 // Synchronous dual-clock memory ports. No whole-array reset or embedded data.
 always @(posedge bridge_clk)
   if(valid_push) mem[word_index[AW-1:0]] <= word_data;
 always @(posedge core_clk) begin
   if(core_active && core_read && core_index<WORDS)
     core_data <= mem[core_index];
 end
 always @(posedge core_clk or negedge core_reset_n) begin
   if(!core_reset_n) begin permit_c1<=0; permit_c2<=0; core_valid<=0; end
   else begin
     permit_c1<=permit; permit_c2<=permit_c1;
     core_valid<=core_active && core_read && core_index<WORDS;
   end
 end
 always @(posedge bridge_clk or negedge reset_n) begin
   if(!reset_n) begin active_b1<=0; active_b2<=0; end
   else begin active_b1<=core_active; active_b2<=active_b1; end
 end

 always @(posedge bridge_clk or negedge reset_n) begin
   if(!reset_n) begin
     state<=EMPTY; count<=0; permit<=0; pending_stop<=0; reject<=0;
   end else begin
     reject<=0;
     case(state)
       EMPTY,READY: begin
         if(begin_load && !push_word && !commit_load && !start_run && !stop_run && !active_b2)
           begin state<=LOAD; count<=0; end
         else if(state==READY && start_run && !begin_load && !push_word && !commit_load && !stop_run)
           begin permit<=1; pending_stop<=0; state<=STARTING; end
         else if(begin_load || push_word || commit_load || start_run) reject<=1;
       end
       LOAD: begin
         if(valid_push) count<=count+1;
         else if(commit_load && count==WORDS && !begin_load && !push_word && !start_run && !stop_run)
           state<=READY;
         else if(begin_load && !push_word && !commit_load && !start_run && !stop_run)
           count<=0;
         else if(begin_load || push_word || commit_load || start_run || stop_run)
           begin state<=EMPTY; count<=0; reject<=1; end
       end
       STARTING: begin
         if(stop_run) pending_stop<=1;
         if(active_b2) begin
           if(pending_stop || stop_run) begin permit<=0; state<=STOPPING; end
           else state<=RUN;
         end
         if(begin_load || push_word || commit_load || start_run) reject<=1;
       end
       RUN: begin
         if(stop_run) begin permit<=0; state<=STOPPING; end
         if(begin_load || push_word || commit_load || start_run) reject<=1;
       end
       STOPPING: begin
         if(!active_b2) state<=READY;
         if(begin_load || push_word || commit_load || start_run) reject<=1;
       end
       default: begin state<=EMPTY; permit<=0; reject<=1; end
     endcase
   end
 end
endmodule
