// P001 recovered B22 English VC-only seven single-byte cheat records.
// Exact payload identity must be supplied by pocket_wbml_identity_guard.
// All options OFF on session start, reset, transport fault, or unsupported ROM.
// Drive the unchanged B24 reader enable with cheat_enable, preventing partial table use.
// Atomically synchronize requested_mask + option_write into this system clock.
module pocket_wbml_cheat_records(
 input wire clk, reset, session_start, session_ready, transport_fault,
 input wire [1:0] wbml_variant,
 input wire option_write, input wire [6:0] requested_mask,
 output reg [6:0] selected_mask, applied_mask,
 output wire update_busy, eligible,
 output wire cheat_clear,cheat_enable,
 output reg [128:0] cheat_code
);
 localparam IDLE=2'd0, CLEAR=2'd1, LOAD=2'd2;
 reg [1:0] state;
 reg [2:0] idx;
 assign eligible= !reset && !session_start && session_ready && !transport_fault && wbml_variant==2'd2;
 wire changed=eligible && option_write && requested_mask!=selected_mask;
 assign update_busy=eligible&&(changed || state!=IDLE);
 assign cheat_enable=eligible&&!update_busy&&(|applied_mask);
 // Clear immediately at guard loss or changing list: no stale record appended on that edge.
 assign cheat_clear=!eligible || changed || state==CLEAR;
 reg [15:0] addr;
 reg [7:0] value;
 always @* begin
  case(idx)
    3'd0: begin addr=16'hC344;value=8'h00;end // Infinite Time
    3'd1: begin addr=16'hC21F;value=8'h09;end // Infinite Gold
    3'd2: begin addr=16'hC216;value=8'h01;end // Infinite Pills
    3'd3: begin addr=16'hC215;value=8'h01;end // Always Key
    3'd4: begin addr=16'hC21A;value=8'h05;end // Legend Sword
    3'd5: begin addr=16'hC223;value=8'h0F;end // Legend Armour
    3'd6: begin addr=16'hC225;value=8'h13;end // Legend Boots
    default: begin addr=0;value=0;end
  endcase
  cheat_code=129'd0;
  if(eligible && !changed && state==LOAD && idx<=6 && selected_mask[idx])
   cheat_code={1'b1,32'h00000010,16'h0000,addr,32'h00000000,24'h000000,value};
 end
 always @(posedge clk) begin
  if(!eligible) begin
   state<=IDLE;idx<=0;selected_mask<=0;applied_mask<=0;
  end else if(changed) begin
   selected_mask<=requested_mask;applied_mask<=0;idx<=0;state<=CLEAR;
  end else case(state)
   CLEAR:begin idx<=0;state<=selected_mask==0?IDLE:LOAD;end
   LOAD:begin
     if(idx==6) begin applied_mask<=selected_mask;state<=IDLE;end
     else idx<=idx+1'b1;
   end
   default: state<=IDLE;
  endcase
 end
endmodule


