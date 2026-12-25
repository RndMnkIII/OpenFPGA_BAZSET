// Generic indexed display history (one exact surface), no game content.
// One synchronous read and one write per sys tick, cold-clear sweep.
// Used only as an isolated synthesis/test candidate pending integration.
module d009_indexed_history #(
 parameter integer WIDTH=318,HEIGHT=240,INDEX_BITS=10,
 parameter integer DEPTH=WIDTH*HEIGHT,ADDR_BITS=$clog2(DEPTH)
)(
 input wire clk,reset,
 output reg initialized,
 input wire read_req,input wire[ADDR_BITS-1:0]read_addr,
 output reg read_valid,output wire[INDEX_BITS-1:0]read_index,
 input wire write_req,input wire[ADDR_BITS-1:0]write_addr,
 input wire[INDEX_BITS-1:0]write_index
);
 // Explicit 1024-word banks match an already fitted 1024x10 M10K
 // template; actual packing and timing must be measured in a later fit.
 localparam integer ROW_AW=(ADDR_BITS<10)?ADDR_BITS:10;
 localparam integer ROWS=1<<ROW_AW;
 localparam integer BANKS=(DEPTH+ROWS-1)/ROWS;
 localparam integer BANK_AW=(BANKS<=1)?1:$clog2(BANKS);
 wire [BANK_AW-1:0] rb=read_addr>>ROW_AW;
 reg [BANK_AW-1:0] selected_bank;
 wire [INDEX_BITS-1:0] bank_data[0:BANKS-1];
 reg[ADDR_BITS-1:0]clear_addr;
 localparam [ADDR_BITS-1:0] FINAL_ADDR=ADDR_BITS'(DEPTH-1);
 wire clear=!reset&&!initialized;
 wire valid_write=!reset&&initialized&&write_req&&write_addr<=FINAL_ADDR;
 wire valid_read=!reset&&initialized&&read_req&&read_addr<=FINAL_ADDR;
 wire we=clear||valid_write;
 wire[ADDR_BITS-1:0]wa=clear?clear_addr:write_addr;
 wire[INDEX_BITS-1:0]wd=clear?'0:write_index;
 // Radix-4 balanced mux with shared binary pair decode per stage.
 // Keep the existing BANK_AW selector flops; no extra state/latency.
 // Every valid bank leaf has a single path through the tree.
 localparam integer MUX_LEVELS=(BANK_AW+1)/2;
 wire [INDEX_BITS-1:0] mux_stage[0:MUX_LEVELS][0:BANKS-1];
 wire [INDEX_BITS-1:0] rd=mux_stage[MUX_LEVELS][0];
 genvar ml,mn,mi;
 generate
  for(mi=0;mi<BANKS;mi=mi+1)begin: mux_leaf
   assign mux_stage[0][mi]=bank_data[mi];
  end
  for(ml=0;ml<MUX_LEVELS;ml=ml+1)begin: mux_level
   localparam integer IN_NODES=(BANKS+(1<<(2*ml))-1)>>(2*ml);
   localparam integer OUT_NODES=(IN_NODES+3)/4;
   wire[1:0] pair_select=selected_bank>>(2*ml);
   wire[3:0] lane_enable;
   assign lane_enable[0]=pair_select==2'd0;
   assign lane_enable[1]=pair_select==2'd1;
   assign lane_enable[2]=pair_select==2'd2;
   assign lane_enable[3]=pair_select==2'd3;
   for(mn=0;mn<OUT_NODES;mn=mn+1)begin: mux_node
    wire[INDEX_BITS-1:0] masked[0:3];
    for(mi=0;mi<4;mi=mi+1)begin: mux_lane
     if(4*mn+mi<IN_NODES)
      assign masked[mi]=mux_stage[ml][4*mn+mi]&{INDEX_BITS{lane_enable[mi]}};
     else assign masked[mi]='0;
    end
    assign mux_stage[ml+1][mn]=masked[0]|masked[1]|masked[2]|masked[3];
   end
  end
 endgenerate
 reg[INDEX_BITS-1:0]bypass_value;reg bypass;
 wire [BANK_AW-1:0] wb=wa>>ROW_AW;
 wire [ROW_AW-1:0] rr=read_addr,wr=wa;
 genvar b;
 generate for(b=0;b<BANKS;b=b+1)begin: bank
  (* ramstyle="M10K, no_rw_check" *) reg [INDEX_BITS-1:0] mem[0:ROWS-1];
  reg [INDEX_BITS-1:0] q;
  always @(posedge clk)begin
   if(we&&wb==BANK_AW'(b))mem[wr]<=wd;
   if(valid_read&&rb==BANK_AW'(b))q<=mem[rr];
  end
  assign bank_data[b]=q;
 end endgenerate
 always @(posedge clk)if(valid_read)selected_bank<=rb;
 always @(posedge clk)begin
  if(reset)begin initialized<=0;clear_addr<=0;read_valid<=0;bypass<=0;bypass_value<=0;end
  else begin
   read_valid<=valid_read;
   bypass<=valid_read&&valid_write&&(read_addr==write_addr);
   if(valid_write)bypass_value<=write_index;
   if(clear)begin
    if(clear_addr==FINAL_ADDR)initialized<=1;
    else clear_addr<=clear_addr+1'b1;
   end
  end
 end
 assign read_index=read_valid?(bypass?bypass_value:rd):'0;
endmodule
