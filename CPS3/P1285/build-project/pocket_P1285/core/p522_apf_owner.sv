module p522_apf_owner(
 input logic clk,rst,
 input logic sd_wants,diag_wants,
 input logic shared_done,
 output wire sd_grant,diag_grant,
 output wire sd_selected,diag_selected,
 output wire sd_done,diag_done
);
 localparam [1:0] NONE=0,SD=1,DIAG=2;
 logic [1:0] owner;
 logic fresh;
 assign sd_grant=owner==NONE&&sd_wants&&!rst;
 assign diag_grant=owner==NONE&&!sd_wants&&diag_wants&&!rst;
 assign sd_selected=owner==SD;
 assign diag_selected=owner==DIAG;
 // Non-owner sees stale high, never another client's completion.
 assign sd_done=sd_selected?shared_done:1'b1;
 assign diag_done=diag_selected?shared_done:1'b1;
 always_ff @(posedge clk)begin
  if(rst)begin owner<=NONE;fresh<=0;end
  else if(owner==NONE)begin
   fresh<=0;
   if(sd_grant)owner<=SD;
   else if(diag_grant)owner<=DIAG;
  end else begin
   if(!shared_done)fresh<=1;
   if(fresh&&shared_done)begin owner<=NONE;fresh<=0;end
  end
 end
endmodule
