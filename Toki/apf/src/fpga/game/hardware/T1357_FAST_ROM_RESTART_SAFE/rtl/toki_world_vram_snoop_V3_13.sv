// Copyright (c) 2026 BAZSET.
// V3-12 isolated experimental video-only mirror of retired physical SDRAM stores.
// CPU reads/writes still use authoritative SDRAM. Freeze mirror during 5120-word
// local copy, queue byte-masked writes and retire them in order after publication.
module toki_world_vram_snoop_V3_13 (
 input wire clk_sys,reset,rom_ready,capture_start,publish_start,
 input wire store_valid,
 input wire [12:0] store_offset,
 input wire [15:0] store_data,
 input wire store_hi,store_lo,
 input wire [14:0] video_ram_word,
 output wire [15:0] video_ram_data,
 output reg frame_valid,capture_busy,
 output reg [31:0] completed_captures,completed_words,
 output wire [31:0] ignored_port2_words,
 output reg protocol_error,
 output wire [24:1] phy_addr3,
 output wire [3:0] phy_len3,
 output wire phy_req3,
 input wire phy_ack3,phy_burst_valid,phy_burst_owner,
 input wire [15:0] phy_burst_dout
);
 localparam [12:0] LAST=13'd5119;
 // Separate byte RAMs support exact CPU byte lanes, no read-modify-write.
 (* ramstyle="M10K" *) reg [7:0] live_hi[0:5119],live_lo[0:5119];
 (* ramstyle="M10K" *) reg [15:0] screen_a[0:5119],screen_b[0:5119];
 (* ramstyle="M10K" *) reg [30:0] fifo[0:1023];
 reg [9:0] wr_ptr,rd_ptr;
 reg [10:0] count;
 reg read_pending;
 reg [30:0] queued;
 reg initialized,display_bank,ready_to_publish;
 reg [12:0] init_index,copy_index,copy_output_index;
 reg copy_output_valid,copy_all_issued;
 reg [15:0] copy_data;
 reg [15:0] rdata_a,rdata_b;
 wire pixel_in_range=video_ram_word>=15'h6c00 && video_ram_word<=15'h7fff;
 wire [12:0] pixel_offset=pixel_in_range ? 13'(video_ram_word-15'h6c00) : 13'd0;
 wire legal_store=store_valid && (store_hi||store_lo) && store_offset<=LAST;
 wire start_capture=capture_start && rom_ready && initialized && !protocol_error && !capture_busy && !ready_to_publish && count==0 && !read_pending;
 wire read_fifo=initialized && !capture_busy && !start_capture && count!=0 && !read_pending;
 wire direct_store=initialized && legal_store && !capture_busy && !start_capture && count==0 && !read_pending;
 wire enqueue=initialized && legal_store && !direct_store;
 wire push=enqueue && (count<11'd1024 || read_fifo);
 wire apply_queued=initialized && read_pending;
 wire apply_store=direct_store || apply_queued;
 wire [12:0] wr_index=apply_queued?queued[30:18]:store_offset;
 wire [15:0] wr_data=apply_queued?queued[15:0]:store_data;
 wire wr_hi=apply_queued?queued[17]:store_hi;
 wire wr_lo=apply_queued?queued[16]:store_lo;
 assign phy_addr3=24'd0;assign phy_len3=4'd8;assign phy_req3=1'b0;
 assign ignored_port2_words=32'd0;
 assign video_ram_data=frame_valid&&pixel_in_range ? (display_bank?rdata_b:rdata_a) : 16'd0;
 always @(posedge clk_sys) begin
  rdata_a<=screen_a[pixel_offset];rdata_b<=screen_b[pixel_offset];
  if(!reset)begin
   if(!initialized)begin live_hi[init_index]<=0;live_lo[init_index]<=0;end
   else if(apply_store)begin
    if(wr_hi)live_hi[wr_index]<=wr_data[15:8];
    if(wr_lo)live_lo[wr_index]<=wr_data[7:0];
   end
   if(capture_busy&&!copy_all_issued)copy_data<={live_hi[copy_index],live_lo[copy_index]};
   if(copy_output_valid&&display_bank)screen_a[copy_output_index]<=copy_data;
   if(copy_output_valid&&!display_bank)screen_b[copy_output_index]<=copy_data;
   if(push)fifo[wr_ptr]<={store_offset,store_hi,store_lo,store_data};
   if(read_fifo)queued<=fifo[rd_ptr];
  end
 end
 always @(posedge clk_sys) begin
  if(reset)begin
   initialized<=0;ready_to_publish<=0;init_index<=0;display_bank<=0;frame_valid<=0;capture_busy<=0;
   copy_index<=0;copy_output_index<=0;copy_output_valid<=0;copy_all_issued<=0;
   wr_ptr<=0;rd_ptr<=0;count<=0;read_pending<=0;
   completed_captures<=0;completed_words<=0;protocol_error<=0;
  end else begin
   if(!initialized)begin
    if(init_index==LAST)initialized<=1;
    else init_index<=init_index+1'b1;
    if(legal_store)protocol_error<=1;
   end
   if(store_valid&&(store_hi||store_lo)&&store_offset>LAST)protocol_error<=1;
   if(enqueue&&!push)protocol_error<=1;
   if(push)wr_ptr<=wr_ptr+1'b1;
   if(read_fifo)rd_ptr<=rd_ptr+1'b1;
   case({push,read_fifo})
    2'b10:count<=count+1'b1;
    2'b01:count<=count-1'b1;
    default:count<=count;
   endcase
   read_pending<=read_fifo;
   if(capture_start&&rom_ready&&initialized&&!start_capture)protocol_error<=1;
   if(publish_start && ready_to_publish && !protocol_error && !(enqueue&&!push))begin
    display_bank<=~display_bank;frame_valid<=1;completed_captures<=completed_captures+1'b1;ready_to_publish<=0;
   end
   if(start_capture)begin
    capture_busy<=1;copy_index<=0;copy_all_issued<=0;copy_output_valid<=0;
   end else if(capture_busy)begin
    copy_output_valid<=!copy_all_issued;
    if(!copy_all_issued)begin
     copy_output_index<=copy_index;
     if(copy_index==LAST)copy_all_issued<=1;
     else copy_index<=copy_index+1'b1;
    end
    if(copy_output_valid)begin
     completed_words<=completed_words+1'b1;
     if(copy_output_index==LAST)begin
      capture_busy<=0;copy_output_valid<=0;
      if(!protocol_error && !(enqueue&&!push))begin
       ready_to_publish<=1;
      end
     end
    end
   end else copy_output_valid<=0;
  end
 end
endmodule


// Copyright (c) 2026 BAZSET.
// V3-12 isolated experimental video-only mirror of retired physical SDRAM stores.
// CPU reads/writes still use authoritative SDRAM. Freeze mirror during 5120-word
// local copy, queue byte-masked writes and retire them in order after publication.
module toki_vram_dma_region_T973 #(parameter [12:0] LAST=5119, parameter [14:0] BASE=15'h6c00) (
 input wire clk_sys,reset,rom_ready,capture_start,publish_start,
 input wire store_valid,
 input wire [12:0] store_offset,
 input wire [15:0] store_data,
 input wire store_hi,store_lo,
 input wire [14:0] video_ram_word,
 output wire [15:0] video_ram_data,
 output reg frame_valid,capture_busy,
 output reg [31:0] completed_captures,completed_words,
 output wire [31:0] ignored_port2_words,
 output reg protocol_error,
 output wire [24:1] phy_addr3,
 output wire [3:0] phy_len3,
 output wire phy_req3,
 input wire phy_ack3,phy_burst_valid,phy_burst_owner,
 input wire [15:0] phy_burst_dout,
 output wire [63:0] video_ram_wide_data
);

 // Separate byte RAMs support exact CPU byte lanes, no read-modify-write.
 (* ramstyle="M10K" *) reg [7:0] live_hi[0:LAST],live_lo[0:LAST];

 (* ramstyle="M10K" *) reg [30:0] fifo[0:1023];
 reg [9:0] wr_ptr,rd_ptr;
 reg [10:0] count;
 reg read_pending;
 reg [30:0] queued;
 reg initialized,display_bank,ready_to_publish;
 reg [12:0] init_index,copy_index,copy_output_index;
 reg copy_output_valid,copy_all_issued;
 reg [15:0] copy_data;
 reg [15:0] rdata_a,rdata_b;
 wire pixel_in_range=video_ram_word>=BASE && video_ram_word<=BASE+LAST;
 wire [12:0] pixel_offset=pixel_in_range ? 13'(video_ram_word-BASE) : 13'd0;
 wire legal_store=store_valid && (store_hi||store_lo) && store_offset<=LAST;
 wire start_capture=capture_start && rom_ready && initialized && !protocol_error && !capture_busy && count==0 && !read_pending;
 wire read_fifo=initialized && !capture_busy && !start_capture && count!=0 && !read_pending;
 wire direct_store=initialized && legal_store && !capture_busy && !start_capture && count==0 && !read_pending;
 wire enqueue=legal_store && !direct_store;
 wire push=enqueue && (count<11'd1024 || read_fifo);
 wire apply_queued=initialized && read_pending;
 wire apply_store=direct_store || apply_queued;
 wire [12:0] wr_index=apply_queued?queued[30:18]:store_offset;
 wire [15:0] wr_data=apply_queued?queued[15:0]:store_data;
 wire wr_hi=apply_queued?queued[17]:store_hi;
 wire wr_lo=apply_queued?queued[16]:store_lo;
 assign phy_addr3=24'd0;assign phy_len3=4'd8;assign phy_req3=1'b0;
 assign ignored_port2_words=32'd0;
 assign video_ram_data=frame_valid&&pixel_in_range ? (display_bank?rdata_b:rdata_a) : 16'd0;
 genvar lane;
 generate if(LAST==13'd1023)begin : wide_sprite_screen
  wire [63:0] wide_a,wide_b;
  reg [1:0] lane_q;
  always @(posedge clk_sys)lane_q<=pixel_offset[1:0];
  for(lane=0;lane<4;lane=lane+1)begin : lanes
   wire [15:0] data_a,data_b;
   wire wr_lane=!reset&&copy_output_valid&&copy_output_index[1:0]==lane;
   toki_sprite_dma_ram_T1138 bank_a(.clk(clk_sys),.rd_addr(pixel_offset[9:2]),.rd_data(data_a),
     .wr_en(wr_lane&&display_bank),.wr_addr(copy_output_index[9:2]),.wr_data(copy_data));
   toki_sprite_dma_ram_T1138 bank_b(.clk(clk_sys),.rd_addr(pixel_offset[9:2]),.rd_data(data_b),
     .wr_en(wr_lane&&!display_bank),.wr_addr(copy_output_index[9:2]),.wr_data(copy_data));
   assign wide_a[16*lane+:16]=data_a;
   assign wide_b[16*lane+:16]=data_b;
  end
  always @* begin rdata_a=wide_a[16*lane_q+:16];rdata_b=wide_b[16*lane_q+:16];end
  assign video_ram_wide_data=frame_valid&&pixel_in_range?(display_bank?wide_b:wide_a):64'd0;
 end else begin : narrow_tile_screen
  (* ramstyle="M10K" *) reg [15:0] screen_a[0:LAST],screen_b[0:LAST];
  always @(posedge clk_sys)begin
   rdata_a<=screen_a[pixel_offset];rdata_b<=screen_b[pixel_offset];
   if(!reset&&copy_output_valid)begin
    if(display_bank)screen_a[copy_output_index]<=copy_data;
    else screen_b[copy_output_index]<=copy_data;
   end
  end
  assign video_ram_wide_data=64'd0;
 end endgenerate
 always @(posedge clk_sys) begin
  if(!reset)begin
   if(!initialized)begin live_hi[init_index]<=0;live_lo[init_index]<=0;end
   else if(apply_store)begin
    if(wr_hi)live_hi[wr_index]<=wr_data[15:8];
    if(wr_lo)live_lo[wr_index]<=wr_data[7:0];
   end
   if(capture_busy&&!copy_all_issued)copy_data<={live_hi[copy_index],live_lo[copy_index]};
   if(push)fifo[wr_ptr]<={store_offset,store_hi,store_lo,store_data};
   if(read_fifo)queued<=fifo[rd_ptr];
  end
 end
 always @(posedge clk_sys) begin
  if(reset)begin
   initialized<=0;ready_to_publish<=0;init_index<=0;display_bank<=0;frame_valid<=0;capture_busy<=0;
   copy_index<=0;copy_output_index<=0;copy_output_valid<=0;copy_all_issued<=0;
   wr_ptr<=0;rd_ptr<=0;count<=0;read_pending<=0;
   completed_captures<=0;completed_words<=0;protocol_error<=0;
  end else begin
   if(!initialized)begin
    if(init_index==LAST)initialized<=1;
    else init_index<=init_index+1'b1;
    // Early legal writes are queued while the mirror clears; replay in order.
   end
   if(store_valid&&(store_hi||store_lo)&&store_offset>LAST)protocol_error<=1;
   if(enqueue&&!push)protocol_error<=1;
   if(push)wr_ptr<=wr_ptr+1'b1;
   if(read_fifo)rd_ptr<=rd_ptr+1'b1;
   case({push,read_fifo})
    2'b10:count<=count+1'b1;
    2'b01:count<=count-1'b1;
    default:count<=count;
   endcase
   read_pending<=read_fifo;
   if(capture_start&&rom_ready&&!start_capture)protocol_error<=1;
   if(publish_start && ready_to_publish && !protocol_error && !(enqueue&&!push))begin
    display_bank<=~display_bank;frame_valid<=1;completed_captures<=completed_captures+1'b1;ready_to_publish<=0;
   end
   if(start_capture)begin
    ready_to_publish<=0;
    capture_busy<=1;copy_index<=0;copy_all_issued<=0;copy_output_valid<=0;
   end else if(capture_busy)begin
    copy_output_valid<=!copy_all_issued;
    if(!copy_all_issued)begin
     copy_output_index<=copy_index;
     if(copy_index==LAST)copy_all_issued<=1;
     else copy_index<=copy_index+1'b1;
    end
    if(copy_output_valid)begin
     completed_words<=completed_words+1'b1;
     if(copy_output_index==LAST)begin
      capture_busy<=0;copy_output_valid<=0;
      if(!protocol_error && !(enqueue&&!push))begin
       ready_to_publish<=1;
      end
     end
    end
   end else copy_output_valid<=0;
  end
 end
endmodule



// T973 experimental command-qualified independent video DMA.
// Each region retains the previous complete displayed snapshot until safe
// publication. Dedicated sprite BRAM read port removes a second 1024-word
// copy and contention with tile/palette fetches. Tile-only startup is valid;
// sprite renderer remains disabled until a genuine sprite DMA publishes.
module toki_world_split_dma_T973(
 input wire clk_sys,reset,rom_ready,tile_trigger,sprite_trigger,publish_start,
 input wire store_valid,input wire [12:0] store_offset,input wire [15:0] store_data,
 input wire store_hi,store_lo,input wire [14:0] tile_word,input wire [9:0] sprite_word,
 output wire [15:0] tile_data,sprite_data,
 output wire tile_valid,sprite_valid,busy,tile_error,sprite_error,
 output wire [31:0] tile_copies,sprite_copies,tile_words,sprite_words,
 output wire [63:0] sprite_wide_data);
wire tb,sb;
assign busy=tb||sb;
toki_vram_dma_region_T973 #(.LAST(13'd4095),.BASE(15'h7000)) tiles(
 .clk_sys(clk_sys),.reset(reset),.rom_ready(rom_ready),.capture_start(tile_trigger),.publish_start(publish_start),
 .store_valid(store_valid&&store_offset>=13'd1024),.store_offset(store_offset-13'd1024),
 .store_data(store_data),.store_hi(store_hi),.store_lo(store_lo),
 .video_ram_word(tile_word),.video_ram_data(tile_data),.frame_valid(tile_valid),.capture_busy(tb),
 .completed_captures(tile_copies),.completed_words(tile_words),.ignored_port2_words(),.protocol_error(tile_error),
 .phy_addr3(),.phy_len3(),.phy_req3(),.phy_ack3(1'b0),.phy_burst_valid(1'b0),.phy_burst_owner(1'b0),.phy_burst_dout(16'd0),.video_ram_wide_data());
toki_vram_dma_region_T973 #(.LAST(13'd1023),.BASE(15'h6c00)) sprites(
 .clk_sys(clk_sys),.reset(reset),.rom_ready(rom_ready),.capture_start(sprite_trigger),.publish_start(publish_start),
 .store_valid(store_valid&&store_offset<13'd1024),.store_offset(store_offset),
 .store_data(store_data),.store_hi(store_hi),.store_lo(store_lo),
 .video_ram_word({5'b11011,sprite_word}),.video_ram_data(sprite_data),.frame_valid(sprite_valid),.capture_busy(sb),
 .completed_captures(sprite_copies),.completed_words(sprite_words),.ignored_port2_words(),.protocol_error(sprite_error),
 .phy_addr3(),.phy_len3(),.phy_req3(),.phy_ack3(1'b0),.phy_burst_valid(1'b0),.phy_burst_owner(1'b0),.phy_burst_dout(16'd0),.video_ram_wide_data(sprite_wide_data));
endmodule

// Isolated synchronous simple-dual-port RAM. No reset, no conditional
// read or output mux inside memory process. Explicit small addresses.
module toki_sprite_dma_ram_T1138(input wire clk,input wire [7:0] rd_addr,
 output reg [15:0] rd_data,input wire wr_en,input wire [7:0] wr_addr,input wire [15:0] wr_data);
 (* ramstyle="M10K" *) reg [15:0] mem[0:255];
 always @(posedge clk) rd_data<=mem[rd_addr];
 always @(posedge clk) if(wr_en)mem[wr_addr]<=wr_data;
endmodule
