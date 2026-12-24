// P001 B02 score APF bridge. Source-only candidate. Dual-clock frozen
// mailboxes: payload stable before synchronized publication and until result.
// Exact local APF big-endian 32-bit transport, slot2 raw 160 bytes.
module p001_b02_score_apf_bridge #(
 parameter [31:0] APERTURE=32'h10000000
)(
 input wire host_clk,sys_clk,reset,
 input wire host_run,boot_ready_host,load_admit_host,allcomplete,
 input wire save_write_req,input wire [15:0] save_write_id,input wire [31:0] save_write_size,
 output wire save_write_ack,save_write_ok,
 input wire save_read_req,input wire [15:0] save_read_id,output wire save_read_ack,save_read_ok,
 input wire bridge_wr,bridge_rd,input wire [31:0] bridge_addr,bridge_data,
 output wire [31:0] score_rd_data,
 output wire target_write,output wire [15:0] target_id,
 output wire [31:0] target_offset,target_addr,target_length,
 input wire target_ack,target_done,input wire [2:0] target_err,
 input wire score_load_admit_sys,
 output wire nv_absent,nv_begin,output wire [31:0] nv_size,
 output wire nv_valid,output wire [7:0] nv_offset,nv_data,input wire nv_ready,
 output wire nv_end,score_load_delivered,
 input wire native_begin,input wire [15:0] native_slot_id,input wire [31:0] native_length,
 output wire native_begin_ready,input wire native_valid,input wire [7:0] native_offset,native_data,
 output wire native_ready,input wire native_finish,output wire native_finish_ready,
 input wire native_abort,output wire native_commit_valid,native_commit_ok,input wire native_commit_ready,
 output reg host_load_fault,output wire score_load_fault_sys,
 output reg host_save_protocol_fault,output reg sys_save_protocol_fault
);
 // Reset assertion reaches both domains; deassertion synchronized per domain.
 (* async_reg="true" *) reg [1:0] hr=2'b11,sr=2'b11;
 always @(posedge host_clk or posedge reset)if(reset)hr<=2'b11;else hr<={hr[0],1'b0};
 always @(posedge sys_clk or posedge reset)if(reset)sr<=2'b11;else sr<={sr[0],1'b0};
 wire hreset=hr[1],sreset=sr[1];

 // Boot load mailbox: 40 host words, frozen permanently after cold publish.
 // Separate score region from ROM nibble 0 and F8 command register window.
 (* ramstyle="M10K, no_rw_check" *) reg [31:0] load_mem[0:39];
 reg [5:0] load_words;
 reg load_seen_h,load_active_h,load_published_h,load_present_h;
 reg write_req_d,last_write_ok;
 wire write_new=save_write_req&&!write_req_d;
 wire write_eligible=!hreset&&!host_run&&boot_ready_host&&load_admit_host&&
  !load_seen_h&&!load_published_h&&!host_load_fault&&save_write_id==16'd2&&save_write_size==32'd160;
 assign save_write_ack=!hreset&&save_write_req;
 assign save_write_ok=save_write_ack&&(write_req_d?last_write_ok:write_eligible);
 wire score_region=(bridge_addr[31:24]==APERTURE[31:24]);
 wire [31:0] address_delta=bridge_addr-APERTURE;
 wire address_valid=score_region&&address_delta<32'd160&&address_delta[1:0]==0;
 wire score_wr=bridge_wr&&score_region;
 wire word_accept=score_wr&&address_valid&&load_active_h&&!load_published_h&&!host_load_fault&&
  load_words<6'd40&&address_delta=={24'd0,load_words,2'b00};
 wire malformed_write=score_wr&&!word_accept;
 wire [6:0] words_after={1'b0,load_words}+{6'd0,word_accept};
 always @(posedge host_clk or posedge reset) begin
  if(reset)begin
   load_words<=0;load_seen_h<=0;load_active_h<=0;load_published_h<=0;load_present_h<=0;
   write_req_d<=0;last_write_ok<=0;host_load_fault<=0;
  end else if(hreset)begin
   load_words<=0;load_seen_h<=0;load_active_h<=0;load_published_h<=0;load_present_h<=0;
   write_req_d<=0;last_write_ok<=0;host_load_fault<=0;
  end else begin
   write_req_d<=save_write_req;
   if(write_new)begin
    last_write_ok<=write_eligible;
    if(write_eligible)begin load_seen_h<=1;load_active_h<=1;end
    else host_load_fault<=1;
   end
   if(word_accept)load_words<=load_words+1'b1;
   if(malformed_write)host_load_fault<=1;
   // APF allcomplete can coincide with last accepted word. No slot2
   // request before allcomplete = optional absent. Any partial is fault.
   if(allcomplete&&!load_published_h&&!host_load_fault&&!malformed_write&&!write_new)begin
    if(!load_seen_h)begin load_present_h<=0;load_published_h<=1;end
    else if(words_after==7'd40)begin load_present_h<=1;load_published_h<=1;load_active_h<=0;end
    else host_load_fault<=1;
   end
  end
 end
 (* async_reg="true" *) reg [1:0] load_pub_s,load_present_s,load_fault_s;
 always @(posedge sys_clk or posedge reset)if(reset)begin
  load_pub_s<=0;load_present_s<=0;load_fault_s<=0;
 end else if(sreset)begin load_pub_s<=0;load_present_s<=0;load_fault_s<=0;end
 else begin
  load_pub_s<={load_pub_s[0],load_published_h};load_present_s<={load_present_s[0],load_present_h};
  load_fault_s<={load_fault_s[0],host_load_fault};
 end
 // Extra settle edge after publication allows bundled present flag/payload
 // to stabilize. load_mem has no writes after publication.
 localparam [2:0] L_IDLE=0,L_SETTLE=1,L_ABSENT=2,L_BEGIN=3,L_STREAM=4,L_END=5,L_DONE=6,L_FAIL=7;
 reg [2:0] lstate;
 reg [7:0] lcursor;
 reg load_local_fault;
 reg [31:0] load_word;
 // Registered dual-clock RAM read. On accepted byte 3, prime the next word
 // on the same sys edge as lcursor advances; stalls retain the current word.
 wire load_word_advance=lstate==L_STREAM&&score_load_admit_sys&&!load_fault_s[1]&&nv_ready&&lcursor[1:0]==2'b11&&lcursor!=8'd159;
 wire [7:0] read_cursor=load_word_advance?lcursor+8'd1:lcursor;
 always @(posedge host_clk)if(!reset&&!hreset&&word_accept)load_mem[load_words]<=bridge_data;
 always @(posedge sys_clk)if(lstate==L_SETTLE||lstate==L_BEGIN||lstate==L_STREAM)
  load_word<=load_mem[read_cursor[7:2]];
 assign nv_absent=lstate==L_ABSENT&&score_load_admit_sys&&!load_fault_s[1];
 assign nv_begin=lstate==L_BEGIN&&score_load_admit_sys&&!load_fault_s[1];
 assign nv_size=32'd160;
 assign nv_valid=lstate==L_STREAM&&score_load_admit_sys&&!load_fault_s[1];
 assign nv_offset=lcursor;
 assign nv_data=!nv_valid?8'd0:lcursor[1:0]==0?load_word[31:24]:
                lcursor[1:0]==1?load_word[23:16]:lcursor[1:0]==2?load_word[15:8]:load_word[7:0];
 assign nv_end=lstate==L_END&&score_load_admit_sys&&!load_fault_s[1];
 assign score_load_delivered=lstate==L_DONE;
 assign score_load_fault_sys=load_fault_s[1]||load_local_fault;
 always @(posedge sys_clk or posedge reset)begin
  if(reset)begin lstate<=L_IDLE;lcursor<=0;load_local_fault<=0;end
  else if(sreset)begin lstate<=L_IDLE;lcursor<=0;load_local_fault<=0;end
  else if(load_fault_s[1])lstate<=L_FAIL;
  else if(lstate>=L_ABSENT&&lstate<=L_END&&!score_load_admit_sys)begin lstate<=L_FAIL;load_local_fault<=1;end
  else case(lstate)
   L_IDLE:if(load_pub_s[1]&&score_load_admit_sys)lstate<=L_SETTLE;
   L_SETTLE:if(score_load_admit_sys)begin lcursor<=0;lstate<=load_present_s[1]?L_BEGIN:L_ABSENT;end
   L_ABSENT:lstate<=L_DONE;
   L_BEGIN:lstate<=L_STREAM;
   L_STREAM:if(nv_ready)begin
    if(lcursor==8'd159)lstate<=L_END;
    else lcursor<=lcursor+1'b1;
   end
   L_END:lstate<=L_DONE;
   default:begin end
  endcase
 end

 // Runtime save mailbox: sys packs bytes in APF big-endian words, then
 // freezes buffer until host target completion crosses back. No host reads
 // are allowed outside this explicit manually initiated write transaction.
 (* ramstyle="M10K, no_rw_check" *) reg [31:0] save_mem[0:39];
 reg [31:0] pack;
 reg [7:0] scount;
 localparam [1:0] S_IDLE=0,S_COLLECT=1,S_WAIT_RESULT=2,S_FAIL=3;
 reg [1:0] sstate;
 reg save_pub_s,result_seen_s;
 reg result_pub_h,result_ok_h;
 (* async_reg="true" *) reg [1:0] result_pub_s,result_ok_s;
 always @(posedge sys_clk or posedge reset)if(reset)begin result_pub_s<=0;result_ok_s<=0;end
 else if(sreset)begin result_pub_s<=0;result_ok_s<=0;end else begin
  result_pub_s<={result_pub_s[0],result_pub_h};result_ok_s<={result_ok_s[0],result_ok_h};
 end
 // One additional sys edge after result toggle before consuming bundled ok.
 reg result_settled_s;
 assign native_begin_ready=!sreset&&sstate==S_IDLE&&score_load_delivered&&!score_load_fault_sys&&!sys_save_protocol_fault&&
  native_slot_id==16'd2&&native_length==32'd160;
 assign native_ready=sstate==S_COLLECT&&scount<8'd160&&!sys_save_protocol_fault;
 assign native_finish_ready=sstate==S_COLLECT&&scount==8'd160&&!sys_save_protocol_fault;
 assign native_commit_valid=sstate==S_WAIT_RESULT&&result_settled_s&&result_pub_s[1]!=result_seen_s;
 assign native_commit_ok=result_ok_s[1];
 always @(posedge sys_clk or posedge reset)begin
  if(reset)begin
   sstate<=S_IDLE;scount<=0;pack<=0;save_pub_s<=0;result_seen_s<=0;result_settled_s<=0;sys_save_protocol_fault<=0;
  end else if(sreset)begin
   sstate<=S_IDLE;scount<=0;pack<=0;save_pub_s<=0;result_seen_s<=0;result_settled_s<=0;sys_save_protocol_fault<=0;
  end else case(sstate)
   S_IDLE:if(native_begin)begin
    if(native_begin_ready)begin scount<=0;pack<=0;sstate<=S_COLLECT;end
    else if(native_slot_id!=16'd2||native_length!=32'd160)begin sstate<=S_FAIL;sys_save_protocol_fault<=1;end
   end
   S_COLLECT:if(native_abort)begin sstate<=S_IDLE;scount<=0;end
   else if(native_begin||(native_valid&&!native_ready)||(native_finish&&!native_finish_ready)||
           (native_valid&&native_finish)||(native_valid&&native_offset!=scount))begin
    sstate<=S_FAIL;sys_save_protocol_fault<=1;
   end else if(native_valid)begin
    case(scount[1:0])
     0:pack[31:24]<=native_data;
     1:pack[23:16]<=native_data;
     2:pack[15:8]<=native_data;
     3:begin end // written in dedicated sys-clock RAM process
    endcase
    scount<=scount+1'b1;
   end else if(native_finish&&native_finish_ready)begin
    save_pub_s<=~save_pub_s;result_settled_s<=0;sstate<=S_WAIT_RESULT;
   end
   S_WAIT_RESULT:begin
    if(native_abort||native_begin||native_valid||native_finish)sys_save_protocol_fault<=1;
    if(result_pub_s[1]!=result_seen_s)result_settled_s<=1;
    if(native_commit_valid&&native_commit_ready)begin
     result_seen_s<=result_pub_s[1];result_settled_s<=0;sstate<=S_IDLE;
    end
   end
   default:begin end
  endcase
 end

 // Actual local core_bridge_cmd target write ABI: target_0 command 0184,
 // id2/offset0/base/len160. Wait for new done clear and fresh ACK before
 // accepting DONE; a stale previous result cannot be durable.
 (* async_reg="true" *) reg [1:0] save_pub_h;
 always @(posedge host_clk or posedge reset)if(reset)save_pub_h<=0;
 else if(hreset)save_pub_h<=0;else save_pub_h<={save_pub_h[0],save_pub_s};
 localparam [2:0] H_IDLE=0,H_SETTLE=1,H_ARM=2,H_ISSUE=3,H_WAIT_CLEAR=4,H_WAIT_ACK=5,H_WAIT_DONE=6;
 reg [2:0] hstate;
 reg save_seen_h,read_bad;
 wire read_window=hstate>=H_ARM&&hstate<=H_WAIT_DONE;
 wire invalid_read=bridge_rd&&score_region&&read_window&&!address_valid;
 assign save_read_ack=!hreset&&save_read_req;
 assign save_read_ok=save_read_ack&&save_read_id==16'd2&&read_window;
  // Physical APF ST_READ_0 gives four host clocks from latched address to data.
 // A single registered read fits that existing latency with margin.
 reg [31:0] save_read_word;
 wire save_word_we=!sreset&&native_valid&&native_ready&&!native_begin&&!native_abort&&!native_finish&&native_offset==scount&&scount[1:0]==2'b11;
 always @(posedge sys_clk)if(save_word_we)save_mem[scount[7:2]]<={pack[31:8],native_data};
 always @(posedge host_clk)if(address_valid)save_read_word<=save_mem[address_delta[7:2]];
 assign score_rd_data=read_window&&address_valid?save_read_word:32'd0;
 assign target_write=hstate==H_ISSUE;
 assign target_id=16'd2;assign target_offset=32'd0;
 assign target_addr=APERTURE;assign target_length=32'd160;
 task automatic finish_result(input ok);
  begin result_ok_h<=ok;result_pub_h<=save_pub_h[1];save_seen_h<=save_pub_h[1];hstate<=H_IDLE;end
 endtask
 always @(posedge host_clk or posedge reset)begin
  if(reset)begin hstate<=H_IDLE;save_seen_h<=0;result_pub_h<=0;result_ok_h<=0;host_save_protocol_fault<=0;read_bad<=0;end
  else if(hreset)begin hstate<=H_IDLE;save_seen_h<=0;result_pub_h<=0;result_ok_h<=0;host_save_protocol_fault<=0;read_bad<=0;end
  else begin
   if(invalid_read)begin host_save_protocol_fault<=1;read_bad<=1;end
   case(hstate)
    H_IDLE:if(save_pub_h[1]!=save_seen_h)begin hstate<=H_SETTLE;read_bad<=0;end
    H_SETTLE:hstate<=H_ARM;
    H_ARM:if(!target_ack)hstate<=H_ISSUE;
    H_ISSUE:hstate<=H_WAIT_CLEAR;
    H_WAIT_CLEAR:if(!target_done)hstate<=target_ack?H_WAIT_DONE:H_WAIT_ACK;
    H_WAIT_ACK:if(target_done)begin
      if(target_ack)finish_result(target_err==0&&!read_bad&&!invalid_read);
      else begin host_save_protocol_fault<=1;finish_result(1'b0);end
     end else if(target_ack)hstate<=H_WAIT_DONE;
    H_WAIT_DONE:if(target_done)finish_result(target_err==0&&!read_bad&&!invalid_read);
    default:hstate<=H_IDLE;
   endcase
  end
 end
endmodule

