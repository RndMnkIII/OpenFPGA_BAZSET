// Cycle-exact candidate avoiding dynamic arithmetic and variable part-select.
// Three requesters, held until matching transaction done. Round robin owner.
module deco32_audio_rom_arb (
 input wire clk,reset,input wire [2:0] req,input wire [56:0] addr,
 output wire [2:0] done,fault,output wire [23:0] data,
 output wire mem_req,output wire [1:0] mem_region,output reg [18:0] mem_addr,
 input wire mem_done,mem_fault,input wire [7:0] mem_data,output wire idle
);
 reg active;
 reg [1:0] owner,rr,chosen;
 reg found;
 always @* begin
   found=|req;
   case(rr)
    2'd0: chosen=req[0]?2'd0:req[1]?2'd1:2'd2;
    2'd1: chosen=req[1]?2'd1:req[2]?2'd2:2'd0;
    2'd2: chosen=req[2]?2'd2:req[0]?2'd0:2'd1;
    default: chosen=2'd0;
   endcase
 end
 assign mem_req=active;assign mem_region=owner+2'd1;assign idle=!active;
 genvar i;
 generate for(i=0;i<3;i=i+1)begin:clients
   assign done[i]=active&&mem_done&&owner==i;
   assign fault[i]=done[i]&&mem_fault;
   assign data[i*8+:8]=done[i]&&!mem_fault?mem_data:8'b0;
 end endgenerate
 always @(posedge clk) begin
  if(reset)begin active<=0;owner<=0;rr<=0;mem_addr<=0;end
  else if(active)begin if(mem_done)begin active<=0;rr<=owner==2?2'd0:owner+1'b1;end end
  else if(found)begin
    active<=1;owner<=chosen;
    case(chosen)
      2'd0: mem_addr<=addr[18:0];
      2'd1: mem_addr<=addr[37:19];
      default: mem_addr<=addr[56:38];
    endcase
  end
 end
endmodule
