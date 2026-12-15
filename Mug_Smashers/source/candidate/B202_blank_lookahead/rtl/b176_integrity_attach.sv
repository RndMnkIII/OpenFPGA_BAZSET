// Original generic diagnostic attachment. Only the configured linear range
// of an independently accepted byte stream is verified; no content included.
// Common reset must cancel physical backend, loader and both clock domains.
module b176_integrity_attach #(
 parameter integer LEN_BYTES=524288, BLOCK_WORDS=512, TARGET_INDEX=0,
 parameter bit WORD0_LOW=0,
 parameter [22:0] BASE_WORD_ADDR=0,
 parameter integer BLOCKS=LEN_BYTES/(2*BLOCK_WORDS),
 parameter integer IX=$clog2(LEN_BYTES/2+1),BX=$clog2(LEN_BYTES+1),
 parameter integer TIMEOUT=2048,
 parameter bit RETRY_APERTURE=0
)(
 input wire clk,mem_clk,rst,sys_rst,mem_rst,
 input wire accepted, input wire [15:0] host_index,
 input wire [26:0] host_addr,input wire [7:0] host_data,
 input wire verify_request_sys,
 output wire preload_pass_sys,verify_pass_sys,integrity_fault_sys,
 output wire normal_ready,normal_ack,output wire [63:0] normal_rdata,
 input wire normal_req,normal_write,input wire [22:0] normal_addr,
 input wire [1:0] normal_we,input wire [15:0] normal_wdata,
 input wire physical_operational,physical_idle,physical_fault,physical_ready,physical_ack,
 input wire [63:0] physical_rdata,
 output wire physical_req,physical_write,output wire [22:0] physical_addr,
 output wire [1:0] physical_we,output wire [15:0] physical_wdata,
 output wire capture_early,
 output wire [815:0] integrity_page
);
 wire src_fault,src_complete,dst_fault,dst_complete,cap_start,cap_valid,cap_ready;
 wire [BX-1:0] cap_index;wire [7:0] cap_data;
 b176_host_capture #(.LEN_BYTES(LEN_BYTES),.TARGET_INDEX(TARGET_INDEX),.BX(BX)) capture(
 .src_clk(clk),.dst_clk(mem_clk),.rst,.accepted(accepted&&!sys_rst),.host_index,.host_addr,.host_data,
 .src_ready(cap_ready),.src_fault,.src_complete,.dst_fault,.dst_complete,
 .capture_start(cap_start),.byte_valid(cap_valid),.byte_index(cap_index),.byte_data(cap_data));
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) reg [1:0] ver_req_sync,pre_sync,run_sync,fail_sync;
 wire pre_pass,run_allowed,quarantine,owner_normal,verify_grant,verify_start,ver_done,ver_pass,ver_fault,ver_busy,crc_done,capture_done;
 wire pack_fault,crc_fault,feed_fault,first_bad;
 wire [3:0] owner_reason,feeder_reason,bist_reason;
 wire bist_valid,bist_pass;wire [22:0] bist_addr;wire [63:0] bist_expected,bist_observed;
 wire [7:0] bist_completed;
 wire [IX-1:0] first_block,bad_blocks;wire [31:0] first_expected,first_observed;
 wire v_req,v_write,v_ready,v_ack;wire [22:0] v_addr;wire [1:0] v_we;
 wire [15:0] v_wdata;wire [63:0] v_rdata;
 reg [12:0] cap_wait;reg attach_fault;
 reg [31:0] captured_bytes,read_bursts;
 wire capture_ready=dst_complete&&capture_done&&!dst_fault&&!ver_fault;
 wire external_fault=dst_fault||attach_fault||ver_fault;
 always @(posedge mem_clk or posedge rst)begin
  if(rst)ver_req_sync<=0;else if(mem_rst)ver_req_sync<=0;else ver_req_sync<={ver_req_sync[0],verify_request_sys};
 end
 always @(posedge clk or posedge rst)begin
  if(rst)begin pre_sync<=0;run_sync<=0;fail_sync<=0;end
  else if(sys_rst)begin pre_sync<=0;run_sync<=0;fail_sync<=0;end
  else begin pre_sync<={pre_sync[0],pre_pass};run_sync<={run_sync[0],run_allowed};fail_sync<={fail_sync[0],quarantine||external_fault||physical_fault};end
 end
 assign preload_pass_sys=pre_sync[1];
 assign verify_pass_sys=run_sync[1];
 assign integrity_fault_sys=fail_sync[1]||src_fault;
 always @(posedge mem_clk)begin
  if(mem_rst)begin cap_wait<=0;attach_fault<=0;captured_bytes<=0;read_bursts<=0;end
  else begin
   if(ver_req_sync[1]&&!capture_ready&&!quarantine)begin
    if(cap_wait==13'd4095)attach_fault<=1;else if(!attach_fault)cap_wait<=cap_wait+1'b1;
   end else cap_wait<=0;
   if(cap_valid&&captured_bytes!=32'hffffffff)captured_bytes<=captured_bytes+1'b1;
   if(v_req&&v_ready&&read_bursts!=32'hffffffff)read_bursts<=read_bursts+1'b1;
  end
 end
 baz_mem_diagnostic_owner #(.TIMEOUT(TIMEOUT),.RETRY_APERTURE(RETRY_APERTURE)) owner(
 .clk(mem_clk),.rst(mem_rst),.backend_operational(physical_operational),.backend_idle(physical_idle),.backend_fault(physical_fault),
 .b_ready(physical_ready),.b_ack(physical_ack),.b_rdata(physical_rdata),
 .b_req(physical_req),.b_write(physical_write),.b_word_addr(physical_addr),.b_we(physical_we),.b_wdata(physical_wdata),
 .n_req(normal_req),.n_write(normal_write),.n_word_addr(normal_addr),.n_we(normal_we),.n_wdata(normal_wdata),
 .n_ready(normal_ready),.n_ack(normal_ack),.n_rdata(normal_rdata),
 .v_req,.v_write,.v_word_addr(v_addr),.v_we,.v_wdata,.v_ready,.v_ack,.v_rdata,
 .verify_request(ver_req_sync[1]&&capture_ready),.verify_done(ver_done),.verify_pass(ver_pass),.verify_fault(ver_fault),
 .external_fault,.verify_grant,.verify_start,.normal_owner(owner_normal),.preload_pass(pre_pass),.run_allowed,.quarantine,.owner_reason,
 .bist_valid,.bist_pass,.bist_reason,.bist_addr,.bist_expected,.bist_observed,.bist_completed,.capture_early);
 generic_integrity_verifier #(.BLOCK_WORDS(BLOCK_WORDS),.BLOCKS(BLOCKS),.WORD0_LOW(WORD0_LOW),.TIMEOUT(TIMEOUT)) verifier(
 .clk(mem_clk),.rst(mem_rst),.capture_start(cap_start),.byte_valid(cap_valid),.byte_index(cap_index),.byte_data(cap_data),
 .verify_request(verify_start),.owner_grant(verify_grant),.backend_operational(physical_operational),.backend_idle(physical_idle),
 .backend_fault(physical_fault),.b_ready(v_ready),.b_ack(v_ack),.base_word_addr(BASE_WORD_ADDR),.b_rdata(v_rdata),
 .b_req(v_req),.b_write(v_write),.b_word_addr(v_addr),.b_we(v_we),.b_wdata(v_wdata),
 .capture_done,.verify_done(crc_done),.done(ver_done),.passed(ver_pass),.fault(ver_fault),.busy(ver_busy),
 .packer_fault(pack_fault),.crc_protocol_fault(crc_fault),.feeder_fault(feed_fault),.fault_reason(feeder_reason),
 .first_bad_valid(first_bad),.first_bad_block(first_block),.bad_blocks,.first_expected,.first_observed);
 // Snapshot only coherent memory-domain values, not separate asynchronous bits.
 localparam integer SW=1+4+16+8+4+23+128+32+32+2*IX+64+4+4;
 wire [15:0] flags={physical_fault,physical_operational,attach_fault,dst_fault,ver_fault,ver_busy,first_bad,crc_done,
                   capture_done,dst_complete,verify_grant,owner_normal,quarantine,run_allowed,pre_pass,bist_valid};
 wire [3:0] fbits={pack_fault,crc_fault,feed_fault,bist_pass};
 wire [SW-1:0] src_record={capture_early,fbits,flags,bist_completed,bist_reason,bist_addr,bist_expected,bist_observed,
                      captured_bytes,read_bursts,first_block,bad_blocks,first_expected,first_observed,owner_reason,feeder_reason};
 // Per-stage valid/fault bits transfer atomically with all result data.
 wire snapshot_valid,snapshot_ready,snapshot_update;wire [SW-1:0] snap;
 generic_diag_snapshot_cdc #(.WIDTH(SW)) snapshot(
 .src_clk(mem_clk),.src_rst(mem_rst),.src_valid(snapshot_ready),.src_data(src_record),.src_ready(snapshot_ready),
 .dst_clk(clk),.dst_rst(sys_rst),.dst_data(snap),.dst_valid(snapshot_valid),.dst_update(snapshot_update));
 wire sap;wire [15:0] sf;wire [7:0] sc;wire [3:0] sb,sowner,sfeeder,sfbits;wire [22:0] sa;
 wire [63:0] se,so;wire [31:0] sbytes,sreads,sexp,sobs;wire [IX-1:0] sfirst,sbad;
 assign {sap,sfbits,sf,sc,sb,sa,se,so,sbytes,sreads,sfirst,sbad,sexp,sobs,sowner,sfeeder}=snap;
 function automatic [33:0] row(input [31:0] val,input valid,input bad);row={valid&&bad,valid,valid?val:32'd0};endfunction
 wire bv=snapshot_valid&&sf[0], cv=snapshot_valid&&sf[8], mismatch=snapshot_valid&&sf[9];
 wire fail=snapshot_valid&&(sf[3]||sf[9]||sf[11]||sf[12]||sf[13]||sf[15]);
 assign integrity_page[0*34+:34]=row({11'd0,sap,sfbits,sf},snapshot_valid,fail);
 assign integrity_page[1*34+:34]=row({24'd0,sc},bv,0);
 assign integrity_page[2*34+:34]=row({28'd0,sb},bv,!sfbits[0]);
 assign integrity_page[3*34+:34]=row({9'd0,sa},bv&&sb!=0,0);
 assign integrity_page[4*34+:34]=row(se[31:0],bv&&sb!=0,0);
 assign integrity_page[5*34+:34]=row(se[63:32],bv&&sb!=0,0);
 assign integrity_page[6*34+:34]=row(so[31:0],bv&&sb!=0,0);
 assign integrity_page[7*34+:34]=row(so[63:32],bv&&sb!=0,0);
 assign integrity_page[8*34+:34]=row(se[31:0]^so[31:0],bv&&sb!=0,0);
 assign integrity_page[9*34+:34]=row(se[63:32]^so[63:32],bv&&sb!=0,0);
 assign integrity_page[10*34+:34]=row(sbytes,snapshot_valid,sbytes>LEN_BYTES);
 assign integrity_page[11*34+:34]=row(32'(LEN_BYTES),snapshot_valid,0);
 assign integrity_page[12*34+:34]=row(sreads,snapshot_valid,0);
 assign integrity_page[13*34+:34]=row(32'(BLOCK_WORDS),snapshot_valid,0);
 assign integrity_page[14*34+:34]=row(32'(BLOCKS),snapshot_valid,0);
 assign integrity_page[15*34+:34]=row(32'(sbad),cv||mismatch,sbad!=0);
 assign integrity_page[16*34+:34]=row(32'(sfirst),mismatch,1);
 assign integrity_page[17*34+:34]=row(32'(sfirst)*32'(2*BLOCK_WORDS),mismatch,0);
 assign integrity_page[18*34+:34]=row(sexp,mismatch,0);
 assign integrity_page[19*34+:34]=row(sobs,mismatch,0);
 assign integrity_page[20*34+:34]=row(sexp^sobs,mismatch,1);
 assign integrity_page[21*34+:34]=row({28'd0,sowner},snapshot_valid,sowner!=0);
 assign integrity_page[22*34+:34]=row({28'd0,sfeeder},snapshot_valid,sfeeder!=0);
 assign integrity_page[23*34+:34]=row({30'd0,src_fault,src_complete},!sys_rst,src_fault);
 initial if(LEN_BYTES<8||LEN_BYTES%(2*BLOCK_WORDS)!=0||BASE_WORD_ADDR[1:0]!=0||
            LEN_BYTES/2+{9'd0,BASE_WORD_ADDR}>8388608) $fatal(1,"invalid integrity window");
endmodule
