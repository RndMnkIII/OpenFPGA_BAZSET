// Original command-state engineering adapter derived from publicly documented
// openFPGA host/target command semantics. No vendor HDL. Not yet attached to
// the physical framework or execution-reset tree. One fixed opaque asset slot.
module bazset_p005_boot #(
 parameter [15:0] SLOT_ID=16'd1,
 parameter [31:0] MAX_BYTES=32'd196928,
 parameter [31:0] ASSET_BASE=32'h20000000,
 parameter integer SYNC_SIZES=0
)(
 input wire clk,reset,platform_ready,
 input wire bridge_wr,bridge_rd,input wire [31:0] bridge_addr,bridge_wdata,
 output reg [31:0] bridge_rdata,
 output wire begin_load,seal,abort_load,word_valid,output wire [31:0] expected_bytes,word_offset,word_data,
 input wire ingress_loaded,ingress_busy,ingress_error,input wire [31:0] captured_words,
 output reg run_permission
);
 localparam [31:0] BASE=32'hf8000000, PARAM=BASE+32'h20, RESP=BASE+32'h40;
 localparam [31:0] TARGET=BASE+32'h1000, TABLE=BASE+32'h2000;
 // Only accepted lengths <= MAX_BYTES are latched.
 localparam integer CAP_WIDTH=MAX_BYTES==32'hffffffff ? 32:$clog2({1'b0,MAX_BYTES}+33'd1);
 reg [CAP_WIDTH-1:0] capture_bytes;
 localparam [1:0] BOOT=0,SETUP=1,IDLE=2,RUNNING=3;
 reg [1:0] phase;
 reg [31:0] status,target_status;
 reg [31:0] args[0:3];
 reg [63:0] sizes_valid;
 wire [31:0] sizes_read;
 reg capture_open,draining,all_done,rtc_seen,target_sent,target_acked,bad_meta;
 integer i;
 wire command=bridge_wr&&bridge_addr==BASE&&bridge_wdata[31:16]==16'h434d&&!draining;
 wire [15:0] op=bridge_wdata[15:0];
 wire valid_slot=(args[0]=={16'd0,SLOT_ID});
 wire valid_length=args[1]>=64&&args[1]<=MAX_BYTES&&args[1][1:0]==0;
 wire admit=command&&op==16'h0082&&valid_slot&&valid_length&&(phase==SETUP||phase==IDLE)&&!ingress_busy;
 wire complete=command&&op==16'h008f&&capture_open;
 wire good_capture=complete&&captured_words==(capture_bytes>>2)&&!ingress_error&&!bad_meta;
 wire asset_write=bridge_wr&&capture_open&&bridge_addr[31:24]==ASSET_BASE[31:24];
 assign begin_load=!reset&&admit;
 assign seal=!reset&&good_capture;
 assign abort_load=!reset&&complete&&!good_capture;
 assign word_valid=!reset&&asset_write;
 assign expected_bytes=args[1];
 assign word_offset=bridge_addr-ASSET_BASE;
 assign word_data=bridge_wdata;
 wire [15:0] phase_code=(phase==BOOT)?16'd1:(phase==SETUP)?16'd2:(phase==IDLE)?16'd3:16'd4;
 wire table_access=bridge_addr>=TABLE&&bridge_addr<TABLE+256&&bridge_addr[1:0]==0;
 wire arg_access=bridge_addr>=PARAM&&bridge_addr<PARAM+16&&bridge_addr[1:0]==0;
 // Standalone module defaults to async read. Production endpoint enables
 // the one-cycle M10K path: physical APF holds address for 4 clk_74a edges
 // before its data sampling edge (io_bridge_peripheral.v ST_READ_0).
 generate if(SYNC_SIZES!=0)begin:g_sizes_sync
   bazset_boot_sizes_sdp32 sizes_mem(.clk(clk),.we(!reset&&bridge_wr&&table_access),
    .addr(bridge_addr[7:2]),.data(bridge_wdata),.q(sizes_read));
 end else begin:g_sizes_async
   reg [31:0] sizes[0:63];
   always @(posedge clk)if(!reset&&bridge_wr&&table_access)sizes[bridge_addr[7:2]]<=bridge_wdata;
   assign sizes_read=sizes[bridge_addr[7:2]];
 end endgenerate
 // Address is presented before BRIDGE read strobe; data must already be valid.
 always @* begin
       case(bridge_addr)
         BASE:bridge_rdata=status;
         BASE+4:bridge_rdata=32'h20;
         BASE+8:bridge_rdata=32'h40;
         TARGET:bridge_rdata=target_status;
         TARGET+4:bridge_rdata=32'h20;
         TARGET+8:bridge_rdata=32'h40;
         default:begin
           if(table_access)bridge_rdata=sizes_valid[bridge_addr[7:2]]?sizes_read:32'd0;
           else if(arg_access)bridge_rdata=args[bridge_addr[3:2]];
           else bridge_rdata=0; // response words zero: no savestate/grayscale support
         end
       endcase
     end
 always @(posedge clk)begin
   if(reset)begin
     phase<=BOOT;capture_bytes<=0;status<=0;target_status<=0;run_permission<=0;
     capture_open<=0;draining<=0;all_done<=0;rtc_seen<=0;target_sent<=0;target_acked<=0;bad_meta<=0;
     for(i=0;i<4;i=i+1)args[i]<=0;
     sizes_valid<=0;
   end else begin
     if(phase==BOOT&&platform_ready)phase<=SETUP;
     if(bridge_wr&&table_access)sizes_valid[bridge_addr[7:2]]<=1;
     if(bridge_wr&&arg_access)args[bridge_addr[3:2]]<=bridge_wdata;
     if(command)begin
       status<=32'h4f4b0000;
       case(op)
         16'h0000:status<={16'h4f4b,phase_code};
         16'h0010:begin run_permission<=0;if(phase==RUNNING)phase<=IDLE;end
         16'h0011:begin
           if(phase==IDLE&&target_acked&&ingress_loaded&&!ingress_error)begin phase<=RUNNING;run_permission<=1;end
           else status<=32'h4f4b0001;
         end
         16'h0080:status<=32'h4f4b0001; // this slot is not a persistent save
         16'h0082:begin
           if(!valid_slot||!valid_length)status<=32'h4f4b0001;
           else if((phase!=SETUP&&phase!=IDLE)||ingress_busy)status<=32'h4f4b0002;
           else begin
             phase<=SETUP;capture_bytes<=CAP_WIDTH'(args[1]);run_permission<=0;target_status<=0;capture_open<=1;all_done<=0;rtc_seen<=0;target_sent<=0;target_acked<=0;bad_meta<=0;
           end
         end
         16'h008a:if(capture_open&&(!valid_slot||args[1]!=capture_bytes))bad_meta<=1;
         16'h008f:begin
           if(good_capture)begin capture_open<=0;draining<=1;status<=32'h42550000;end
           else begin capture_open<=0;all_done<=0;status<=32'h4f4b0001;end
         end
         16'h0090:rtc_seen<=1; // RTC not used by this hardware endpoint
         16'h00a0,16'h00a4,16'h00b0,16'h00b1,16'h00b2,16'h00b8:begin end
         default:status<=32'h4f4b0001;
       endcase
     end
     if(draining&&!ingress_busy)begin
       draining<=0;
       if(ingress_loaded&&!ingress_error)begin all_done<=1;status<=32'h4f4b0000;end
       else begin all_done<=0;status<=32'h4f4b0001;end
     end
     if(phase==SETUP&&all_done&&rtc_seen&&!target_sent&&platform_ready)begin
       target_sent<=1;target_status<=32'h636d0140;phase<=IDLE;
     end
     if(bridge_wr&&bridge_addr==TARGET&&target_sent&&!target_acked)begin
       if(bridge_wdata[31:16]==16'h6275)target_status<=bridge_wdata;
       else if(bridge_wdata[31:16]==16'h6f6b)begin
         target_status<=bridge_wdata;
         if(bridge_wdata[15:0]==0)target_acked<=1;
         else phase<=SETUP;
       end
     end
   end
 end
endmodule

// One physical 64x32 M10K. Single-port (identical read/write address), same clock, read-first.
// Valid mask in caller hides stale array rows after each synchronous reset.
module bazset_boot_sizes_sdp32(
 input wire clk,we,input wire [5:0] addr,input wire [31:0] data,
 output wire [31:0] q
);
`ifdef GALAXIAN_EXPLICIT_M10K
 // The CPU address is identical for read and write. A single port with
 // OLD_DATA gives the same cycle contract without connecting any unused
 // clock or secondary RAM pins (Quartus 17 rejects those connections).
 altsyncram #(
 .operation_mode("SINGLE_PORT"),.width_a(32),.widthad_a(6),.numwords_a(64),
 .outdata_reg_a("UNREGISTERED"),.read_during_write_mode_port_a("OLD_DATA"),
 .ram_block_type("M10K"),.intended_device_family("Cyclone V"),
 .power_up_uninitialized("TRUE"),.clock_enable_input_a("BYPASS"),
 .clock_enable_output_a("BYPASS"),.width_byteena_a(1)
 ) bank(.clock0(clk),.address_a(addr),.data_a(data),.wren_a(we),.rden_a(1'b1),.q_a(q));
`else
 (* ramstyle="M10K" *) reg [31:0] contents[0:63];
 reg [31:0] rd;
 always @(posedge clk)begin
   if(we)contents[addr]<=data;
   rd<=contents[addr];
 end
 assign q=rd;
`endif
endmodule
