// DGP011 staged Pocket read-only DVI frontend.
// Raw ARM and PC-decoded PB DVI ROMs are distinct authenticated assets.
// 25-bit logical address is in 16-bit backend words; 32-bit aligned reads.
// Preserve donor arbitration, address checks, PB 2-cycle postfetch latency.
// Data-slot verifier must hold verified flags low until complete validated
// assets; assert asset_loading and quiesce/drain before any reload.
module dg_pocket_dvi_rom_port #(parameter bit SHARED_ARM_PB_WORD=0)(
 input wire clk,reset,
 input wire raw_verified,decoded_verified,asset_loading,
 input wire arm_req,input wire [23:0] arm_offset,
 output wire arm_ready,output reg arm_done,arm_fault,output wire [31:0] arm_data,
 input wire pb_req,pb_byte,input wire [31:0] pb_addr,
 output wire pb_ready,output reg pb_done,pb_fault,output reg [15:0] pb_data,
 output reg mem_req,output reg [24:0] mem_addr,
 output wire [2:0] mem_words,input wire mem_done,mem_fault,input wire [31:0] mem_data,
 output wire idle
);
 localparam IDLE=2'd0,FETCH=2'd1,LOOK=2'd2,RESULT=2'd3;
 localparam [24:0] RAW_BASE=25'h0980000, DECODED_BASE=25'h1000000;
 reg [1:0] state,lane_q;
 reg owner,last,pb_byte_q,invalidated;
 reg [31:0] plain,arm_data_q;
 assign arm_data=SHARED_ARM_PB_WORD?plain:arm_data_q;
 wire [21:0] pb_word_offset=pb_addr[23:2]-22'h100000;
 wire raw_ok=raw_verified&&!asset_loading;
 wire plain_ok=decoded_verified&&!asset_loading;
 wire owner_ok=owner?plain_ok:raw_ok;
 wire choose_pb=pb_req&&(!arm_req||!last);
 assign pb_ready=!reset&&state==IDLE&&choose_pb;
 assign arm_ready=!reset&&state==IDLE&&arm_req&&!choose_pb;
 assign mem_words=3'd2;
 assign idle=state==IDLE&&!mem_req;
 reg [7:0] selected_byte;
 always @* case(lane_q)
   2'd0:selected_byte=plain[7:0];
   2'd1:selected_byte=plain[15:8];
   2'd2:selected_byte=plain[23:16];
   default:selected_byte=plain[31:24];
 endcase
 wire [15:0] selected_half=lane_q[1]?plain[31:16]:plain[15:0];
 always @(posedge clk) begin
  arm_done<=0;pb_done<=0;arm_fault<=0;pb_fault<=0;
  if(reset)begin
   state<=IDLE;owner<=0;last<=1;mem_req<=0;mem_addr<=0;
   plain<=0;arm_data_q<=0;pb_data<=0;pb_byte_q<=0;lane_q<=0;invalidated<=0;
  end else begin
   if(state!=IDLE&&!owner_ok)invalidated<=1;
   case(state)
    IDLE:begin
     invalidated<=0;
     if(arm_ready)begin
      last<=0;
      if(!raw_ok||arm_offset>=24'hc00000||arm_offset[1:0]!=0)begin arm_done<=1;arm_fault<=1;end
      else begin
       // Lockloadu raw DVI ROM is undumped (MAME region erased zero).
       // Its former physical backing stores authenticated tile extension.
       // Do not issue a memory request or leak any graphics bytes.
       arm_done<=1;plain<=0;arm_data_q<=0;
      end
     end else if(pb_ready)begin
      last<=1;
      if(!plain_ok||pb_addr<32'h400000||pb_addr>32'hffffff||(!pb_byte&&pb_addr[0]))begin pb_done<=1;pb_fault<=1;end
      else begin
       // Lockloadu i750 data map has no ROM mapping (open bus).
       // A legal former ROM address completes without a backing access.
       owner<=1;plain<=32'hffffffff;lane_q<=pb_addr[1:0];pb_byte_q<=pb_byte;state<=LOOK;
      end
     end
    end
    FETCH:if(mem_done)begin
     mem_req<=0;
     if(mem_fault)begin
      if(owner)begin pb_done<=1;pb_fault<=1;pb_data<=0;end
      else begin arm_done<=1;arm_fault<=1;if(SHARED_ARM_PB_WORD)plain<=0;else arm_data_q<=0;end
      state<=IDLE;
     end else if(owner)begin plain<=mem_data;state<=LOOK;end
     else begin
      arm_done<=1;
      if(!raw_ok||invalidated)arm_fault<=1;
      else if(SHARED_ARM_PB_WORD)plain<=mem_data;else arm_data_q<=mem_data;
      state<=IDLE;
     end
    end
    LOOK:state<=RESULT;
    RESULT:begin
     pb_done<=1;
     if(!plain_ok||invalidated)pb_fault<=1;
     else pb_data<=pb_byte_q?{8'b0,selected_byte}:selected_half;
     state<=IDLE;
    end
    default:begin state<=IDLE;mem_req<=0;end
   endcase
  end
 end
endmodule
