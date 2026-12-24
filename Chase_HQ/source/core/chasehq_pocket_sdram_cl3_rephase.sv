// P001 isolated direct SDRAM experiment, NOT a verified board controller.
// Native 96MHz game/controller domain; related forward clock nominal +180deg.
// Same 4-client word/toggle seam as historical Chase HQ game top.
// Pocket 32Mx16 uses 1024 columns, 8192 rows, 4 banks.
// Restrict to 24-bit logical words -> 32MiB of 64MiB: col[9:0], bank[11:10],
// row={0,word[23:12]}. All boot/download and runtime must use this map.
// BL1 CL3 page-mode reads; explicit precharge and per-bank open-row tracking.
module chasehq_pocket_sdram_cl3_rephase #(
 parameter INITIAL_CYCLES=19200, // 200us at 96MHz
 parameter REFRESH_CYCLES=640    // 6.667us before scheduling/command overhead
)(
 input wire clk,clk_fwd,init,
 // Hold runtime_quiesce through runtime client's reset; do not drop
 // until runtime_quiesced. p0 retains phase across download/runtime.
 input wire runtime_quiesce,runtime_clients_reset,output wire runtime_drained,runtime_quiesced,
 output reg initialized,output reg fault,
 input wire [24:1] addr0,addr1,addr2,addr3,
 input wire [15:0] din0,input wire wrl0,wrh0,
 input wire req0,req1,req2,req3,
 output reg ack0,ack1,ack2,ack3,
 input wire [3:0] len2,len3,
 output reg [15:0] dout0,dout1,burst_dout,
 output reg burst_dout_valid,burst_owner,
 (* altera_attribute="-name FAST_OUTPUT_REGISTER ON" *) output reg [12:0] dram_a,
 (* altera_attribute="-name FAST_OUTPUT_REGISTER ON" *) output reg [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 output wire dram_clk,dram_cke,
 (* altera_attribute="-name FAST_OUTPUT_REGISTER ON" *) output reg dram_ras_n,dram_cas_n,dram_we_n
);
 localparam POWER=0,INIT_PRE=1,INIT_REF1=2,INIT_REF2=3,INIT_MRS=4,INIT_EMRS=5,INIT_DONE=6,
 WAIT=7,IDLE=8,PLAN=9,ACT=10,READ=11,DRAIN=12,WRITE=13,WRITE_ACK=14,
 REF_PRE=15,REFRESH=16;
 localparam CMD_NOP=3'b111,CMD_ACT=3'b011,CMD_READ=3'b101,CMD_WRITE=3'b100,
 CMD_PRE=3'b010,CMD_REF=3'b001,CMD_MRS=3'b000;
 localparam TRCD=2,TRP=2,TRAS=5,TRFC=8,TMRD=2,TWR=2,TRRD=2;
 localparam integer DELAY_W=$clog2(INITIAL_CYCLES+1)>4?$clog2(INITIAL_CYCLES+1):4;
 localparam integer REF_W=$clog2(REFRESH_CYCLES+64)>4?$clog2(REFRESH_CYCLES+64):4;
 reg [4:0] state,after_wait;
 reg [DELAY_W-1:0] delay_count;
 reg [REF_W-1:0] refresh_age;
 reg [3:0] row_open;
 reg [11:0] row_tag[0:3];
 reg [2:0] row_age[0:3];
 reg [1:0] wr_age[0:3],act_age;
 reg [1:0] owner,rr,bank;
 reg [11:0] row;
 reg [9:0] col;
 reg [3:0] issue_left,return_left;
 reg [3:0] transfer_req;
 reg write_l;reg [15:0] data_l;reg [1:0] mask_l;
 reg [4:0] rd_pipe;
 (* altera_attribute="-name FAST_INPUT_REGISTER ON" *) reg [15:0] dq_hold;
 (* altera_attribute="-name FAST_OUTPUT_REGISTER ON" *) reg [15:0] tx_data;
 reg tx_oe; // logical observation copy, no pin load
 // One output-enable flop per pin so each packs in its own I/O cell.
 (* altera_attribute="-name FAST_OUTPUT_ENABLE_REGISTER ON", preserve, dont_merge *) reg [15:0] tx_oe_pin;
`ifdef CHQ_SDRAM_BEHAVIORAL_DDIO
 assign dram_clk=clk_fwd;
`else
 // Forward the clock from an I/O cell, not through fabric routing.
 altddio_out #(.width(1),.intended_device_family("Cyclone V"),.oe_reg("UNREGISTERED"),
  .extend_oe_disable("OFF"),.invert_output("OFF"),.power_up_high("OFF"),
  .lpm_type("altddio_out"),.lpm_hint("UNUSED"))
 clk_ddio(.datain_h(1'b1),.datain_l(1'b0),.outclock(clk_fwd),.dataout(dram_clk),
  .aclr(1'b0),.aset(1'b0),.sclr(1'b0),.sset(1'b0),.oe(1'b1),.outclocken(1'b1),.oe_out());
