// P003: independent logical clients, existing canonical DECO32 word mapping.
// Every client may have one outstanding transaction; downstream bank arbiters
// alone serialize requests targeting the same physical chip. Same held-request
// source protocol and load-epoch invalidation as dg_pocket_runtime_fabric.
// Order: ARM=0, mutable DVI=1, GFX=2, AUDIO=3. No upload/raw-DVI endpoint.
module dg_pocket_runtime_fabric_split #(parameter integer OKI2_EXTRA=0)(
 input wire clk,cold_reset,game_ready,quiesce,gfx_urgent,
 output wire ready,idle,quiesced,
 input wire arm_req,arm_ram,arm_write,input wire [20:0] arm_addr,
 input wire [31:0] arm_wdata,input wire [3:0] arm_mask,
 output wire arm_done,arm_fault,output wire [31:0] arm_data,output wire [63:0] arm_line,
 input wire dvi_req,dvi_write,input wire [21:0] dvi_addr,
 input wire [31:0] dvi_wdata,input wire [3:0] dvi_mask,
 output wire dvi_done,dvi_fault,output wire [31:0] dvi_data,
 input wire gfx_req,input wire [23:0] gfx_addr,input wire [2:0] gfx_words,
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
 wire [23:0] gfx_word=24'h200000+{1'b0,gfx_addr[23:1]};
 wire gfx_error=(gfx_words!=2&&gfx_words!=4)||(|gfx_addr[1:0])||gfx_addr>=24'hd40000||
   (gfx_words==4&&(gfx_addr[23:2]==22'h34ffff||(&gfx_addr[9:2])));
 reg [8:0] audio_base;
 always @* case(audio_region)
 0:audio_base=9'h022;1:audio_base=9'h023;2:audio_base=9'h02b;default:audio_base=9'h033;
 endcase
 wire [8:0] audio_upper=audio_base+{6'b0,audio_addr[18:16]};
 wire [23:0] audio_word={audio_upper,audio_addr[15:1]};
 wire audio_error=audio_region==0&&audio_addr>=19'h10000;
 // gfx_urgent deliberately does not affect independent clients. GFX has
 // its own endpoint; physical shared-bank contentions are round robin.
 dg_pocket_runtime_split_port #(.CACHE_LINES(1)) arm(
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
 localparam integer AC=OKI2_EXTRA?11:4;
 localparam integer AS=$clog2(AC);
 wire [2:0] ok2_index=audio_word[4:2]^audio_word[7:5];
 // For extra OKI2 use slots 3..10; region 3 reuses unused slot 2.
 wire [AS-1:0] audio_slot=OKI2_EXTRA?
   (audio_region==2?AS'(3+ok2_index):audio_region==3?AS'(2):AS'(audio_region)):AS'(audio_region);
 dg_pocket_runtime_split_port #(.CACHE_LINES(AC)) audio(
 .clk(clk),.reset(reset),.req(audio_req&&active_game),.error(audio_error),
 .write(1'b0),.addr(audio_word),.words(3'd1),.wdata(64'b0),.mask(8'h03),
 .cacheable(1'b1),.slot(audio_slot),.byte_mode(1'b1),.byte_lane(audio_addr[0]),
 .done(done[3]),.fault(fault[3]),.busy(busy[3]),.result(result[255:192]),
 .mem_req(runtime_req[3]),.mem_write(runtime_write[3]),.mem_addr(runtime_addr[99:75]),.mem_words(runtime_words[11:9]),
 .mem_wdata(runtime_wdata[255:192]),.mem_mask(runtime_mask[31:24]),.mem_done(runtime_done[3]),.mem_fault(runtime_fault[3]),.mem_data(runtime_rdata[255:192]));
endmodule

module dg_pocket_runtime_split_port #(parameter integer CACHE_LINES=0,
 parameter integer SW=(CACHE_LINES<2)?1:$clog2(CACHE_LINES),
 parameter integer TAG_WIDTH=22, parameter integer MLAB_TAG=0)(
 input wire clk,reset,req,error,write,input wire [23:0] addr,input wire [2:0] words,
 input wire [63:0] wdata,input wire [7:0] mask,
 input wire cacheable,input wire [SW-1:0] slot,input wire byte_mode,byte_lane,
 output wire done,fault,busy,output wire [63:0] result,
 output reg mem_req,mem_write,output reg [24:0] mem_addr,output reg [2:0] mem_words,
 output reg [63:0] mem_wdata,output reg [7:0] mem_mask,
 input wire mem_done,mem_fault,input wire [63:0] mem_data
);
 reg error_reply,cache_reply,cache_fill,lane_q,byte_q;
 reg [1:0] word_shift;
 reg [SW-1:0] slot_q;
 wire cache_hit;
 wire [63:0] cached_data;
 wire will_cache=cacheable&&!error;
 assign done=error_reply||cache_reply||(mem_req&&mem_done);
 assign busy=mem_req||error_reply||cache_reply;
 assign fault=done&&(error_reply||(mem_req&&mem_fault));
 wire [63:0] response=(cache_reply?cached_data:mem_data)>>({word_shift,4'b0});
 assign result=fault?64'b0:byte_q?{56'b0,(lane_q?response[15:8]:response[7:0])}:response;
 genvar g;
 generate if(CACHE_LINES>0) begin:cache
 reg [CACHE_LINES-1:0] valid;
 wire [TAG_WIDTH-1:0] tag_read;
 wire tag_write=!reset&&cache_fill&&mem_req&&mem_done&&!mem_fault;
 wire [TAG_WIDTH-1:0] tag_input=mem_addr[TAG_WIDTH+1:2];
 if(MLAB_TAG)begin:mlab_tag
  // Input and output address differ: lookup is live request, fill is held slot.
  // A fill occurs while mem_req is still busy; no lookup is accepted that edge.
  dg_pocket_runtime_audio_tag_p007 ram(.clk(clk),.we(tag_write),
   .wa(5'(slot_q)),.ra(5'(slot)),.wd(tag_input),.q(tag_read));
 end else begin:reg_tag
  reg [TAG_WIDTH-1:0] tags[0:CACHE_LINES-1];
  always @(posedge clk)if(tag_write)tags[slot_q]<=tag_input;
  assign tag_read=tags[slot];
 end
 // Q016: the ARM port has one hard-wired slot and a 64-bit cache line.
 // A scalar register avoids the two extremely low-fill M10Ks used by Q015.
 // Cache hit, tag, fill enable, reset invalidation, and cycle timing stay unchanged.
 assign cache_hit=will_cache&&valid[slot]&&tag_read==addr[TAG_WIDTH+1:2];
 if(CACHE_LINES==1)begin:single_line_register
  (* ramstyle="logic" *) reg [63:0] line;
  assign cached_data=slot_q=='0?line:64'bx;
  always @(posedge clk)begin
   if(reset)valid<=0;
   else if(cache_fill&&mem_req&&mem_done&&!mem_fault)begin
    valid[slot_q]<=1;
    if(slot_q=='0)line<=mem_data;
   end
  end
 end else if(MLAB_TAG&&CACHE_LINES==6)begin:audio6_mlab_memory
  // Q099: replace the fitted 6x64 (384 useful bits) two-M10K array
  // with four existing async-read MLAB leaves. Only six slots are
  // reachable by the production audio6 wrapper; no change to tags,
  // valid bits, fill event, response edges, or cache policy.
  for(g=0;g<4;g=g+1)begin:lane
   dg_pocket_runtime_audio_tag_p007 ram(.clk(clk),.we(tag_write),
    .wa(5'(slot_q)),.ra(5'(slot_q)),.wd(mem_data[g*16+:16]),.q(cached_data[g*16+:16]));
  end
  always @(posedge clk)begin
   if(reset)valid<=0;
   else if(tag_write)valid[slot_q]<=1;
  end
 end else begin:multi_line_memory
  // Original Q015 multiple-slot memory process, deliberately unchanged.
  reg [63:0] lines [0:CACHE_LINES-1];
  assign cached_data=lines[slot_q];
  always @(posedge clk)begin
   if(reset)valid<=0;
   else if(cache_fill&&mem_req&&mem_done&&!mem_fault) begin
    valid[slot_q]<=1;lines[slot_q]<=mem_data;
   end
  end
 end
 end else begin:none
 assign cache_hit=1'b0;assign cached_data=0;
 end endgenerate
 always @(posedge clk)begin
 if(reset)begin
  error_reply<=0;cache_reply<=0;cache_fill<=0;lane_q<=0;byte_q<=0;word_shift<=0;slot_q<=0;
  mem_req<=0;mem_write<=0;mem_addr<=0;mem_words<=0;mem_wdata<=0;mem_mask<=0;
 end else if(done)begin
  mem_req<=0;error_reply<=0;cache_reply<=0;
 end else if(!busy&&req)begin
  error_reply<=error;cache_reply<=cache_hit;cache_fill<=will_cache;
  lane_q<=byte_lane;byte_q<=byte_mode;word_shift<=will_cache?addr[1:0]:2'b0;slot_q<=slot;
  mem_req<=!error&&!cache_hit;mem_write<=write;
  mem_addr<=will_cache?{1'b0,addr[23:2],2'b0}:{1'b0,addr};
  mem_words<=will_cache?3'd4:words;mem_wdata<=wdata;mem_mask<=will_cache?8'hff:mask;
 end
 end
endmodule

// One Cyclone V async-read MLAB, no additional response cycle.
module dg_pocket_runtime_audio_tag_p007(input wire clk,we,input wire [4:0] wa,ra,input wire [15:0] wd,output wire [15:0] q);
`ifdef SIMULATION
 reg [15:0] mem[0:31];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign q=mem[ra];
`else
 altdpram #(.width(16),.widthad(5),.numwords(32),
   .intended_device_family("Cyclone V"),.ram_block_type("MLAB"),
   .lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),
   .outdata_reg("UNREGISTERED"),.read_during_write_mode_mixed_ports("DONT_CARE"),
   .width_byteena(1)) ram(
   .wren(we),.data(wd),.wraddress(wa),.inclock(clk),.inclocken(1'b1),
   .rden(1'b1),.rdaddress(ra),.wraddressstall(1'b0),.rdaddressstall(1'b0),
   .byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(q));
`endif
endmodule
