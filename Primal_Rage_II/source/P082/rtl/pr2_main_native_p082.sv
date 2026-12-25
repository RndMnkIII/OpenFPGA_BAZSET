// BAZSET native main memory seam. 1x and 3x must derive from one PLL.
// No packet CDC or duplicated RAM between the source PSX bus and SDRAM pins.
// The original PSX address decoder/mux must retain ROM write protection.
`default_nettype none
module pr2_main_native #(
 parameter integer BIOS_BYTES=524288,FIXED_BYTES=2097152,
 parameter integer DINOSAUR_OPTION=1,
 parameter integer CLEAR_UPPER_BYTES=6291456,
 // Only the production reset writer enables this sideband; legacy benches default off.
 parameter integer RESET_WRITE_HANDSHAKE=0, FIRST_READ_HANDSHAKE=0
)(
 input wire clk1,clk3,clk_sdram_pin,rst,sdram_reset,storage_ready,
 input wire cmd_valid,output wire cmd_ready,input wire [1:0] cmd_op,
 input wire [15:0] cmd_slot,input wire [31:0] cmd_offset,cmd_data,
 output wire core_release,boot_failed,output wire [1:0] slots_loaded,
 input wire refresh_force,
 input wire revision_verified,disable_dinosaurs,frame_tick,dma_idle,
 input wire [26:0] cpu_addr,input wire cpu_req,cpu_rnw,
 input wire runtime_read_offer_raw,runtime_read_hold,runtime_read_reset,
 output wire [4:0] diagnostic_first_read_taps,
 input wire [31:0] cpu_din,input wire [3:0] cpu_be,
 input wire cpu_dma,input wire [1:0] cpu_dma_count,input wire cpu_cache,
 output wire cpu_ack,output wire [31:0] cpu_dout,
 input wire reset_write_attempt,reset_write_selected,
 output wire reset_write_result_toggle,reset_write_admitted,reset_write_ack,
 output wire [3:0] cache_wr,output wire [31:0] cache_data,output wire [10:0] cache_addr,
 output wire dma_wr,dma_reqprocessed,output wire [31:0] dma_data,
 input wire [22:0] dmafifo_addr,input wire [31:0] dmafifo_data,input wire dmafifo_empty,
 output wire dmafifo_read,output wire ram_idle,
 input wire run_ch3_req,run_ch3_rnw,input wire [26:0] run_ch3_addr,
 input wire [31:0] run_ch3_din,input wire [3:0] run_ch3_be,
 output wire run_ch3_ack,output wire [31:0] run_ch3_dout,
 inout wire [15:0] SDRAM_DQ,output wire [12:0] SDRAM_A,
 output wire SDRAM_DQML,SDRAM_DQMH,output wire [1:0] SDRAM_BA,
 output wire SDRAM_nCS,SDRAM_nWE,SDRAM_nRAS,SDRAM_nCAS,SDRAM_CKE,SDRAM_CLK
);
 wire ch3_req,ch3_rnw,ch3_ack;wire [26:0] ch3_addr;
 wire [31:0] ch3_din,ch3_dout;wire [3:0] ch3_be;
 wire rd_ack,wr_ack;
 wire read_req,read_retained,read_cache,read_dma,read_capture_toggle;
 wire [26:0] read_addr;
 wire [1:0] read_dma_count;
 generate if(FIRST_READ_HANDSHAKE!=0)begin : first_runtime_read
  wire relay_req,relay_held,relay_cache,relay_admitted;
  wire [26:0] relay_addr;
  first_read_relay relay(.clk(clk1),.reset(rst||sdram_reset||runtime_read_reset||!core_release),
    .block_req(runtime_read_hold||!core_release),.raw_req(runtime_read_offer_raw&&!cpu_dma),
    .raw_addr(cpu_addr),.raw_cache(cpu_cache),.capture_toggle(read_capture_toggle),
    .req_out(relay_req),.retained(relay_held),.addr_out(relay_addr),.cache_out(relay_cache),.first_admitted(relay_admitted));
  // DMA continues through the existing gated direct channel. A held CPU
  // read owns this channel until the native capture toggle is observed.
  assign read_req=relay_held?relay_req:cpu_dma?(cpu_req&&cpu_rnw&&core_release):relay_req;
  assign read_retained=relay_held;
  assign read_addr=relay_held?relay_addr:cpu_addr;
  assign read_cache=relay_held?relay_cache:cpu_cache;
  assign read_dma=relay_held?1'b0:cpu_dma;
  assign read_dma_count=relay_held?2'b0:cpu_dma_count;
  // Passive P066 witness: ordinary CH1 ready, receiver-owned capture toggle,
  // actual gated retained CH1 offer, pending relay ownership, first raw offer.
  // DMA replies use dma_reqprocessed/dma_wr, not rd_ack; ch1_rnw is tied high.
  assign diagnostic_first_read_taps={rd_ack,read_capture_toggle,
    read_req&&read_retained,relay_held,runtime_read_offer_raw&&!cpu_dma&&!relay_admitted};
 end else begin : direct_runtime_read
  assign read_req=cpu_req&&cpu_rnw&&core_release;
  assign read_retained=1'b0;assign read_addr=cpu_addr;assign read_cache=cpu_cache;
  assign read_dma=cpu_dma;assign read_dma_count=cpu_dma_count;
  assign diagnostic_first_read_taps=5'b0;
 end endgenerate
 wire chosen_req,chosen_rnw,chosen_ack;wire [26:0] chosen_addr;
 wire [31:0] chosen_din,chosen_dout;wire [3:0] chosen_be;
 generate if(DINOSAUR_OPTION) begin : with_dinosaurs
  // Ignore old snapshots after a CPU store to a guard or flag word.
  // Outstanding channel-3 operations still drain; only new requests stop.
  wire in_state_page=cpu_addr[26:6]==21'h001fa3;
  wire [3:0] word_in_page=cpu_addr[5:2];
  wire watched_word=(in_state_page &&
     (word_in_page==4'h1 || word_in_page[3:1]==3'b101 || word_in_page[3:1]==3'b110))
     || cpu_addr[26:2]==25'h00204df;
  wire cpu_conflict=cpu_req && !cpu_rnw && (|cpu_be) && watched_word;
  pr2_dinosaur_option option_engine(
   .clk(clk1),.rst(rst),.core_release(core_release),.revision_verified(revision_verified),
   .disable_dinosaurs(disable_dinosaurs),.frame_tick(frame_tick),.dma_idle(dma_idle && !cpu_conflict),
   .mem_req(chosen_req),.mem_rnw(chosen_rnw),.mem_addr(chosen_addr),
   .mem_din(chosen_din),.mem_be(chosen_be),.mem_ack(chosen_ack),.mem_dout(chosen_dout));
  assign run_ch3_ack=1'b0; assign run_ch3_dout=32'b0;
 end else begin : generic_ch3
  assign chosen_req=run_ch3_req;assign chosen_rnw=run_ch3_rnw;assign chosen_addr=run_ch3_addr;
  assign chosen_din=run_ch3_din;assign chosen_be=run_ch3_be;
  assign run_ch3_ack=chosen_ack;assign run_ch3_dout=chosen_dout;
 end endgenerate
 assign cpu_ack=core_release && (rd_ack||wr_ack);
 native_boot_owner #(.BIOS_BYTES(BIOS_BYTES),.FIXED_BYTES(FIXED_BYTES),.CLEAR_UPPER_BYTES(CLEAR_UPPER_BYTES)) boot (
 .clk(clk1),.rst(rst),.backend_idle(ram_idle),.storage_ready(storage_ready),
 .cmd_valid(cmd_valid),.cmd_ready(cmd_ready),.cmd_op(cmd_op),.cmd_slot(cmd_slot),
 .cmd_offset(cmd_offset),.cmd_data(cmd_data),.core_release(core_release),
 .boot_failed(boot_failed),.slots_loaded(slots_loaded),
 .run_req(chosen_req),.run_rnw(chosen_rnw),.run_addr(chosen_addr),
 .run_din(chosen_din),.run_be(chosen_be),.run_ack(chosen_ack),.run_dout(chosen_dout),
 .ch3_req(ch3_req),.ch3_rnw(ch3_rnw),.ch3_addr(ch3_addr),.ch3_din(ch3_din),
 .ch3_be(ch3_be),.ch3_ack(ch3_ack),.ch3_dout(ch3_dout));
 psx_sdram_ctrl #(.CAS_LATENCY(3),.CS_TIED_LOW(1),.OPEN_ROW(0),.RESET_WRITE_HANDSHAKE(RESET_WRITE_HANDSHAKE)) ctrl(
 .init(sdram_reset),.clk(clk3),.clk_sdram_pin(clk_sdram_pin),.clk_base(clk1),.SDRAM_EN(1'b1),
 .SDRAM_DQ(SDRAM_DQ),.SDRAM_A(SDRAM_A),.SDRAM_DQML(SDRAM_DQML),
 .SDRAM_DQMH(SDRAM_DQMH),.SDRAM_BA(SDRAM_BA),.SDRAM_nCS(SDRAM_nCS),
 .SDRAM_nWE(SDRAM_nWE),.SDRAM_nRAS(SDRAM_nRAS),.SDRAM_nCAS(SDRAM_nCAS),
 .SDRAM_CKE(SDRAM_CKE),.SDRAM_CLK(SDRAM_CLK),.refreshForce(refresh_force && core_release),
 .ram_idle(ram_idle),.ch1_addr(read_addr),.ch1_dout(),.ch1_dout32(cpu_dout),
 .ch1_din(16'b0),.ch1_req(read_req),.ch1_retained(read_retained),.ch1_capture_toggle(read_capture_toggle),.ch1_rnw(1'b1),
 .ch1_dma(read_dma),.ch1_cntDMA(read_dma_count),.ch1_cache(read_cache),.ch1_ready(rd_ack),
 .cache_wr(cache_wr),.cache_data(cache_data),.cache_addr(cache_addr),
 .dma_wr(dma_wr),.dma_reqprocessed(dma_reqprocessed),.dma_data(dma_data),
 .ch2_addr(cpu_addr),.ch2_dout(),.ch2_din(cpu_din),
 .ch2_req(cpu_req && !cpu_rnw && core_release),.ch2_rnw(1'b0),.ch2_be(cpu_be),.ch2_ready(wr_ack),
 // Sideband is a receipt request, NOT a memory permission. The normal ch2 gate remains authoritative.
 .reset_write_attempt(reset_write_attempt),.reset_write_selected(reset_write_selected),
 .reset_write_result_toggle(reset_write_result_toggle),.reset_write_admitted(reset_write_admitted),.reset_write_ack(reset_write_ack),
 .ch3_addr(ch3_addr),.ch3_dout(ch3_dout),.ch3_din(ch3_din),.ch3_req(ch3_req),
 .ch3_rnw(ch3_rnw),.ch3_be(ch3_be),.ch3_ready(ch3_ack),
 .dmafifo_adr({4'b0,dmafifo_addr}),.dmafifo_data(dmafifo_data),
 .dmafifo_empty(dmafifo_empty || !core_release),.dmafifo_read(dmafifo_read));
endmodule
`default_nettype wire