`endif
 assign dram_cke=1'b1;
 genvar gi;
 generate for(gi=0;gi<16;gi=gi+1)begin:dq_pin assign dram_dq[gi]=tx_oe_pin[gi]?tx_data[gi]:1'bz;end endgenerate
 // JEDEC CL3: READ sampled at forward edge F. The word is launched by F+2,
 // is valid tAC (max5.5ns) later, is valid AT F+3, and holds tOH past F+3.
 // The forwarded clock is G+7.068ns (not +180deg), so the round trip through both
 // pads lands mid-eye on game edge G+4, which is F+3 plus 3.35ns. Fitted I/O-cell
 // window over all four corners is F+3 +1.7..+4.9ns. Consume a full cycle later, G+5.
 // The previous F+4 capture returned the NEXT burst word (Pocket hardware 2026-12-23).
 always @(posedge clk)dq_hold<=dram_dq;
 wire [3:0] reqs={req3,req2,req1,req0};
 wire [3:0] acks={ack3,ack2,ack1,ack0};
 // Drain/guard admits no new request, including runtime map on p0.
 // Once clients are reset, p0 may finish retained map phase or download.
 wire [3:0] pending=(reqs^acks)&(runtime_quiesce?(runtime_clients_reset?4'b0001:4'b0000):4'b1111);
 reg grant_valid;reg [1:0] grant;reg [23:0] grant_addr;reg [3:0] grant_len;
 wire [10:0] grant_end={1'b0,grant_addr[9:0]}+{7'd0,grant_len};
 always @* begin
  grant=rr;grant_valid=0;
  for(integer i=0;i<4;i++)if(!grant_valid&&pending[2'(rr+i)])begin grant=2'(rr+i);grant_valid=1;end
  case(grant)
   0:begin grant_addr=addr0;grant_len=1;end
   1:begin grant_addr=addr1;grant_len=1;end
   2:begin grant_addr=addr2;grant_len=len2;end
   default:begin grant_addr=addr3;grant_len=len3;end
  endcase
 end
 wire bank_can_pre=!row_open[bank]||(row_age[bank]>=TRAS&&wr_age[bank]>=TWR);
 reg all_can_pre;
 always @* begin
  all_can_pre=1;
  for(integer k=0;k<4;k++)if(row_open[k]&&(row_age[k]<TRAS||wr_age[k]<TWR))all_can_pre=0;
 end
 assign runtime_drained=runtime_quiesce && initialized && state==IDLE && rd_pipe==0;
 assign runtime_quiesced=runtime_drained && runtime_clients_reset && !fault &&
                         state==IDLE && (reqs[3:1]==acks[3:1]);
 task automatic command(input [2:0] cmd,input [1:0] b,input [12:0] a);
 begin {dram_ras_n,dram_cas_n,dram_we_n}<=cmd;dram_ba<=b;dram_a<=a;end
 endtask
 task automatic delay_to(input [4:0] target,input integer clocks);
 begin
  if(clocks<=1)state<=target;
  else begin after_wait<=target;delay_count<=DELAY_W'(clocks-1);state<=WAIT;end
 end
 endtask
 task automatic ack_owner;
 begin
  case(owner)
   0:ack0<=transfer_req[0];1:ack1<=transfer_req[1];
   2:ack2<=transfer_req[2];3:ack3<=transfer_req[3];
  endcase
 end
 endtask
 always @(posedge clk)begin
  if(init)begin
   state<=POWER;after_wait<=POWER;delay_count<=DELAY_W'(INITIAL_CYCLES);
   initialized<=0;fault<=0;refresh_age<=0;row_open<=0;act_age<=TRRD;
   transfer_req<=0;owner<=0;rr<=0;bank<=0;row<=0;col<=0;issue_left<=0;return_left<=0;
   write_l<=0;data_l<=0;mask_l<=0;rd_pipe<=0;
   ack0<=0;ack1<=0;ack2<=0;ack3<=0;dout0<=0;dout1<=0;
   burst_dout<=0;burst_owner<=0;burst_dout_valid<=0;
   for(integer k=0;k<4;k++)begin row_tag[k]<=0;row_age[k]<=TRAS;wr_age[k]<=TWR;end
   command(CMD_NOP,0,0);dram_dqm<=2'b11;tx_data<=0;tx_oe<=0;tx_oe_pin<=0;
  end else begin
   command(CMD_NOP,0,0);dram_dqm<= initialized ? 2'b00 : 2'b11;tx_oe<=0;tx_oe_pin<=0;
   burst_dout_valid<=0;
   rd_pipe<={rd_pipe[3:0],state==READ};
   if(initialized&&!(&refresh_age))refresh_age<=refresh_age+1'b1;
   if(act_age<TRRD)act_age<=act_age+1'b1;
   for(integer k=0;k<4;k++)begin
    if(row_age[k]<TRAS)row_age[k]<=row_age[k]+1'b1;
    if(wr_age[k]<TWR)wr_age[k]<=wr_age[k]+1'b1;
   end
   case(state)
    POWER:if(delay_count==0)state<=INIT_PRE;else delay_count<=delay_count-1'b1;
    INIT_PRE:begin command(CMD_PRE,0,13'h400);delay_to(INIT_REF1,TRP);end
    INIT_REF1:begin command(CMD_REF,0,0);delay_to(INIT_REF2,TRFC);end
    INIT_REF2:begin command(CMD_REF,0,0);delay_to(INIT_MRS,TRFC);end
    INIT_MRS:begin command(CMD_MRS,0,13'h230);delay_to(INIT_EMRS,TMRD);end // BL1, CL3, single write
    INIT_EMRS:begin command(CMD_MRS,2,0);delay_to(INIT_DONE,TMRD);end
    INIT_DONE:begin initialized<=1;refresh_age<=0;state<=IDLE;end
    WAIT:if(delay_count<=1)state<=after_wait;else delay_count<=delay_count-1'b1;
    IDLE:begin
     // Ordinary runtime reset rephases only ports 1..3 after in-flight
     // accesses drain, and while runtime is explicitly quiesced.
     if(runtime_quiesce&&runtime_clients_reset)begin ack1<=req1;ack2<=req2;ack3<=req3;end
     if(refresh_age>=REFRESH_CYCLES)state<=|row_open?REF_PRE:REFRESH;
     else if(grant_valid&&!fault)begin
      // B01 actual burst clients len1/2/4 are naturally aligned.
      // Reject impossible or cross-physical-row input without false ACK.
      if(grant_len<1||grant_len>8||grant_end>1024)fault<=1;
      else begin
       owner<=grant;rr<=grant+1'b1;transfer_req<=reqs;
       bank<=grant_addr[11:10];row<=grant_addr[23:12];col<=grant_addr[9:0];
       issue_left<=grant_len;return_left<=grant_len;
       write_l<=grant==0&&(wrl0||wrh0);
       data_l<=din0;mask_l<={!wrh0,!wrl0};
       state<=PLAN;
      end
     end
    end
    PLAN:if(row_open[bank])begin
     if(row_tag[bank]==row)state<=write_l?WRITE:READ;
     else if(bank_can_pre)begin command(CMD_PRE,bank,0);row_open[bank]<=0;delay_to(ACT,TRP);end
    end else state<=ACT;
    ACT:if(act_age>=TRRD)begin
     command(CMD_ACT,bank,{1'b0,row});row_open[bank]<=1;row_tag[bank]<=row;
     row_age[bank]<=0;act_age<=0;delay_to(write_l?WRITE:READ,TRCD);
    end
    READ:begin
     command(CMD_READ,bank,{3'b000,col});
     col<=col+1'b1;issue_left<=issue_left-1'b1;
     if(issue_left==1)state<=DRAIN;
    end
    DRAIN:;
    WRITE:begin
     command(CMD_WRITE,bank,{3'b000,col});
     dram_dqm<=mask_l;tx_data<=data_l;tx_oe<=1;tx_oe_pin<=16'hffff;wr_age[bank]<=0;
     delay_to(WRITE_ACK,TWR);
    end
    WRITE_ACK:begin ack_owner();state<=IDLE;end
    REF_PRE:if(all_can_pre)begin command(CMD_PRE,0,13'h400);row_open<=0;delay_to(REFRESH,TRP);end
    REFRESH:begin command(CMD_REF,0,0);refresh_age<=0;delay_to(IDLE,TRFC);end
    default:state<=POWER;
   endcase
   if(rd_pipe[4])begin
    if(owner==0)dout0<=dq_hold;
    else if(owner==1)dout1<=dq_hold;
    else if(!runtime_clients_reset)begin burst_dout_valid<=1;burst_owner<=owner==3;burst_dout<=dq_hold;end
    return_left<=return_left-1'b1;
    if(return_left==1)begin ack_owner();state<=IDLE;end
   end
  end
 end
endmodule


