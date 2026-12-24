`timescale 1ns/1ps
// Test-only, nominal CL3 pin model for the exact Chase HQ B02 controller.
// Never synthesize. Only the SDRAM pins and passive TX-enable observation enter this model.
// 24-bit logical WORD addresses; four banks; only 4096 of physical 8192 rows per bank.
// Stateful byte validity; strict unread-valid default, optional synthetic isolated-test pattern.
module chq7_sdram_pin_rw_bfm #(
 parameter integer WORD_COUNT=16777216,
 parameter bit ALLOW_UNWRITTEN_PATTERN=1'b0,
 parameter integer POWER_WAIT_CYCLES=19200,
 parameter integer MAX_REFRESH_GAP_CYCLES=750
)(
 input wire init,initialized,
 input wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 input wire [12:0] dram_a,
 input wire [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 input wire dut_tx_oe, // observation only, never drives/gates DUT
 output integer reads,writes,refreshes,activates,precharges,max_refresh_gap,
 output reg [3:0] bank_seen,
 output reg [23:0] highest_word_written,
 output reg write_event,
 output reg [23:0] last_write_addr,
 output reg [15:0] last_write_data,
 output reg [1:0] last_write_dqm
);
 localparam [2:0] NOP=3'b111,ACT=3'b011,READ=3'b101,WRITE=3'b100,
                  PRE=3'b010,REF=3'b001,MRS=3'b000;
 localparam integer TRCD=2,TRP=2,TRAS=5,TRC=6,TRFC=8,TMRD=2,TWR=2,TRRD=2,TREAD_PRE=4;
 wire [2:0] cmd={dram_ras_n,dram_cas_n,dram_we_n};
 reg [17:0] store [0:WORD_COUNT-1]; // [17:16] high/low valid, [15:0] data
 reg [3:0] opened;
 reg [11:0] rows[0:3];
 integer last_act[0:3],last_pre[0:3],last_wr[0:3],last_rd[0:3];
 integer pin_cycles,last_ref,last_mrs,last_act_any,init_cmds,mr_count,emr_count;
 integer init_dqm_checked,init_dqm_commands,partial_writes,full_writes;
 reg [2:0] rd_valid;
 reg [15:0] rd_words[0:2];
 reg [1:0] dqm1,dqm2;
 reg [15:0] dq_model=0;
 reg dq_model_en=0;
 reg [23:0] cmd_word;
 assign dram_dq=dq_model_en?dq_model:16'hzzzz;
 initial begin
  if(WORD_COUNT<1||WORD_COUNT>16777216)$fatal(1,"BFM_WORD_COUNT");
  for(integer i=0;i<WORD_COUNT;i++)store[i]=18'd0;
 end
 function automatic [15:0] fallback_pattern(input [23:0] word_addr);
  fallback_pattern=word_addr[15:0]^{word_addr[23:16],word_addr[23:16]}^16'ha53c;
 endfunction
 function automatic [1:0] word_valid(input [23:0] word_addr);
  if(integer'(word_addr)<WORD_COUNT)word_valid=store[word_addr][17:16];
  else word_valid=2'b00;
 endfunction
 function automatic [15:0] word_at(input [23:0] word_addr);
  reg [1:0] v;
  reg [15:0] result;
  begin
   v=word_valid(word_addr);
   result=ALLOW_UNWRITTEN_PATTERN?fallback_pattern(word_addr):16'hxxxx;
   if(integer'(word_addr)<WORD_COUNT)begin
    if(v[0]) result[7:0]=store[word_addr][7:0];
    if(v[1]) result[15:8]=store[word_addr][15:8];
   end
   word_at=result;
  end
 endfunction
 task automatic check_pre(input integer b);
  begin
   if(opened[b]&&(pin_cycles-last_act[b]<TRAS||pin_cycles-last_wr[b]<TWR||
                  pin_cycles-last_rd[b]<TREAD_PRE))
    $fatal(1,"BFM_PRE_TOO_EARLY bank=%0d cyc=%0d",b,pin_cycles);
   opened[b]=1'b0;last_pre[b]=pin_cycles;
  end
 endtask
 always @(dut_tx_oe or dq_model_en)
  if(dut_tx_oe===1'b1&&dq_model_en===1'b1)$fatal(1,"BFM_DQ_CONTENTION");
 // Persistent storage is deliberately NOT reset by controller init.
 // Command/coverage state resets each controller init epoch. A reload must
 // independently compare each write/in-order stream as well as final bytes.
 always @(posedge dram_clk)begin
  if(init)begin
   if(dram_dqm!==2'b11||dut_tx_oe!==1'b0)$fatal(1,"BFM_RESET_DQM_OR_DRIVE");
   if(cmd!==NOP)$fatal(1,"BFM_RESET_NOT_NOP");
   opened=0;bank_seen=0;pin_cycles=0;last_ref=-99;last_mrs=-99;last_act_any=-99;
   init_cmds=0;mr_count=0;emr_count=0;reads=0;writes=0;refreshes=0;
   activates=0;precharges=0;max_refresh_gap=0;highest_word_written=0;
   init_dqm_checked=0;init_dqm_commands=0;partial_writes=0;full_writes=0;
   write_event=0;last_write_addr=0;last_write_data=0;last_write_dqm=3;
   rd_valid<=0;dq_model_en<=0;dqm1<=0;dqm2<=0;
   for(integer b=0;b<4;b++)begin
    rows[b]=0;last_act[b]=-99;last_pre[b]=-99;last_wr[b]=-99;last_rd[b]=-99;
   end
   for(integer q=0;q<3;q++)rd_words[q]<=0;
  end else begin
   pin_cycles++;
   write_event=0;
   if(dram_cke!==1'b1)$fatal(1,"BFM_CKE");
   if((^cmd)===1'bx)$fatal(1,"BFM_UNKNOWN_COMMAND");
   if(!initialized)begin
    init_dqm_checked++;
    if(dram_dqm!==2'b11||dut_tx_oe!==1'b0)$fatal(1,"BFM_INIT_DQM_OR_DRIVE");
    if(cmd!=NOP)init_dqm_commands++;
   end else if(init_cmds!=5||mr_count!=1||emr_count!=1||refreshes<2)
    $fatal(1,"BFM_EARLY_INITIALIZED");
   // CL3 nominal output starts after F+3+tAC; controller captures F+4
   // (matching existing independently reviewed pin fixtures, not a physical eye).
   rd_valid[2:1]<=rd_valid[1:0];rd_valid[0]<=0;
   rd_words[2]<=rd_words[1];rd_words[1]<=rd_words[0];
   dqm2<=dqm1;dqm1<=dram_dqm;
   if(rd_valid[1])begin
    if(dqm1!==2'b00)$fatal(1,"BFM_MASKED_READ_DATA_UNSUPPORTED");
`ifndef KEEPER
    dq_model<=#(2.5+2.39) 16'hxxxx; // tOH min, unknown until tAC
