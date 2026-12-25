// Owner-held round-robin arbiter for SDRAM burst port 3. Each client keeps
// its own request/ack toggle. Ownership remains stable until SDRAM acks;
// round-robin selection prevents a continuously busy client starving others.
module spacegun_sdram_burst16_arbiter #(parameter integer CLIENTS = 4)(
 input logic clk,reset,input logic [CLIENTS-1:0] client_req,
 output logic [CLIENTS-1:0] client_ack,output logic [CLIENTS-1:0] client_grant,
 input logic [CLIENTS-1:0][24:1] client_addr,input logic [CLIENTS-1:0][3:0] client_len,
 output logic [24:1] sdram_addr,output logic [3:0] sdram_len,output logic sdram_req,input logic sdram_ack);
 localparam OW=$clog2(CLIENTS);
 logic busy,grant_hold,ack_start;
 logic [OW-1:0] owner,rr_next;
 integer i,idx; logic found; logic [OW-1:0] selected;
 // SGV3-080 test only: age ADPCM B pending requests without modifying
 // fixed BG-first priority until a request exceeds critical wait budget.
 logic [9:0] audio_a_pending_age, audio_b_pending_age;
 always_ff @(posedge clk) begin
   if (reset) begin
     audio_a_pending_age <= '0;
     audio_b_pending_age <= '0;
   end else begin
     if(CLIENTS>2 && (client_req[2]!=client_ack[2])) begin
       if(audio_a_pending_age<10'd1023) audio_a_pending_age <= audio_a_pending_age+10'd1;
     end else audio_a_pending_age <= '0;
     if(CLIENTS>3 && (client_req[3]!=client_ack[3])) begin
       if(audio_b_pending_age<10'd1023) audio_b_pending_age <= audio_b_pending_age+10'd1;
     end else audio_b_pending_age <= '0;
   end
 end


 // Production five-port path. Store held owner as onehot and round-robin
 // eligibility as a suffix mask. Avoid dynamic wrapped indices, address
 // mux decode and indexed ack update. Other CLIENTS retain original RTL.
 generate if(CLIENTS==5) begin:g_five
  logic [4:0] owner_oh, rr_mask;
  logic [4:0] pending, eligible, scan, scan_first, selected_oh;
  logic [4:0] active_owner;
  integer k;
  always_comb begin
   pending=client_req^client_ack;
   eligible=pending&rr_mask;
   scan=(|eligible)?eligible:pending;
   scan_first[0]=scan[0];
   scan_first[1]=scan[1]&~scan[0];
   scan_first[2]=scan[2]&~(|scan[1:0]);
   scan_first[3]=scan[3]&~(|scan[2:0]);
   scan_first[4]=scan[4]&~(|scan[3:0]);
   selected_oh=scan_first;
   if(audio_a_pending_age>=10'd256 && pending[2] &&
      (audio_a_pending_age>=audio_b_pending_age ||
       audio_b_pending_age<10'd256 || !pending[3]))
    selected_oh=5'b00100;
   else if(audio_b_pending_age>=10'd256 && pending[3])
    selected_oh=5'b01000;
   else if(pending[1])
    selected_oh=5'b00010;
   active_owner=owner_oh&{5{busy}};
   sdram_addr='0;
   sdram_len=busy?4'd0:4'd1;
   for(k=0;k<5;k=k+1)begin
    sdram_addr=sdram_addr|(client_addr[k]&{24{active_owner[k]}});
    sdram_len=sdram_len|(client_len[k]&{4{active_owner[k]}});
   end
   sdram_req=busy?~ack_start:sdram_ack;
   client_grant=(busy||grant_hold)?owner_oh:'0;
  end
  always_ff @(posedge clk)begin
   if(reset)begin
    busy<=0; grant_hold<=0;
    owner_oh<=5'b00001; rr_mask<=5'b11111;
    ack_start<=0; client_ack<='0;
   end else if(busy)begin
    if(sdram_ack!=ack_start)begin
     client_ack<=(client_ack&~owner_oh)|(client_req&owner_oh);
     busy<=0; grant_hold<=1;
     // Round-robin starts at next client, wrapping 4 -> 0.
     rr_mask<={1'b1,
               |(owner_oh&5'b10111),
               |(owner_oh&5'b10011),
               |(owner_oh&5'b10001),
               owner_oh[4]};
    end
   end else if(grant_hold)grant_hold<=0;
   else if(client_req!=client_ack)begin
    owner_oh<=selected_oh; ack_start<=sdram_ack;
    busy<=1;
   end
  end
 end else begin:g_generic
 always_comb begin
  sdram_addr=busy?client_addr[owner]:'0; sdram_len=busy?client_len[owner]:4'd1;
  sdram_req=busy?~ack_start:sdram_ack; client_grant='0;
  if(busy||grant_hold) client_grant[owner]=1'b1;
  selected=rr_next; found=1'b0;
  // SGV3-068 scratch: give an outstanding BG tile row first choice
  // only when a bus transaction is currently complete.
  // SGV3-080: overdue audio A or B preempts BG; oldest waits first.
  // Audio A limit 256, B limit 256; original 5-client client indexes.
  if (CLIENTS>3 && audio_a_pending_age>=10'd256 &&
      client_req[2]!=client_ack[2] &&
      (audio_a_pending_age>=audio_b_pending_age ||
       audio_b_pending_age<10'd256 || client_req[3]==client_ack[3])) begin
     selected=OW'(2); found=1'b1;
  end else if (CLIENTS>3 && audio_b_pending_age>=10'd256 &&
      client_req[3]!=client_ack[3]) begin
     selected=OW'(3); found=1'b1;
  end else if (CLIENTS>1 && client_req[1]!=client_ack[1]) begin
     selected=OW'(1); found=1'b1;
  end
  for(i=0;i<CLIENTS;i=i+1) begin
   idx=32'(rr_next)+i; if(idx>=CLIENTS) idx=idx-CLIENTS;
   if(!found && client_req[idx]!=client_ack[idx]) begin selected=OW'(idx); found=1'b1; end
  end
 end
 always_ff @(posedge clk) begin
  if(reset) begin busy<=0;grant_hold<=0;owner<='0;rr_next<='0;ack_start<=0;client_ack<='0; end
  else if(busy) begin if(sdram_ack!=ack_start) begin client_ack[owner]<=client_req[owner];busy<=0;grant_hold<=1;rr_next<=(owner==OW'(CLIENTS-1))?'0:owner+1'b1;end end
  else if(grant_hold) grant_hold<=0;
  else if(client_req!=client_ack) begin owner<=selected;ack_start<=sdram_ack;busy<=1;end
 end
 end endgenerate
endmodule