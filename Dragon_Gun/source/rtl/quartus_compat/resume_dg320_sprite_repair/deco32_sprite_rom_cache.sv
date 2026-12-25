 // Immutable packed sprite ROM cache. One upstream request outstanding.
 // Reset invalidates every tag; data memory needs no reset.
 module deco32_sprite_rom_cache #(parameter AW=9,ROT=0,parameter bit FAULT_GUARD=0)(
 input wire clk,reset,input wire req,input wire [22:0] addr,
 output wire done,output wire [63:0] data,
 output wire mem_req,output wire [22:0] mem_addr,
 input wire mem_done,input wire [63:0] mem_data,
 output reg [6:0] mem_addr_hi,input wire mem_fault
);
 localparam TAG=20-AW, N=1<<AW;
 localparam IDLE=0,LOOK=1,MISS=2;
 reg [1:0] state;
 reg [22:0] saved;
 wire [19:0] word_addr=addr[22:3];
 wire [19:0] saved_word=saved[22:3];
 function automatic [AW-1:0] idx(input [19:0] a);
  reg [AW-1:0] upper;
  begin upper=(a>>AW)^(a>>(2*AW));
  idx=a[AW-1:0]^((upper<<ROT)|(upper>>(AW-ROT)));
  end
 endfunction
 wire [AW-1:0] read_idx=idx(word_addr);
 // Q157: saved address and its hash are captured on the same request edge.
 reg [AW-1:0] write_idx;
 // The high bits plus the xor index uniquely determine the full address.
 (* ramstyle = "M10K" *) reg [TAG+63:0] words[0:N-1];
 reg [TAG+63:0] q;
 // Only reset the validity of each 32-entry group; the masks themselves
 // are stored in a small MLAB. A stale mask is never treated as valid.
 localparam GROUPS=(N+31)/32, GA=AW>5?AW-5:1;
 (* ramstyle="MLAB" *) reg [31:0] masks[0:GROUPS-1];
 reg [GROUPS-1:0] group_valid;
 reg [31:0] mask_q;
 reg group_q;
 wire [GA-1:0] rd_group=read_idx>>5, wr_group=write_idx>>5;
 wire [4:0] wr_bit=write_idx;
 wire [31:0] mask_effective=group_q?mask_q:32'b0;
 // Q195: keep the complete synchronous RAM read; select the saved bit in LOOK.
 wire q_valid=mask_effective[wr_bit];
 wire hit=q_valid&&q[TAG+63:64]==saved_word[19:AW];
 wire miss_active=state==MISS||(state==LOOK&&!hit);
 wire fill=miss_active&&mem_done;
 wire fill_ok=!(FAULT_GUARD&&mem_fault);
 always @(posedge clk)begin
  if(!reset&&state==IDLE&&req)begin q<=words[read_idx];mask_q<=masks[rd_group];end
  if(!reset&&fill&&fill_ok)begin words[write_idx]<={saved_word[19:AW],mem_data};masks[wr_group]<=mask_effective|(32'b1<<wr_bit);end
 end
 assign mem_req=miss_active;
 assign mem_addr=saved;
 assign done=!reset&&((state==LOOK&&hit)||fill);
 assign data=(state==LOOK&&hit)?q[63:0]:mem_data;
 always @(posedge clk)begin
  if(reset)begin state<=IDLE;saved<=0;write_idx<=0;mem_addr_hi<=7'd42;group_valid<=0;group_q<=0;end
  else case(state)
   IDLE:if(req)begin saved<=addr;write_idx<=read_idx;
        // Q159 DGR2 permutation/offset predecode on the saved address edge.
        mem_addr_hi<=7'd42+{1'b0,addr[22:20],(addr[19:18]^addr[12:11]),addr[17]};
        group_q<=group_valid[rd_group];
        state<=LOOK;end
   LOOK:if(hit)state<=IDLE;else if(mem_done)begin if(fill_ok)group_valid[wr_group]<=1;state<=IDLE;end else state<=MISS;
   MISS:if(mem_done)begin if(fill_ok)group_valid[wr_group]<=1;state<=IDLE;end
   default:state<=IDLE;
  endcase
 end
 endmodule
