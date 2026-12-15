// Generic one-slot external-data bridge adapter. No game data or map.
// Connect slot requests/completion and reset-exit level to a known-good APF handler.
// All inputs except core read/index are synchronous to bridge_clk.
module apf_external_asset_adapter #(
 parameter integer WORDS=8, AW=$clog2(WORDS),
 parameter [15:0] SLOT_ID=16'h0010,
 parameter [31:0] BASE_ADDR=32'h10000000
)(
 input wire bridge_clk,core_clk,reset_n,
 input wire slot_request,input wire [15:0] slot_id,
 input wire [31:0] slot_bytes,
 output reg slot_ack,slot_ok,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_data,
 input wire bridge_little_endian,input wire all_complete,host_reset_n,
 output wire setup_done,core_active,
 input wire core_read,input wire [AW-1:0] core_index,
 output wire [31:0] core_data,output wire core_valid
);
 reg slot_seen,complete_d,host_reset_d,receiving;
 reg restart_pending;
 wire loaded,busy,reject;
 wire in_range=(bridge_addr>=BASE_ADDR && bridge_addr-BASE_ADDR<WORDS*4);
 wire begin_load=slot_request && !slot_seen && slot_id==SLOT_ID
    && slot_bytes==WORDS*4 && !host_reset_n && !host_reset_d && !busy;
 wire commit_load=receiving && all_complete && !complete_d;
 wire push_word=receiving && bridge_wr && in_range;
 wire [31:0] idx=bridge_addr[1:0]==0 ? (bridge_addr-BASE_ADDR)>>2 : 32'hffffffff;
 wire [31:0] normalized=bridge_little_endian ? bridge_data :
   {bridge_data[7:0],bridge_data[15:8],bridge_data[23:16],bridge_data[31:24]};
 wire host_start_edge=host_reset_n && !host_reset_d;
 // Defer only an already-loaded store's restart through its busy CDC transition.
 // Unloaded/partially loaded stores still reject a premature first boot.
 wire defer_restart=host_start_edge && loaded && busy;
 wire start_run=(host_start_edge && !defer_restart) ||
   (restart_pending && host_reset_n && loaded && !busy);
 wire stop_run=!host_reset_n && host_reset_d;
 assign setup_done=loaded && !receiving;
 always @(posedge bridge_clk or negedge reset_n) begin
   if(!reset_n) begin
     slot_seen<=0;slot_ack<=0;slot_ok<=0;
     complete_d<=0;host_reset_d<=0;receiving<=0;
     restart_pending<=0;
   end else begin
     complete_d<=all_complete;host_reset_d<=host_reset_n;
     if(!host_reset_n || !loaded || start_run) restart_pending<=0;
     else if(defer_restart) restart_pending<=1;
     if(!slot_request) begin slot_seen<=0;slot_ack<=0;slot_ok<=0;end
     else if(!slot_seen) begin
       slot_seen<=1;slot_ack<=1;slot_ok<=begin_load;
     end
     if(begin_load) receiving<=1;
     else if(commit_load || reject) receiving<=0;
   end
 end
 external_word_store #(.WORDS(WORDS),.AW(AW)) store(
   .bridge_clk(bridge_clk),.core_clk(core_clk),.reset_n(reset_n),
   .begin_load(begin_load),.push_word(push_word),.commit_load(commit_load),
   .start_run(start_run),.stop_run(stop_run),
   .word_index(idx),.word_data(normalized),.reject(reject),
   .loaded(loaded),.busy(busy),.core_active(core_active),
   .core_read(core_read),.core_index(core_index),.core_data(core_data),.core_valid(core_valid));
endmodule