`endif
    dq_model<=#(5.5+6.60) rd_words[1];dq_model_en<=#(2.5+2.39) 1;
   end else begin
`ifndef KEEPER
    dq_model<=#(2.5+2.39) 16'hxxxx;
`endif
    dq_model_en<=#(6+6.60) 0;
   end
   if(initialized&&pin_cycles-last_ref>MAX_REFRESH_GAP_CYCLES)
    $fatal(1,"BFM_REFRESH_OVERDUE gap=%0d",pin_cycles-last_ref);
   if(cmd!=NOP)begin
    if((^ {dram_a,dram_ba,dram_dqm})===1'bx)$fatal(1,"BFM_UNKNOWN_CMD_PINS");
    if(pin_cycles-last_ref<TRFC||pin_cycles-last_mrs<TMRD)$fatal(1,"BFM_RFC_MRD");
    if(!initialized)begin
     case(init_cmds)
      0:if(cmd!=PRE||dram_ba!=0||dram_a!=13'h400||pin_cycles<POWER_WAIT_CYCLES)$fatal(1,"BFM_POWER_PRE");
      1,2:if(cmd!=REF||dram_ba!=0||dram_a!=0)$fatal(1,"BFM_INIT_REFRESH");
      3:if(cmd!=MRS||dram_ba!=0||dram_a!=13'h230)$fatal(1,"BFM_INIT_MR");
      4:if(cmd!=MRS||dram_ba!=2||dram_a!=0)$fatal(1,"BFM_INIT_EMR");
      default:$fatal(1,"BFM_EXTRA_INIT_COMMAND");
     endcase
     init_cmds++;
    end else if(cmd==MRS)$fatal(1,"BFM_RUNTIME_MRS");
    if(cmd!=WRITE&&dut_tx_oe!==1'b0)$fatal(1,"BFM_UNEXPECTED_DUT_DRIVE");
    case(cmd)
     PRE:begin
      if({dram_a[12:11],dram_a[9:0]}!=0)$fatal(1,"BFM_PRE_ADDRESS");
      if(dram_a[10])for(integer b=0;b<4;b++)check_pre(b);
      else check_pre(integer'(dram_ba));
      precharges++;
     end
     REF:begin
      if(opened!=0)$fatal(1,"BFM_REFRESH_OPEN_BANK");
      for(integer b=0;b<4;b++)if(pin_cycles-last_pre[b]<TRP)$fatal(1,"BFM_REFRESH_TRP");
      if(refreshes>=2&&pin_cycles-last_ref>max_refresh_gap)
       max_refresh_gap=pin_cycles-last_ref;
      refreshes++;last_ref=pin_cycles;
     end
     MRS:begin
      if(opened!=0||refreshes<2)$fatal(1,"BFM_MRS_ORDER");
      if(dram_ba==0&&dram_a==13'h230)mr_count++;
      else if(dram_ba==2&&dram_a==0)emr_count++;
      else $fatal(1,"BFM_MRS_VALUE");
      last_mrs=pin_cycles;
     end
     ACT:begin
      if(!initialized||opened[dram_ba]||dram_a[12]||
         pin_cycles-last_pre[dram_ba]<TRP||pin_cycles-last_act[dram_ba]<TRC||
         pin_cycles-last_act_any<TRRD)$fatal(1,"BFM_ACT_TIMING_OR_MAP");
      opened[dram_ba]=1;rows[dram_ba]=dram_a[11:0];
      last_act[dram_ba]=pin_cycles;last_act_any=pin_cycles;
      activates++;bank_seen[dram_ba]=1;
     end
     READ,WRITE:begin
      if(!initialized||!opened[dram_ba]||pin_cycles-last_act[dram_ba]<TRCD||
         dram_a[12:10]!=0)$fatal(1,"BFM_COLUMN_TIMING_OR_MAP");
      cmd_word={rows[dram_ba],dram_ba,dram_a[9:0]};
      if(cmd==READ)begin
       if(dram_dqm!==2'b00||dut_tx_oe!==1'b0)$fatal(1,"BFM_READ_DQM_OR_DRIVE");
       if(!ALLOW_UNWRITTEN_PATTERN&&word_valid(cmd_word)!==2'b11)
        $fatal(1,"BFM_UNWRITTEN_READ logical_word=%h valid=%b",cmd_word,word_valid(cmd_word));
       rd_valid[0]<=1;rd_words[0]<=word_at(cmd_word);
       reads++;last_rd[dram_ba]=pin_cycles;
      end else begin
       if(integer'(cmd_word)>=WORD_COUNT||dut_tx_oe!==1'b1||dram_dqm===2'b11||
          (^dram_dq)===1'bx)$fatal(1,"BFM_BAD_WRITE addr=%h data=%h mask=%b",cmd_word,dram_dq,dram_dqm);
       if(!dram_dqm[0])begin store[cmd_word][7:0]=dram_dq[7:0];store[cmd_word][16]=1;end
       if(!dram_dqm[1])begin store[cmd_word][15:8]=dram_dq[15:8];store[cmd_word][17]=1;end
       write_event=1;last_write_addr=cmd_word;last_write_data=dram_dq;last_write_dqm=dram_dqm;
       writes++;last_wr[dram_ba]=pin_cycles;
       if(dram_dqm==0)full_writes++;else partial_writes++;
       if(cmd_word>highest_word_written)highest_word_written=cmd_word;
      end
     end
     default:$fatal(1,"BFM_UNEXPECTED_COMMAND cmd=%b",cmd);
    endcase
   end else if(dut_tx_oe!==1'b0)$fatal(1,"BFM_NOP_DUT_DRIVE");
  end
 end
endmodule
