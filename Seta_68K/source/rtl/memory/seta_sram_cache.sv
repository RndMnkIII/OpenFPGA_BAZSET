// GPL-3.0. Source-only experimental cache for external Pocket SRAM.
// Synchronous tag+word lookup for block RAM inference. All writes complete
// in physical SRAM before frontend ready returns; never write back stale data.
// All CPU, ROM-NVRAM byte loads, and other SRAM accessors MUST use this port.
module seta_sram_cache #(
 parameter integer INDEX_BITS=7     // 128 * (valid + 10 tag + 16 data) bits
)(
 input wire clk,reset,req,we,
 input wire [16:0] addr,
 input wire [15:0] wdata,
 input wire uds,lds,
 output reg [15:0] rdata,
 output wire busy,ready,
 // Conservative physical SRAM controller handshake.
 input wire backend_initialized,backend_ready,
 output wire backend_req,backend_we,
 output wire [16:0] backend_addr,
 output wire [15:0] backend_wdata,
 output wire backend_uds,backend_lds,
 input wire [15:0] backend_rdata
);
 localparam LINES=1<<INDEX_BITS;
 localparam TAG_BITS=17-INDEX_BITS;
 localparam REC_BITS=TAG_BITS+17;
 localparam IDLE=2'd0,LOOKUP=2'd1,SEND=2'd2,WAIT_DONE=2'd3;
 reg [1:0] state=IDLE;
 reg q_we,q_uds,q_lds;
 reg [16:0] q_addr;
 reg [15:0] q_wdata;
 reg [REC_BITS-1:0] entry_q;
 // One registered read and one separately enabled write. Clear the valid
 // bit in every record sequentially at reset, preserving block RAM inference.
 // The 128-cycle clear completes during the much longer physical SRAM clear.
 (* ramstyle="M10K" *) reg [REC_BITS-1:0] cache [0:LINES-1];
 reg clearing=1;
 reg [INDEX_BITS-1:0] clear_index=0;
 reg backend_was_initialized=0;
 wire [INDEX_BITS-1:0] q_index=q_addr[INDEX_BITS-1:0];
 wire [TAG_BITS-1:0] q_tag=q_addr[16:INDEX_BITS];
 wire [15:0] cache_word=entry_q[15:0];
 wire hit=entry_q[REC_BITS-1] && (entry_q[REC_BITS-2:16]==q_tag);
 wire [15:0] merge_word={q_uds?q_wdata[15:8]:cache_word[15:8],
                         q_lds?q_wdata[7:0]:cache_word[7:0]};
 assign ready=(!reset && !clearing && backend_initialized && backend_ready && state==IDLE);
 assign busy=!ready || req;
 wire accept=req && ready;
 // Backend launches directly on lookup miss or any write if idle.
 assign backend_req=!reset && !clearing && backend_initialized && backend_ready &&
                    ((state==LOOKUP && (q_we || !hit)) || state==SEND);
 assign backend_we=q_we;
 assign backend_addr=q_addr;
 assign backend_wdata=q_wdata;
 assign backend_uds=q_uds;
 assign backend_lds=q_lds;
 wire fill=(state==WAIT_DONE && backend_ready && (!q_we || hit || (q_uds && q_lds)) &&
            !reset && !clearing && backend_initialized);
 wire [15:0] fill_data=q_we ? ((q_uds && q_lds)?q_wdata:merge_word) : backend_rdata;
 always @(posedge clk) begin
   if(accept) entry_q<=cache[addr[INDEX_BITS-1:0]];
   if(clearing && !reset) cache[clear_index]<='0;
   else if(fill) cache[q_index]<={1'b1,q_tag,fill_data};
 end
 // Clear once per reset. A backend reinitialization without reset also
 // invalidates the frontend; this edge is not present in normal Pocket use.
 always @(posedge clk) begin
   if(reset) begin
     clearing<=1'b1; clear_index<='0; backend_was_initialized<=1'b0;
   end else begin
     backend_was_initialized<=backend_initialized;
     if(!backend_initialized && backend_was_initialized) begin
       clearing<=1'b1; clear_index<='0;
     end else if(clearing) begin
       if(&clear_index) clearing<=1'b0;
       else clear_index<=clear_index+1'b1;
     end
   end
 end
 always @(posedge clk) begin
   if(reset || !backend_initialized || clearing) begin
     state<=IDLE;
     rdata<=0;
     q_we<=0;q_uds<=0;q_lds<=0;q_addr<=0;q_wdata<=0;
   end else begin
     case(state)
       IDLE: if(accept) begin
         q_addr<=addr;q_wdata<=wdata;q_we<=we;q_uds<=uds;q_lds<=lds;
         state<=LOOKUP;
       end
       LOOKUP: if(!q_we && hit) begin
         rdata<=cache_word;state<=IDLE;
       end else if(backend_ready) state<=WAIT_DONE;
       else state<=SEND;
       SEND: if(backend_ready) state<=WAIT_DONE;
       WAIT_DONE: if(backend_ready) begin
         if(!q_we) rdata<=backend_rdata;
         state<=IDLE;
       end
     endcase
   end
 end
endmodule