// ROM-free generic runtime first-read relay experiment; no production change.
// Related clk1x/clk3x capture toggle comes only from receiver capture.
// Hold a single immutable payload until admission; never duplicate a read.
module first_read_relay(
 input wire clk,reset,block_req,raw_req,input wire [26:0] raw_addr,input wire raw_cache,
 input wire capture_toggle,output wire req_out,output wire retained,
 output wire [26:0] addr_out,output wire cache_out,output reg first_admitted=0
);
 reg pending=0,expected=0,wait_raw_low=0;
 reg [26:0] addr=0;reg cache_flag=0;
 assign retained=pending;
 assign req_out=!reset && !block_req && (first_admitted?(raw_req&&!wait_raw_low):pending);
 assign addr_out=first_admitted?raw_addr:addr;
 assign cache_out=first_admitted?raw_cache:cache_flag;
 always @(posedge clk) begin
  if(reset)begin pending<=0;expected<=capture_toggle;first_admitted<=0;wait_raw_low<=0;end
  else if(pending)begin
   if(capture_toggle!=expected)begin pending<=0;first_admitted<=1;wait_raw_low<=raw_req;end
  end else if(first_admitted&&wait_raw_low&&!raw_req)begin
   wait_raw_low<=0;
  end else if(!first_admitted&&raw_req)begin
   pending<=1;expected<=capture_toggle;addr<=raw_addr;cache_flag<=raw_cache;
  end
 end
endmodule
