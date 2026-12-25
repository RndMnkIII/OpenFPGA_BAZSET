// SPDX-License-Identifier: GPL-3.0-only
// Pocket serial backup candidate derived from B02 deco32_eeprom93c46_atomic
// (Kaneko 93C46 donor Copyright 2026 alphanu1).
// Two RAM banks, atomically committed staged image. Active all-word operations
// use valid bitmap + default word, avoiding 64 parallel writes and wide ports.
// Host capture: sample revision before/after reading all 64 snapshot words;
// accept only stable revision. Snapshot collision must trigger retry.
module dg_pocket_sound_eeprom93c46 #(
 parameter integer CLK_HZ=28000000, WRITE_US=1750, ERASE_US=1000, ALL_US=8000
)(
 input wire clk,cold_reset,rst,cs,sk,di,output wire do_out,
 input wire stage_begin,stage_we,input wire [5:0] stage_addr,input wire [15:0] stage_data,
 input wire restore_commit,output wire restore_ready,output wire restore_accepted,
 input wire [5:0] snapshot_addr,output wire [15:0] snapshot_word,
 output reg [31:0] revision,input wire save_commit,input wire [31:0] saved_revision,
 input wire dirty_clr,output reg dirty,
 output wire [2:0] dbg_state,output wire [19:0] dbg_busy,output wire dbg_wen
);
 localparam integer US=CLK_HZ/1000000;
 localparam integer T_WRITE=WRITE_US*US,T_ERASE=ERASE_US*US,T_ALL=ALL_US*US;
 localparam integer BUSY_W=$clog2(T_ALL+1);
 localparam S_RESET=0,S_WAIT_START=1,S_WAIT_CMD=2,S_READING=3,S_WAIT_DATA=4,S_WAIT_DONE=5;
 reg [2:0] state;reg [7:0] cmd;reg [31:0] sr;reg [4:0] bits;
 reg [5:0] addr;reg [9:0] rcnt;reg wen;reg [BUSY_W-1:0] busy;
 reg sk_d;
 always @(posedge clk) sk_d<=sk;
 wire sk_rise=sk&&!sk_d;
 assign do_out=state==S_WAIT_START?(busy==0):sr[31];
 assign dbg_state=state;assign dbg_busy=20'(busy);assign dbg_wen=wen;
 wire serial_edge=!rst&&!cold_reset&&cs&&sk_rise&&wen;
 wire command_final=serial_edge&&state==S_WAIT_CMD&&bits==7;
 wire data_final=serial_edge&&state==S_WAIT_DATA&&bits==15;
 wire [7:0] shifted_cmd={cmd[6:0],di};
 wire erase_one=command_final&&shifted_cmd[7:6]==2'b11;
 wire erase_all=command_final&&shifted_cmd[7:4]==4'b0010;
 wire serial_store=erase_one||erase_all||data_final;
 wire serial_all=erase_all||(data_final&&cmd[7:6]!=2'b01);
 wire [5:0] write_addr=command_final?{cmd[4:0],di}:addr;
 wire [15:0] write_data=command_final?16'hffff:{sr[14:0],di};
 wire [5:0] read_addr=addr+rcnt[9:4];
 reg active_bank=0;
 // Q009: four sixteen-bit rows per validity bitmap. Group bits
 // invalidate stale masks immediately, without clearing MLAB contents.
 // The committed image has complete coverage, so an all-valid fast bit
 // represents it without writing any masks on the atomic bank swap.
 reg active_all_valid=0;
 reg [3:0] active_group_valid=0,stage_group_valid=0,stage_group_full=0;
 wire [15:0] active_write_q,active_serial_q,active_snapshot_q,stage_write_q;
 wire [15:0] active_next=(active_group_valid[write_addr[5:4]]?active_write_q:16'b0)|(16'b1<<write_addr[3:0]);
 wire [15:0] stage_next=(stage_group_valid[stage_addr[5:4]]?stage_write_q:16'b0)|(16'b1<<stage_addr[3:0]);
 wire active_mask_we=!restore_accepted&&serial_store&&!serial_all&&!active_all_valid;
 wire stage_mask_we=stage_store&&!restore_accepted;
 // Separate read copies allow serial, snapshot, and RMW address to differ.
 dg_q009_eeprom_valid_mlab a_write(.clk(clk),.we(active_mask_we),.wa({3'b0,write_addr[5:4]}),.ra({3'b0,write_addr[5:4]}),.wd(active_next),.q(active_write_q));
 dg_q009_eeprom_valid_mlab a_serial(.clk(clk),.we(active_mask_we),.wa({3'b0,write_addr[5:4]}),.ra({3'b0,read_addr[5:4]}),.wd(active_next),.q(active_serial_q));
 dg_q009_eeprom_valid_mlab a_snapshot(.clk(clk),.we(active_mask_we),.wa({3'b0,write_addr[5:4]}),.ra({3'b0,snapshot_addr[5:4]}),.wd(active_next),.q(active_snapshot_q));
 dg_q009_eeprom_valid_mlab s_write(.clk(clk),.we(stage_mask_we),.wa({3'b0,stage_addr[5:4]}),.ra({3'b0,stage_addr[5:4]}),.wd(stage_next),.q(stage_write_q));
 reg [15:0] active_default=16'hffff;
 reg stage_started=0;
 assign restore_ready=stage_started&&(&stage_group_full);
 assign restore_accepted=restore_commit&&rst&&!cold_reset&&restore_ready&&!stage_begin&&!stage_we;
 wire stage_store=stage_we&&stage_started&&!stage_begin&&!restore_accepted;
 wire store0=(!active_bank&&serial_store&&!serial_all)||(active_bank&&stage_store);
 wire store1=(active_bank&&serial_store&&!serial_all)||(!active_bank&&stage_store);
 wire [5:0] waddr0=active_bank?stage_addr:write_addr;
 wire [5:0] waddr1=active_bank?write_addr:stage_addr;
 wire [15:0] wdata0=active_bank?stage_data:write_data;
 wire [15:0] wdata1=active_bank?write_data:stage_data;
 // Port A: serial read or write (also staging when bank inactive).
 // Port B: synchronous snapshot read; never accept mixed-port collision without revision retry.
 wire [15:0] serial_q0,serial_q1,snap_q0,snap_q1;
 dg_pocket_eeprom_bank_m10k bank0(.clk(clk),.we(store0),.rd(!store0),.addr(store0?waddr0:read_addr),.data(wdata0),.external_addr(snapshot_addr),.q(serial_q0),.external_q(snap_q0));
 dg_pocket_eeprom_bank_m10k bank1(.clk(clk),.we(store1),.rd(!store1),.addr(store1?waddr1:read_addr),.data(wdata1),.external_addr(snapshot_addr),.q(serial_q1),.external_q(snap_q1));
 reg serial_valid_q,snap_valid_q,snap_bank_q;
 reg [15:0] serial_default_q,snap_default_q;
 always @(posedge clk)begin
  serial_valid_q<=active_all_valid||(active_group_valid[read_addr[5:4]]&&active_serial_q[read_addr[3:0]]);
  serial_default_q<=active_default;
  snap_bank_q<=active_bank;
  snap_valid_q<=active_all_valid||(active_group_valid[snapshot_addr[5:4]]&&active_snapshot_q[snapshot_addr[3:0]]);
  snap_default_q<=active_default;
 end
 wire [15:0] serial_word=serial_valid_q?(active_bank?serial_q1:serial_q0):serial_default_q;
 assign snapshot_word=snap_valid_q?(snap_bank_q?snap_q1:snap_q0):snap_default_q;
 // EEPROM contents persist across rst and cold_reset as in donor.
 always @(posedge clk)begin
  if(restore_accepted)begin
   active_bank<=!active_bank;stage_started<=0;
   // Ready proves every word of the staged bank was written.
   active_all_valid<=1;active_group_valid<=0;
  end else begin
   if(stage_begin)begin stage_started<=1;stage_group_valid<=0;stage_group_full<=0;end
   else if(stage_store)begin
    stage_group_valid[stage_addr[5:4]]<=1;
    stage_group_full[stage_addr[5:4]]<=&stage_next;
   end
   if(serial_store)begin
    if(serial_all)begin active_all_valid<=0;active_group_valid<=0;active_default<=write_data;end
    else if(!active_all_valid)active_group_valid[write_addr[5:4]]<=1;
   end
  end
 end
 always @(posedge clk)begin
  if(cold_reset)revision<=0;
  if(cold_reset||dirty_clr||(save_commit&&saved_revision==revision))dirty<=0;
  if(restore_accepted)begin revision<=revision+1'b1;dirty<=0;end
  if(rst||cold_reset)begin
   state<=S_RESET;cmd<=0;sr<=32'hffffffff;bits<=0;addr<=0;rcnt<=0;wen<=0;busy<=0;
  end else begin
   if(busy!=0)busy<=busy-1'b1;
   if(!cs)begin state<=S_RESET;sr<=32'hffffffff;bits<=0;end
   else if(state==S_RESET)begin state<=S_WAIT_START;sr<=32'hffffffff;bits<=0;end
   else if(sk_rise)begin
    case(state)
    S_WAIT_START:if(di)begin state<=S_WAIT_CMD;bits<=0;sr<=32'hffffffff;end
    S_WAIT_CMD:begin
     cmd<=shifted_cmd;bits<=bits+1'b1;
     if(bits==7)begin
      addr<={cmd[4:0],di};
      casez(shifted_cmd)
       8'b10??????:begin state<=S_READING;rcnt<=0;sr<=0;end
       8'b01??????:begin state<=S_WAIT_DATA;bits<=0;sr<=32'hffffffff;end
       8'b11??????:begin if(wen)begin busy<=BUSY_W'(T_ERASE);dirty<=1;revision<=revision+1'b1;end state<=S_WAIT_DONE;end
       8'b0011????:begin wen<=1;state<=S_WAIT_DONE;end
       8'b0000????:begin wen<=0;state<=S_WAIT_DONE;end
       8'b0010????:begin if(wen)begin busy<=BUSY_W'(T_ALL);dirty<=1;revision<=revision+1'b1;end state<=S_WAIT_DONE;end
       default:begin state<=S_WAIT_DATA;bits<=0;sr<=32'hffffffff;end
      endcase
     end
    end
    S_READING:begin rcnt<=rcnt+1'b1;if(rcnt[3:0]==0)sr<={serial_word,16'd0};else sr<={sr[30:0],1'b1};end
    S_WAIT_DATA:begin
     sr<={sr[30:0],di};bits<=bits+1'b1;
     if(bits==15)begin
      if(wen)begin busy <= (cmd[7:6] == 2'b01) ? BUSY_W'(T_WRITE) : BUSY_W'(T_ALL);dirty<=1;revision<=revision+1'b1;state<=S_WAIT_DONE;end
      else state<=S_RESET;
     end
    end
    S_WAIT_DONE:;
    default:state<=S_WAIT_START;
    endcase
   end
  end
 end
endmodule

// Same-clock dual-port primitive, based on the retained-score RAM helper.
module dg_pocket_eeprom_bank_m10k(
 input wire clk,we,rd,input wire [5:0] addr,external_addr,
 input wire [15:0] data,output wire [15:0] q,external_q);
 `ifdef SIMULATION
 reg [15:0] mem[0:63],a_q,b_q;
 always @(posedge clk)begin
  if(we)mem[addr]<=data;
  if(rd)a_q<=mem[addr];
  b_q<=mem[external_addr];
 end
 assign q=a_q;assign external_q=b_q;
 `else
 altsyncram #(
  .operation_mode("BIDIR_DUAL_PORT"),.width_a(16),.widthad_a(6),.numwords_a(64),
  .width_b(16),.widthad_b(6),.numwords_b(64),
  .width_byteena_a(1),.width_byteena_b(1),
  .address_reg_b("CLOCK1"),.rdcontrol_reg_b("CLOCK1"),.indata_reg_b("CLOCK1"),.wrcontrol_wraddress_reg_b("CLOCK1"),
  .outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),
  .clock_enable_input_a("NORMAL"),.clock_enable_input_b("NORMAL"),
  .clock_enable_output_a("NORMAL"),.clock_enable_output_b("NORMAL"),
  .read_during_write_mode_port_a("DONT_CARE"),.read_during_write_mode_port_b("DONT_CARE"),
  .read_during_write_mode_mixed_ports("DONT_CARE"),
  .intended_device_family("Cyclone V"),.ram_block_type("M10K"),.power_up_uninitialized("FALSE")
 ) ram(.clock0(clk),.clock1(clk),.clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),
  .address_a(addr),.data_a(data),.wren_a(we),.rden_a(rd),.q_a(q),
  .address_b(external_addr),.data_b(16'b0),.wren_b(1'b0),.rden_b(1'b1),.q_b(external_q),
  .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif
endmodule

module dg_q009_eeprom_valid_mlab(input wire clk,we,input wire [4:0] wa,ra,input wire [15:0] wd,output wire [15:0] q);
`ifdef SIMULATION
 reg [15:0] mem[0:31];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign q=mem[ra];
`else
 altdpram #(.width(16),.widthad(5),.numwords(32),
   .intended_device_family("Cyclone V"),.ram_block_type("MLAB"),
   .lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),
   .outdata_reg("UNREGISTERED"),.read_during_write_mode_mixed_ports("DONT_CARE"),
   .width_byteena(1)) ram(
   .wren(we),.data(wd),.wraddress(wa),.inclock(clk),.inclocken(1'b1),
   .rden(1'b1),.rdaddress(ra),.wraddressstall(1'b0),.rdaddressstall(1'b0),
   .byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(q));
`endif
endmodule
