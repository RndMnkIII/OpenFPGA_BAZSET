// Dragon Gun Pocket cold mutable-memory initialization.
// Uses backend logical WORD addresses; zero lane data, burst4 and FF mask.
// CPU/video remain reset until game_ready. Never clear any ROM bank.
// TEST_* parameters are unit-test only; leave zero in production.
module dg_pocket_cold_clear #(
 parameter integer TEST_ARM_WORDS=0,
 parameter integer TEST_DVI_WORDS=0
)(
 input wire clk,reset,assets_loaded,
 output wire game_ready,busy,
 output reg fault,
 output wire mem_req,mem_write,
 output reg [24:0] mem_addr,
 output wire [2:0] mem_words,
 output wire [63:0] mem_wdata,
 output wire [7:0] mem_mask,
 input wire mem_ready,mem_done,mem_fault
);
 localparam [24:0] ARM_BASE=25'h0100000,DVI_BASE=25'h0900000;
 localparam [24:0] ARM_WORDS=TEST_ARM_WORDS!=0?25'(TEST_ARM_WORDS):25'h0010000;
 localparam [24:0] DVI_WORDS=TEST_DVI_WORDS!=0?25'(TEST_DVI_WORDS):25'h0080000;
 localparam [24:0] ARM_LAST_BURST=ARM_BASE+ARM_WORDS-25'd4;
 localparam [24:0] DVI_LAST_BURST=DVI_BASE+DVI_WORDS-25'd4;
 localparam [2:0] IDLE=0,WRITE=1,GAP=2,READY=3,FAILED=4;
 reg [2:0] state;
 reg dvi,offered,cancel;
 assign game_ready=(state==READY)&&assets_loaded&&!fault;
 assign busy=state==WRITE||state==GAP;
 assign mem_req=(state==WRITE)&&(offered||(assets_loaded&&!cancel&&mem_ready));
 assign mem_words=3'd4;
 assign mem_write=1;
 assign mem_mask=8'hff;
 assign mem_wdata=64'b0;
 always @(posedge clk) begin
  if(reset)begin
   state<=IDLE;dvi<=0;offered<=0;cancel<=0;fault<=0;mem_addr<=ARM_BASE;
  end else case(state)
   IDLE:begin
    offered<=0;cancel<=0;dvi<=0;mem_addr<=ARM_BASE;fault<=0;
    if(assets_loaded)state<=WRITE;
   end
   WRITE:begin
    if(mem_req)offered<=1;
    if(!assets_loaded)cancel<=1;
    if(mem_done&&offered)begin
     offered<=0;
     if(mem_fault)begin fault<=1;state<=FAILED;end
     else if(cancel||!assets_loaded)state<=IDLE;
     else if(!dvi&&mem_addr==ARM_LAST_BURST)begin
      dvi<=1;mem_addr<=DVI_BASE;state<=GAP;
     end else if(dvi&&mem_addr==DVI_LAST_BURST)state<=READY;
     else begin mem_addr<=mem_addr+25'd4;state<=GAP;end
    end else if((!assets_loaded||cancel)&&!offered&&!mem_req)state<=IDLE;
   end
   GAP:begin
    // Full request-low cycle between acknowledged bursts.
    if(!assets_loaded)state<=IDLE;
    else state<=WRITE;
   end
   READY:if(!assets_loaded)state<=IDLE;
   FAILED:if(!assets_loaded)state<=IDLE;
   default:begin state<=FAILED;fault<=1;end
  endcase
 end
endmodule

