// P517 isolated CRC32 guard, host-clock shim, not production integration.
// Boot adds expected page CRCs in canonical file byte order (low byte first).
// Runtime page fills are untrusted until exact length, sequence and CRC pass.
// CRC is for accidental corruption, not cryptographic authentication.
module p517_sd_crc_guard #(
 parameter logic [31:0] TAIL_START=32'h04e80020
)(
 input logic host_clk,config_reset,asset_invalidate,runtime_cancel,
 input logic boot_begin,boot_word_valid,
 input logic [31:0] boot_word_offset,boot_word_data,
 input logic [21:0] word_limit,
 input logic boot_commit,boot_full_crc_ok,
 output logic table_valid,boot_fault,
 input logic cache_fill_request,
 input logic [31:0] cache_fill_offset,
 output logic cache_fill_idle,cache_fill_wr,
 output logic [9:0] cache_fill_word_index,
 output logic [31:0] cache_fill_data,
 output logic cache_fill_done,cache_fill_error,
 output logic transport_fill_request,
 output logic [31:0] transport_fill_offset,
 input logic transport_fill_idle,transport_fill_wr,
 input logic [9:0] transport_fill_word_index,
 input logic [31:0] transport_fill_data,
 input logic transport_fill_done,transport_fill_error
);
 localparam logic [20:0] TAIL_BYTES=21'h200000-1; // not used for boundaries
 // Runtime-selected 1M/2M words.
 localparam logic [15:0] CRC_INIT=16'hffff;
 // 512x32 = 16384 bits; intended two M10K in 512x20 geometry.
 // No array reset. Invalid epoch prevents stale table use.
 (* ramstyle="M10K" *) logic [15:0] expected[0:2047];
 logic [15:0] expected_crc,crc_state;
 logic [21:0] boot_count;
 logic [10:0] page_count;
 logic boot_active,page_bad;
 typedef enum logic [1:0] {IDLE,ACTIVE,RELEASE} state_t;
 state_t state;
 wire abort_page=runtime_cancel||asset_invalidate||boot_begin||config_reset;
 wire boot_ok_word=boot_active&&!boot_fault&&!boot_begin&&!asset_invalidate&&!config_reset&&
   boot_word_valid&&boot_count<word_limit&&boot_word_offset==(TAIL_START+({10'd0,boot_count}<<2));
 wire [31:0] page_delta=cache_fill_offset-TAIL_START;
 wire range_ok=page_delta<({10'd0,word_limit}<<2)&&page_delta[11:0]==0;
 wire start_page=state==IDLE&&cache_fill_idle&&cache_fill_request;
 wire fill_ok_word=state==ACTIVE&&transport_fill_wr&&!abort_page&&
    page_count<11'd1024&&transport_fill_word_index==page_count[9:0];
 wire [31:0] crc_data=boot_ok_word?boot_word_data:transport_fill_data;
 function automatic logic [15:0] crc_word(input logic [15:0] crc,input logic [31:0] word);
   logic [15:0] x;integer i;
   begin
     x=crc;
     for(i=0;i<32;i=i+1)x=(x>>1)^(16'ha001&{16{x[0]^word[i]}});
     crc_word=x;
   end
 endfunction
 wire [15:0] crc_next=crc_word(crc_state,crc_data);
 wire [15:0] finish_crc=~(fill_ok_word?crc_next:crc_state);
 // Mutually exclusive phases: shared CRC datapath and one synchronous table read port.
 always_ff @(posedge host_clk) begin
   if(boot_ok_word&&(&boot_count[9:0]))expected[boot_count[20:10]]<=~crc_next;
   if(start_page&&range_ok)expected_crc<=expected[page_delta[22:12]];
 end
 assign cache_fill_idle=table_valid&&state==IDLE&&transport_fill_idle&&!abort_page;
 assign transport_fill_request=table_valid&&cache_fill_request&&!abort_page;
 assign transport_fill_offset=cache_fill_offset;
 assign cache_fill_wr=fill_ok_word;
 assign cache_fill_word_index=transport_fill_word_index;
 assign cache_fill_data=transport_fill_data;
 assign cache_fill_done=(state==ACTIVE&&transport_fill_done&&!abort_page);
 assign cache_fill_error=cache_fill_done&&(transport_fill_error||page_bad||
   (transport_fill_wr&&!fill_ok_word)||page_count+11'(fill_ok_word)!=11'd1024||
   finish_crc!=expected_crc);
 always_ff @(posedge host_clk) begin
   if(config_reset||asset_invalidate)begin
     table_valid<=0;boot_fault<=0;boot_active<=0;boot_count<=0;
     crc_state<=CRC_INIT;page_count<=0;page_bad<=0;state<=IDLE;
   end else if(boot_begin)begin
     table_valid<=0;boot_fault<=0;boot_active<=1;boot_count<=0;
     crc_state<=CRC_INIT;page_count<=0;page_bad<=0;state<=IDLE;
   end else if(boot_active)begin
     if(boot_word_valid)begin
       if(!boot_ok_word)boot_fault<=1;
       else begin
         boot_count<=boot_count+22'd1;
         crc_state<=(&boot_count[9:0])?CRC_INIT:crc_next;
       end
     end
     if(boot_commit)begin
       // Commit is deliberately separated from last accepted boot word.
       table_valid<=boot_full_crc_ok&&!boot_fault&&!boot_word_valid&&boot_count==word_limit;
       if(!boot_full_crc_ok||boot_fault||boot_word_valid||boot_count!=word_limit)boot_fault<=1;
       boot_active<=0;
     end
   end else if(runtime_cancel)begin
     // Runtime reset of same asset: expected CRC table may remain usable.
     // APF transport independently drains, cache resets on this epoch fence.
     state<=IDLE;page_count<=0;page_bad<=0;crc_state<=CRC_INIT;
   end else begin
     case(state)
       IDLE: if(start_page)begin
         state<=ACTIVE;page_count<=0;page_bad<=!range_ok;crc_state<=CRC_INIT;
       end
       ACTIVE: begin
         if(fill_ok_word)begin
           page_count<=page_count+11'd1;crc_state<=crc_next;
         end
         if(transport_fill_wr&&!fill_ok_word)page_bad<=1;
         if(transport_fill_done)state<=RELEASE;
       end
       RELEASE: if(!cache_fill_request)state<=IDLE;
       default: state<=IDLE;
     endcase
   end
 end
endmodule
