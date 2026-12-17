// Cycle-identical round-robin selection with a parallel one-hot mux.
// No new wait state or speculative request.
module deco32_tile_rom_arb_burst(
 input wire clk,reset,
 input wire [3:0] req,input wire [7:0] region,input wire [87:0] addr,
 output wire [3:0] done,output wire [63:0] data,
 output wire mem_req,output wire [1:0] mem_region,output wire [21:0] mem_addr,
 input wire mem_done,input wire [63:0] mem_data,
 output wire [3:0] admitted
);
 reg active;
 // One-hot ownership and two priority encoders: prefer requests at or
 // above the rotating pointer, otherwise wrap to the lowest requester.
 reg [3:0] owner,next_owner;
 assign admitted=active?owner:4'b0;
 wire [3:0] mask={1'b1,|next_owner[2:0],|next_owner[1:0],next_owner[0]};
 wire [3:0] masked=req&mask;
 function automatic [3:0] pick(input [3:0] r);
 begin
  pick[0]=r[0];pick[1]=r[1]&&!r[0];
  pick[2]=r[2]&&!(|r[1:0]);pick[3]=r[3]&&!(|r[2:0]);
 end endfunction
 wire found=|req;
 wire [3:0] grant=(|masked)?pick(masked):pick(req);
 wire [3:0] idle_sel=found?grant:next_owner;
 wire [3:0] selected=active?owner:idle_sel;
 assign mem_req=active||found;
 assign mem_region=({2{selected[0]}}&region[1:0])|({2{selected[1]}}&region[3:2])|({2{selected[2]}}&region[5:4])|({2{selected[3]}}&region[7:6]);
 assign mem_addr=({22{selected[0]}}&addr[21:0])|({22{selected[1]}}&addr[43:22])|({22{selected[2]}}&addr[65:44])|({22{selected[3]}}&addr[87:66]);
 // Immutable ROM: every outstanding requester of the exact same
 // region+byte address can consume this response on the same edge.
 wire [3:0] same_key;
 genvar lane;
 generate for(lane=0;lane<4;lane=lane+1)begin:coalesce
  assign same_key[lane]=req[lane]&&region[lane*2+:2]==mem_region&&addr[lane*22+:22]==mem_addr;
 end endgenerate
 assign done=mem_req&&mem_done?(selected|same_key):4'b0;
 assign data=mem_data;
 always @(posedge clk)begin
  if(reset)begin active<=0;owner<=4'b0001;next_owner<=4'b0001;end
  else if(active)begin if(mem_done)begin active<=0;next_owner<={owner[2:0],owner[3]};end end
  else if(found)begin owner<=grant;if(mem_done)next_owner<={grant[2:0],grant[3]};else active<=1;end
 end
endmodule
