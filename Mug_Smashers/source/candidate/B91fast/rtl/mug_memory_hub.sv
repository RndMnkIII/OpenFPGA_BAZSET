// Shared-memory integration for documented board interfaces. No ROM contents.
// Each client holds req/control until ACK then drops req for >=1 sampled cycle.
// Backend ACK is request-associated and returns low between transactions.
module mug_memory_hub #(
 parameter bit PAIRED_BG=1'b0,
 parameter bit RESPONSE_LATCH=1'b0,
 parameter integer SAMPLE_BYTES=0,
 parameter integer BACKEND_BYTES=16*1024*1024
)(
 input logic clk,rst,
 input logic main_req,main_rom,main_write,
 input logic [23:0] main_addr, // native board aligned 68000 byte address
 input logic [1:0] main_we,
 input logic [15:0] main_wdata,
 output logic main_ack,
 output logic [15:0] main_rdata,
 input logic z80_req,
 input logic [14:0] z80_addr,
 output logic z80_ack,
 output logic [7:0] z80_rdata,
 input logic bg_req,
 input logic [20:0] bg_addr,
 output logic bg_ack,
 output logic [15:0] bg_rdata,
 input logic sprite_req,
 input logic [21:0] sprite_addr,
 output logic sprite_ack,
 output logic [15:0] sprite_rdata,
 input logic sample_req,
 input logic [17:0] sample_addr,
 output logic sample_ack,
 output logic [7:0] sample_rdata,
 input logic load_req,
 input logic [2:0] load_region,
 input logic [26:0] load_offset,
 input logic [7:0] load_data,
 output logic load_ack,
 // One bit per client (main, Z80, BG, sprite, sample, loader).
 // Held with ACK for invalid accesses, which never reach the backend.
 output logic [5:0] invalid,
 output logic mem_req,mem_write,
 output logic [23:0] mem_addr,
 output logic [1:0] mem_we,
 output logic [15:0] mem_wdata,
 input logic mem_ack,
 input logic [15:0] mem_rdata
);
 localparam integer NC=6;
 logic [5:0] raw_req,raw_write,access_byte,download,good,high_byte;
 logic [5:0] rr_req,rr_ack,ack,seen,bad_ack,held_high;
 logic [2:0] region[0:NC-1];
 logic [26:0] offset[0:NC-1];
 logic [1:0] mask[0:NC-1];
 logic [15:0] wdata[0:NC-1];
 logic [NC*24-1:0] rr_addr;
 logic [NC*2-1:0] rr_we;
 logic [NC*16-1:0] rr_wdata,rr_rdata;
 assign raw_req={load_req,sample_req,sprite_req,bg_req,z80_req,main_req};
 assign raw_write={1'b1,4'b0000,main_write};
 assign access_byte=6'b110010;
 assign download=6'b100000;
 // CPU's work RAM is decoded at 1c0000-1cffff. Reject wrong native
 // address/region combinations rather than accepting aliased low bits.
 assign region[0]=main_rom?3'd0:(main_addr[23:16]==8'h1c ? 3'd1:3'd7);
 assign offset[0]=main_rom?{3'b0,main_addr}:{11'b0,main_addr[15:0]};
 assign mask[0]=main_we;
 assign wdata[0]=main_wdata;
 assign region[1]=3'd2; assign offset[1]={12'd0,z80_addr};
 assign region[2]=3'd3; assign offset[2]={6'd0,bg_addr};
 assign region[3]=3'd4; assign offset[3]={5'd0,sprite_addr};
 assign region[4]=3'd5; assign offset[4]={9'd0,sample_addr};
 assign region[5]=load_region; assign offset[5]=load_offset;
 assign mask[5]=2'b11; assign wdata[5]={8'd0,load_data};
 genvar g;
 generate
 for(g=1;g<5;g=g+1) begin : g_readonly
   assign mask[g]=2'b00;
   assign wdata[g]=16'd0;
 end
 for(g=0;g<NC;g=g+1) begin : g_map
   mug_mem_mapper #(.PAIRED_BG(PAIRED_BG),.SAMPLE_BYTES(SAMPLE_BYTES),
       .BACKEND_BYTES(BACKEND_BYTES)) map_i (
     .region(region[g]),.offset(offset[g]),.download(download[g]),
     .write(raw_write[g]),.byte_access(access_byte[g]),.wdata(wdata[g]),
     .wemask(mask[g]),.valid(good[g]),.word_addr(rr_addr[g*24+:24]),
     .word_we(rr_we[g*2+:2]),.word_wdata(rr_wdata[g*16+:16]),.read_high(high_byte[g])
   );
 end
 endgenerate
 logic [5:0] uncached_req,arb_write;
 logic [NC*24-1:0] arb_addr;
 logic [NC*2-1:0] arb_we;
 logic [NC*16-1:0] arb_wdata;
 wire use_immutable=main_rom&&!main_write&&good[0];
 wire cache_u_req=raw_req[0]&&good[0]&&!bad_ack[0];
 wire cache_u_ack,cache_d_req,cache_d_write,cache_idle;
 wire [15:0] cache_u_data,cache_d_wdata;
 wire [1:0] cache_d_we;
 wire [22:0] cache_d_addr;
 assign uncached_req=raw_req & good & ~bad_ack;
 wire post_req,post_write,post_ack,post_idle;
 wire [22:0] post_addr;
 wire [1:0] post_we,post_occupancy;
 wire [15:0] post_wdata,post_rdata;
 assign rr_req={uncached_req[5:1],post_req};
 assign arb_addr={rr_addr[NC*24-1:24],post_addr,1'b0};
 assign arb_write={raw_write[5:1],post_write};
 assign arb_we={rr_we[NC*2-1:2],post_we};
 assign arb_wdata={rr_wdata[NC*16-1:16],post_wdata};
 // Only validated, mapped ordinary work-RAM writes may post. All downstream
 // reads fence older posts; cache hits and disjoint local RAM bypass naturally.
 b91_ordered_post_queue_fast #(.ADDR_W(23)) posted_ram(
  .clk,.rst,.flush(load_req),.u_req(cache_d_req),
  .u_post_eligible(cache_d_addr[22:15]==8'h08),
  .u_write(cache_d_write),.u_addr(cache_d_addr),.u_we(cache_d_we),.u_wdata(cache_d_wdata),
  .u_ack(post_ack),.u_rdata(post_rdata),.idle(post_idle),.occupancy(post_occupancy),
  .d_req(post_req),.d_write(post_write),.d_addr(post_addr),.d_we(post_we),.d_wdata(post_wdata),
  .d_ack(rr_ack[0]),.d_rdata(rr_rdata[15:0]));
 wire hot_d_req,hot_d_write,hot_d_ack,hot_idle,hot_init_done;
 wire [22:0] hot_d_addr;
 wire [1:0] hot_d_we;
 wire [15:0] hot_d_wdata,hot_d_data;
 b51_local_ram_overlay #(.ADDR_W(23),.BASE0(23'h040b80),.BASE1(23'h041f80)) hot_ram(
  .clk,.rst,.flush(1'b0),.u_req(cache_u_req),.u_local_eligible(!main_rom&&good[0]),
  .u_write(main_write),.u_addr(rr_addr[23:1]),.u_we(rr_we[1:0]),.u_wdata(rr_wdata[15:0]),
  .u_ack(cache_u_ack),.u_rdata(cache_u_data),.idle(hot_idle),.init_done(hot_init_done),
  .d_req(hot_d_req),.d_write(hot_d_write),.d_addr(hot_d_addr),.d_we(hot_d_we),.d_wdata(hot_d_wdata),
  .d_ack(hot_d_ack),.d_rdata(hot_d_data));
 b43_word_cache_mux #(.ADDR_W(23)) cpu_cache(
  .clk,.rst,.flush(load_req),.u_req(hot_d_req),.u_eligible(hot_d_addr[22:18]==0&&!hot_d_write),
  .u_write(hot_d_write),.u_addr(hot_d_addr),.u_we(hot_d_we),.u_wdata(hot_d_wdata),
  .u_ack(hot_d_ack),.u_rdata(hot_d_data),.idle(cache_idle),
  .d_req(cache_d_req),.d_write(cache_d_write),.d_addr(cache_d_addr),
  .d_we(cache_d_we),.d_wdata(cache_d_wdata),.d_ack(post_ack),.d_rdata(post_rdata));

 generate
 if(RESPONSE_LATCH) begin: response_arbiter
 baz_mem_rr_response #(.ADDR_W(24),.CLIENTS(NC)) rr (
   .clk,.rst,.c_req(rr_req),.c_write(arb_write),.c_addr(arb_addr),
   .c_we(arb_we),.c_wdata(arb_wdata),.c_ack(rr_ack),.c_rdata(rr_rdata),
   .mem_req,.mem_write,.mem_addr,.mem_we,.mem_wdata,.mem_ack,.mem_rdata
 );
 end else begin: baseline_arbiter
 baz_mem_rr #(.ADDR_W(24),.CLIENTS(NC)) rr (
   .clk,.rst,.c_req(rr_req),.c_write(arb_write),.c_addr(arb_addr),
   .c_we(arb_we),.c_wdata(arb_wdata),.c_ack(rr_ack),.c_rdata(rr_rdata),
   .mem_req,.mem_write,.mem_addr,.mem_we,.mem_wdata,.mem_ack,.mem_rdata
 );
 end
 endgenerate
 // Capture read byte lane at the first sampled request; don't depend on
 // address after the client drops req and ACK is retiring. Invalid requests
 // finish locally with a deterministic all-ones response and held error bit.
 always_ff @(posedge clk) begin
   if(rst) begin seen<=0; held_high<=0; bad_ack<=0; end
   else for(integer i=0;i<NC;i=i+1) begin
     if(!raw_req[i]) begin seen[i]<=0; bad_ack[i]<=0; end
     else if(!seen[i]) begin
       seen[i]<=1;
       held_high[i]<=high_byte[i];
       bad_ack[i]<=!good[i];
     end
   end
 end
 assign ack={rr_ack[5:1],cache_u_ack}|bad_ack;
 assign invalid=bad_ack;
 assign {load_ack,sample_ack,sprite_ack,bg_ack,z80_ack,main_ack}=ack;
 assign main_rdata=bad_ack[0]?16'hffff:cache_u_data;
 assign z80_rdata=bad_ack[1]?8'hff:
     (held_high[1]?rr_rdata[1*16+8+:8]:rr_rdata[1*16+:8]);
 assign bg_rdata=bad_ack[2]?16'hffff:rr_rdata[2*16+:16];
 assign sprite_rdata=bad_ack[3]?16'hffff:rr_rdata[3*16+:16];
 assign sample_rdata=bad_ack[4]?8'hff:
     (held_high[4]?rr_rdata[4*16+8+:8]:rr_rdata[4*16+:8]);
endmodule
