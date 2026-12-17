// P007 explicit synchronous M10K HuC program cache (alternative source file). Continuously sample address and synchronously
// look up complete 16-bit word, as the original sound mirror does. A hit does
// not traverse the four-state request adapter or the external word arbiter.
// Miss request stays stable through completion. No speculative reads.
module dg_pocket_sound_huc_fast_p005 #(
 parameter AW=10, HELD_FILL_FORWARD=0
)(
 input wire clk,reset,flush, input wire [15:0] cpu_addr,
 input wire cpu_rom_read, output wire cpu_wait_n,output wire [7:0] cpu_data,
 output wire bus_fault,idle,output wire mem_req,output wire[14:0] mem_addr,
 input wire mem_done,mem_fault,input wire[15:0] mem_data
);
 localparam TW=15-AW;
 localparam [AW:0] DEPTH=1<<AW;
 // The old conditional q <= lines[ix] / fill bypass caused Q003 Quartus
 // 17 to implement all 21,504 line bits in logic. Keep the same timing
 // with an unconditional registered RAM read and a parallel fill bypass.
 wire [TW+15:0] ram_q;
 reg [TW+15:0] fill_q;
 reg fill_q_valid;
 // The selected HuC arbiter holds its completed response through
 // the full fill-forward cycle; held changes only on a later miss.
 // Generic callers continue to capture a separate forwarding word.
 wire [TW+15:0] q=fill_q_valid?(HELD_FILL_FORWARD?fill_data:fill_q):ram_q;
 // Q007: lazy-clear bitmap in synchronous block RAM. One resettable bit
 // per 32-line group; stale data is never consulted until that group is
 // written. Capture the old bitmap when launching a miss (only one
 // outstanding fill). Fill bypass aligns bitmap and data on collision.
 localparam integer GW=AW-5;
 localparam integer GROUPS=32'd1<<GW;
 reg [GROUPS-1:0] group_valid;
 // Q012: the same register captures the old bitmap at miss launch, then
 // captures the OR-ed new bitmap at fill for one-cycle read forwarding.
 // Pending and fill_q_valid cannot overlap with another launch that would
 // overwrite this state before forwarding is observed.
 reg [31:0] held_bitmap;
 wire [31:0] bitmap_ram_q;
 wire [31:0] bitmap_q=fill_q_valid?held_bitmap:bitmap_ram_q;
 wire [31:0] live_bitmap=group_valid[ix[AW-1:5]]?bitmap_q:32'd0;
 wire [31:0] fill_bitmap=held_bitmap|(32'b1<<held[4:0]);
 wire bitmap_write=fill;
 reg [14:0] qaddr,held;
 reg pending,sticky_fault,failed_valid;
 // A failed response pertains to held. Whenever another request
 // changes held, failed_valid is cleared at that same edge (different
 // word address), so a separate copy of the failed address is redundant.
 wire [14:0] word_addr=cpu_addr[15:1];
 wire [AW-1:0] ix=word_addr[AW-1:0];
 wire hit=(qaddr==word_addr)&&live_bitmap[ix[4:0]]&&(q[TW+15:16]==word_addr[14:AW]);
 wire failed=failed_valid&&(held==word_addr);
 assign cpu_wait_n=!cpu_rom_read||hit||failed;
 assign cpu_data=failed?8'd0:cpu_addr[0]?q[15:8]:q[7:0];
 assign mem_req=pending;assign mem_addr=held;assign idle=!pending;assign bus_fault=sticky_fault;
 wire fill=pending&&mem_done&&!mem_fault&&!reset;
 wire [TW+15:0] fill_data={held[14:AW],mem_data};
 // Bypass makes any read/write collision unobservable on the fill edge.
 // On every nonfill edge read_addr, qaddr and data advance together.
 always @(posedge clk)begin
  fill_q_valid<=fill;
  if(fill)begin if(!HELD_FILL_FORWARD)fill_q<=fill_data;qaddr<=held;end
  else qaddr<=word_addr;
 end
 `ifdef SIMULATION
 reg [TW+15:0] lines[0:DEPTH-1],read_q;
 always @(posedge clk)begin
  read_q<=lines[ix];
  if(fill)lines[held[AW-1:0]]<=fill_data;
 end
 assign ram_q=read_q;
 `else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(TW+16),.widthad_a(AW),.numwords_a(DEPTH),
  .width_b(TW+16),.widthad_b(AW),.numwords_b(DEPTH),
  .width_byteena_a(1),.width_byteena_b(1),
  .address_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
  .read_during_write_mode_mixed_ports("OLD_DATA"),
  .ram_block_type("M10K"),.intended_device_family("Cyclone V"),
  .power_up_uninitialized("TRUE")
 ) line_ram(.clock0(clk),.clocken0(1'b1),
  .address_a(held[AW-1:0]),.data_a(fill_data),.wren_a(fill),.rden_a(1'b0),.q_a(),
  .address_b(ix),.data_b({(TW+16){1'b0}}),.wren_b(1'b0),.rden_b(1'b1),.q_b(ram_q),
  .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),
  .aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif
 // No RAM reset or read enable; the group mask implements instant flush.
 // Q112: production AW=10 bitmap is 32x32: two 32x16 MLAB lanes.
 // The registered read address gives the same lookup edge as M10K.
 // Any possible same-edge read/write ambiguity is hidden by existing
 // fill_q_valid/held_bitmap forwarding, including moved CPU addresses.
 // Other geometries preserve the exact Q070 primitive and behavior.
  genvar lane;
  generate
 if(AW==10)begin:bitmap_mlab
  reg [4:0] separate_raddr;
  always @(posedge clk)if(!HELD_FILL_FORWARD)separate_raddr<=ix[AW-1:5];
  // When fill_q_valid is 0, qaddr and old raddr sample identical
  // addresses; on a fill the bitmap is explicitly forwarded instead.
  wire [4:0] raddr=HELD_FILL_FORWARD?qaddr[AW-1:5]:separate_raddr;
  for(lane=0;lane<2;lane=lane+1)begin:piece
   dg_pocket_runtime_audio_tag_p007 ram(.clk(clk),.we(bitmap_write),
    .wa(held[AW-1:5]),.ra(raddr),.wd(fill_bitmap[lane*16+:16]),
    .q(bitmap_ram_q[lane*16+:16]));
  end
 end else begin:bitmap_m10k
 `ifdef SIMULATION
 reg [31:0] bitmap_mem[0:GROUPS-1],bitmap_read;
 always @(posedge clk)begin
  bitmap_read<=bitmap_mem[ix[AW-1:5]];
  if(bitmap_write)bitmap_mem[held[AW-1:5]]<=fill_bitmap;
 end
 assign bitmap_ram_q=bitmap_read;
 `else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(32),.widthad_a(GW),.numwords_a(GROUPS),
  .width_b(32),.widthad_b(GW),.numwords_b(GROUPS),
  .width_byteena_a(1),.width_byteena_b(1),
  .address_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
  .read_during_write_mode_mixed_ports("OLD_DATA"),
  .ram_block_type("M10K"),.intended_device_family("Cyclone V"),
  .power_up_uninitialized("TRUE")
 ) bitmap_ram(.clock0(clk),.clocken0(1'b1),
  .address_a(held[AW-1:5]),.data_a(fill_bitmap),.wren_a(bitmap_write),.rden_a(1'b0),.q_a(),
  .address_b(ix[AW-1:5]),.data_b(32'd0),.wren_b(1'b0),.rden_b(1'b1),.q_b(bitmap_ram_q),
  .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),
  .aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif
 end
  endgenerate
 always @(posedge clk) begin
  if(reset) begin group_valid<=0;held_bitmap<=0;pending<=0;held<=0;sticky_fault<=0;failed_valid<=0;end
  else if(flush&&!pending)begin group_valid<=0;sticky_fault<=0;failed_valid<=0;end
  else begin
   if(failed_valid&&word_addr!=held)failed_valid<=0;
   // Avoid a false miss when address has just changed and read data is
   // still the previous address. Continuous sync lookup resolves next edge.
   if(!pending&&cpu_rom_read&&(qaddr==word_addr)&&!hit&&!failed)begin pending<=1;held<=word_addr;held_bitmap<=live_bitmap;end
   if(pending&&mem_done)begin pending<=0;if(mem_fault)begin sticky_fault<=1;failed_valid<=1;end
    else begin group_valid[held[AW-1:5]]<=1;held_bitmap<=fill_bitmap;end
   end
  end
 end
endmodule
