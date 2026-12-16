// P003: independent logical clients, existing canonical DECO32 word mapping.
// Every client may have one outstanding transaction; downstream bank arbiters
// alone serialize requests targeting the same physical chip. Same held-request
// source protocol and load-epoch invalidation as dg_pocket_runtime_fabric.
// Order: ARM=0, mutable DVI=1, GFX=2, AUDIO=3. No upload/raw-DVI endpoint.
module dg_pocket_runtime_fabric_split_audio6 #(parameter integer ARM_STAGE_CACHE_LINES=1)(
 input wire clk,cold_reset,game_ready,quiesce,gfx_urgent,
 output wire ready,idle,quiesced,
 input wire arm_req,arm_ram,arm_write,input wire [20:0] arm_addr,
 input wire [31:0] arm_wdata,input wire [3:0] arm_mask,
 output wire arm_done,arm_fault,output wire [31:0] arm_data,output wire [63:0] arm_line,
 input wire dvi_req,dvi_write,input wire [21:0] dvi_addr,
 input wire [31:0] dvi_wdata,input wire [3:0] dvi_mask,
 output wire dvi_done,dvi_fault,output wire [31:0] dvi_data,
 input wire gfx_req,input wire [23:0] gfx_addr,input wire [2:0] gfx_words,input wire gfx_extra_tile,
 output wire gfx_done,gfx_fault,output wire [63:0] gfx_data,
 input wire audio_req,input wire [1:0] audio_region,input wire [18:0] audio_addr,
 output wire audio_done,audio_fault,output wire [7:0] audio_data,
 output wire [3:0] runtime_req,runtime_write,output wire [99:0] runtime_addr,
 output wire [11:0] runtime_words,output wire [255:0] runtime_wdata,
 output wire [31:0] runtime_mask,input wire [3:0] runtime_done,runtime_fault,
 input wire [255:0] runtime_rdata
);
 wire reset=cold_reset||!game_ready;
 wire active_game=game_ready&&!cold_reset;
 wire [3:0] req={audio_req,gfx_req,dvi_req,arm_req};
 wire [3:0] done,fault,busy;
 wire [255:0] result;
 assign ready=active_game&&!quiesce;
 assign idle=!(|busy)&&!(|req);
 assign quiesced=quiesce&&idle;
 assign {audio_done,gfx_done,dvi_done,arm_done}=done;
 assign {audio_fault,gfx_fault,dvi_fault,arm_fault}=fault;
 assign arm_line=result[63:0];assign arm_data=arm_line[31:0];
 assign dvi_data=result[95:64];assign gfx_data=result[191:128];
 assign audio_data=result[199:192];
 wire [23:0] arm_word={3'b0,arm_ram,arm_addr[20:1]};
 wire arm_error=(|arm_addr[1:0])||(arm_ram&&arm_addr>=21'h20000)||(!arm_ram&&arm_write);
 wire [23:0] dvi_word=24'h900000+{1'b0,dvi_addr,1'b0};
 wire dvi_error=dvi_addr>=22'h40000;
 // Upper 4 MiB tile page occupies slot4 + 1 MiB, SDRAM word A00000..BFFFFF.
 wire [23:0] gfx_word=gfx_extra_tile?{3'b101,gfx_addr[21:1]}:(24'h200000+{1'b0,gfx_addr[23:1]});
 // Q159: 0xd40000 is a 2^18 boundary; the explicit terminal quad
 // comparison was already subsumed by the low-byte all-ones test.
 wire gfx_error=(gfx_words!=2&&gfx_words!=4)||(|gfx_addr[1:0])||
   (gfx_extra_tile?((|gfx_addr[23:22])||gfx_words!=4):gfx_addr[23:18]>=6'h35)||
   (gfx_words==4&&(&gfx_addr[9:2]));
 reg [8:0] audio_base;
 always @* case(audio_region)
 0:audio_base=9'h022;1:audio_base=9'h023;2:audio_base=9'h02b;default:audio_base=9'h033;
 endcase
 wire [8:0] audio_upper=audio_base+{6'b0,audio_addr[18:16]};
 wire [23:0] audio_word={audio_upper,audio_addr[15:1]};
 wire audio_error=audio_region==0&&audio_addr>=19'h10000;
 // gfx_urgent deliberately does not affect independent clients. GFX has
 // its own endpoint; physical shared-bank contentions are round robin.
 // ROM cacheable still selects aligned four-word fills, even if duplicate storage is disabled.
 dg_pocket_runtime_split_port #(.CACHE_LINES(ARM_STAGE_CACHE_LINES)) arm(
 .clk(clk),.reset(reset),.req(arm_req&&active_game),.error(arm_error),
 .write(arm_write),.addr(arm_word),.words(3'd2),.wdata({32'b0,arm_wdata}),.mask({4'b0,arm_mask}),
 .cacheable(!arm_ram&&!arm_write),.slot(1'b0),.byte_mode(1'b0),.byte_lane(1'b0),
 .done(done[0]),.fault(fault[0]),.busy(busy[0]),.result(result[63:0]),
 .mem_req(runtime_req[0]),.mem_write(runtime_write[0]),.mem_addr(runtime_addr[24:0]),.mem_words(runtime_words[2:0]),
 .mem_wdata(runtime_wdata[63:0]),.mem_mask(runtime_mask[7:0]),.mem_done(runtime_done[0]),.mem_fault(runtime_fault[0]),.mem_data(runtime_rdata[63:0]));
 dg_pocket_runtime_split_port #(.CACHE_LINES(0)) dvi(
 .clk(clk),.reset(reset),.req(dvi_req&&active_game),.error(dvi_error),
 .write(dvi_write),.addr(dvi_word),.words(3'd2),.wdata({32'b0,dvi_wdata}),.mask({4'b0,dvi_mask}),
 .cacheable(1'b0),.slot(1'b0),.byte_mode(1'b0),.byte_lane(1'b0),
 .done(done[1]),.fault(fault[1]),.busy(busy[1]),.result(result[127:64]),
 .mem_req(runtime_req[1]),.mem_write(runtime_write[1]),.mem_addr(runtime_addr[49:25]),.mem_words(runtime_words[5:3]),
 .mem_wdata(runtime_wdata[127:64]),.mem_mask(runtime_mask[15:8]),.mem_done(runtime_done[1]),.mem_fault(runtime_fault[1]),.mem_data(runtime_rdata[127:64]));
 dg_pocket_runtime_split_port #(.CACHE_LINES(0)) gfx(
 .clk(clk),.reset(reset),.req(gfx_req&&active_game),.error(gfx_error),
 .write(1'b0),.addr(gfx_word),.words(gfx_words),.wdata(64'b0),.mask(8'hff),
 .cacheable(1'b0),.slot(1'b0),.byte_mode(1'b0),.byte_lane(1'b0),
 .done(done[2]),.fault(fault[2]),.busy(busy[2]),.result(result[191:128]),
 .mem_req(runtime_req[2]),.mem_write(runtime_write[2]),.mem_addr(runtime_addr[74:50]),.mem_words(runtime_words[8:6]),
 .mem_wdata(runtime_wdata[191:128]),.mem_mask(runtime_mask[23:16]),.mem_done(runtime_done[2]),.mem_fault(runtime_fault[2]),.mem_data(runtime_rdata[191:128]));
 // P004 isolated sample-address-bank partition. The two address halves
 // of each banked OKI1/OKI2 chip cannot evict each other. HuC remains slot0;
 // OKI3 retains one full-tag slot because region is fixed by selected game.
 // A bank switch does not invalidate immutable data; reload still resets tags.
 // Region/half-slot uniquely identifies the upper ROM segment modulo 8:
 // for any legal request in the same slot, the possible 64 KiB segments
 // form a contiguous range of at most eight. Its low three bits plus
 // address[15:3] suffice for an exact line tag. No alias is introduced.
 localparam integer AC=6;
 reg [2:0] audio_slot;
 always @* case(audio_region)
  0:audio_slot=3'd0;
  1:audio_slot=audio_addr[18]?3'd2:3'd1;
  2:audio_slot=audio_addr[18]?3'd4:3'd3;
  default:audio_slot=3'd5;
 endcase
 dg_pocket_runtime_split_port #(.CACHE_LINES(AC),.TAG_WIDTH(16),.MLAB_TAG(1)) audio(
 .clk(clk),.reset(reset),.req(audio_req&&active_game),.error(audio_error),
 .write(1'b0),.addr(audio_word),.words(3'd1),.wdata(64'b0),.mask(8'h03),
 .cacheable(1'b1),.slot(audio_slot),.byte_mode(1'b1),.byte_lane(audio_addr[0]),
 .done(done[3]),.fault(fault[3]),.busy(busy[3]),.result(result[255:192]),
 .mem_req(runtime_req[3]),.mem_write(runtime_write[3]),.mem_addr(runtime_addr[99:75]),.mem_words(runtime_words[11:9]),
 .mem_wdata(runtime_wdata[255:192]),.mem_mask(runtime_mask[31:24]),.mem_done(runtime_done[3]),.mem_fault(runtime_fault[3]),.mem_data(runtime_rdata[255:192]));
endmodule
