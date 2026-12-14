// SPDX-License-Identifier: GPL-3.0-or-later
// Generic openFPGA ordered single-slot ROM transport. No game software.
module apf_word_loader #(
 parameter integer WORDS=245760, AB=8, parameter [15:0] SLOT=16,
 parameter [31:0] BASE=32'h10000000
)(
 input wire host_clk, board_clk, reset_n, host_run,
 input wire slot_req, input wire [15:0] slot_id,
 input wire [31:0] slot_size,
 output reg slot_ack, slot_ok,
 input wire bridge_wr, input wire [31:0] bridge_addr, bridge_data,
 input wire allcomplete,
 output wire word_valid, output reg [31:0] word_data,
 output reg [31:0] word_index, input wire word_ready,
 input wire sink_idle, sink_error,
 output wire setup_done, running, load_error
);
 // Gray pointer CDC, synchronous release of each reset domain.
 (* async_reg="true" *) reg [1:0] hr, br;
 always @(posedge host_clk or negedge reset_n)
  if(!reset_n) hr<=0; else hr<={hr[0],1'b1};
 always @(posedge board_clk or negedge reset_n)
  if(!reset_n) br<=0; else br<={br[0],1'b1};
 wire hreset_n=hr[1], breset_n=br[1];
 reg [31:0] fifo[0:(1<<AB)-1];
 reg [AB:0] wp,wg,rp,rg;
 (* async_reg="true" *) reg [AB:0] rg1,rg2,wg1,wg2;
 wire [AB:0] wp_next=wp+1'b1, rp_next=rp+1'b1;
 wire full=(wg=={~rg2[AB:AB-1],rg2[AB-2:0]});
 wire empty=(rg==wg2);
 reg seen,active,epoch,commit,failed;
 reg [31:0] received;
 wire data_write=active&&bridge_wr&&bridge_addr[31:24]==BASE[31:24];
 wire accepted=data_write&&!full&&received<WORDS&&bridge_addr==BASE+received*4;
 wire bad_write=data_write&&!accepted;
 wire [31:0] received_next=received+(accepted?1:0);
 reg done_b,failed_b;
 (* async_reg="true" *) reg [1:0] done_h, err_h;
 always @(posedge host_clk or negedge hreset_n) begin
  if(!hreset_n) begin
   wp<=0; wg<=0; rg1<=0; rg2<=0; seen<=0; active<=0;
   epoch<=0; commit<=0; failed<=0; received<=0;
   slot_ack<=0; slot_ok<=0; done_h<=0; err_h<=0;
  end else begin
   rg1<=rg; rg2<=rg1; done_h<={done_h[0],done_b}; err_h<={err_h[0],failed_b};
   if(!slot_req) begin seen<=0; slot_ack<=0; slot_ok<=0; end
   else if(!seen) begin
    seen<=1; slot_ack<=1;
    slot_ok<=slot_id==SLOT&&slot_size==WORDS*4&&!host_run&&!epoch;
    if(slot_id==SLOT&&slot_size==WORDS*4&&!host_run&&!epoch) begin
     active<=1; epoch<=1; received<=0;
    end
   end
   if(accepted) begin
    // APF bridge presents first file byte in bits 31:24.
    // Sink uses little-endian byte lanes; swap once, explicitly.
    fifo[wp[AB-1:0]]<={bridge_data[7:0],bridge_data[15:8],bridge_data[23:16],bridge_data[31:24]};
    wp<=wp_next; wg<=(wp_next>>1)^wp_next; received<=received_next;
   end
   if(bad_write) failed<=1;
   if(active&&allcomplete) begin
    active<=0;
    if(received_next==WORDS&&!failed&&!bad_write) commit<=1;
    else failed<=1;
   end
  end
 end
 (* async_reg="true" *) reg [1:0] epoch_b, commit_b, fail_b;
 reg holding;
 reg [31:0] sent;
 assign word_valid=holding&&!fail_b[1]&&!failed_b;
 always @(posedge board_clk or negedge breset_n) begin
  if(!breset_n) begin
   rp<=0; rg<=0; wg1<=0; wg2<=0; epoch_b<=0; commit_b<=0; fail_b<=0;
   holding<=0; sent<=0; word_index<=0; word_data<=0; done_b<=0; failed_b<=0;
  end else begin
   wg1<=wg; wg2<=wg1; epoch_b<={epoch_b[0],epoch};
   commit_b<={commit_b[0],commit}; fail_b<={fail_b[0],failed};
   if(sink_error||fail_b[1]) failed_b<=1;
   if(epoch_b[1]&&!holding&&!empty&&!failed_b&&!fail_b[1]) begin
    word_data<=fifo[rp[AB-1:0]]; word_index<=sent;
    holding<=1; rp<=rp_next; rg<=(rp_next>>1)^rp_next;
   end else if(word_valid&&word_ready) begin holding<=0; sent<=sent+1; end
   if(epoch_b[1]&&commit_b[1]&&sent==WORDS&&!holding&&empty&&sink_idle&&!failed_b&&!sink_error&&!fail_b[1])
    done_b<=1;
  end
 end
 assign load_error=failed||err_h[1];
 assign setup_done=done_h[1]&&commit&&!load_error;
 assign running=setup_done&&host_run;
endmodule

