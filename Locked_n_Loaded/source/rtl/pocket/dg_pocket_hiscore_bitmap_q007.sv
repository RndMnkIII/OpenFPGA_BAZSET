// Dragon Gun score table with retained image in synchronous block RAM.
// Live CPU accesses remain a one-clock reply. Retained image writes are
// serialized; host restore data must remain stable until snapshot_busy falls.
module dg_pocket_hiscore_compact #(parameter SERIAL_RESTORE=0)(
 input wire clk,cold_reset,game_reset,vblank,req,write_req,cheating,
 input wire [23:0] offset,input wire [31:0] wdata,input wire [3:0] mask,
 input wire restore_commit,input wire [2559:0] restore_data,
 input wire restore_image_valid,input wire [31:0] restore_word,
 output wire [6:0] restore_addr,
 input wire save_commit,input wire [31:0] saved_revision,
 output reg reply,output wire [31:0] rdata,
 input wire [6:0] snapshot_addr,output wire [31:0] snapshot_word,
 output reg [31:0] revision,output reg dirty,output wire snapshot_busy);
 localparam IDLE=0,RESTORE_PRIME=1,RESTORE=2,READ=3,STORE=4,HOST_LOAD=5;
 reg [2:0] state;
 reg [6:0] copy_ix;
 wire [31:0] q;
 reg [3:0] read_lanes;
 // Q007: four adjacent validity nibbles share one MLAB row.
 // A reset only clears 20 group flags. First write into a group bypasses
 // stale RAM, subsequent writes OR the exact byte-valid mask. Async read
 // preserves the original one-clock CPU reply and fresh lane accounting.
 reg [19:0] valid_groups;
 wire [4:0] group=ix[6:2];
 wire [15:0] row_q;
 wire [15:0] masked_row=(ix<80&&valid_groups[group])?row_q:16'd0;
 wire [3:0] old_flags=masked_row[{ix[1:0],2'b0}+:4];
 wire flags_we=access&&write_req&&ix<80&&(|mask);
 wire [15:0] flags_wd=masked_row|({12'd0,mask}<<{ix[1:0],2'b0});
 dg_q007_hiscore_valid_mlab flags_ram(.clk(clk),.we(flags_we),.wa(group),.ra(group),.wd(flags_wd),.q(row_q));
 always @(posedge clk)begin
  if(cold_reset||game_reset)valid_groups<=0;
  else if(flags_we)valid_groups[group]<=1;
 end
 reg [8:0] remaining;
 wire [3:0] fresh=(mask&~old_flags)&(ix==79?4'b0001:4'b1111);
 wire [2:0] fresh_count={2'b0,fresh[0]}+{2'b0,fresh[1]}+{2'b0,fresh[2]}+{2'b0,fresh[3]};
 reg valid,ready,vd,init_seen,changed,tainted,scan_changed;
 reg [7:0] first_sig,last_sig;
 wire [6:0] ix=offset[8:2]-7'h61;
 wire signatures=first_sig==8'h20&&last_sig==8'h1b;
 wire image_ok=SERIAL_RESTORE?restore_image_valid:restore_data[7:0]==8'h20&&restore_data[2535:2528]==8'h1b&&restore_data[2559:2536]==24'h444753;
 wire accept_restore=restore_commit&&image_ok;
 assign snapshot_busy=state==READ||state==STORE||state==HOST_LOAD;
 wire access=state==IDLE&&!cold_reset&&!game_reset&&req&&!reply;
 wire restore_write=state==RESTORE&&!cold_reset&&!game_reset;
 wire scan_read=state==READ&&!cold_reset;
 wire [6:0] ram_addr=(state==IDLE)?ix:copy_ix;
 wire [31:0] ret_q,ret_external;
 wire [31:0] ram_data=restore_write?ret_q:wdata;
 wire [3:0] ram_be=restore_write?(copy_ix==79?4'b0001:4'b1111):(access&&write_req?mask:4'b0);
 // Q044: pack four byte lanes into one 32-bit M10K, preserve old data
 // on simultaneous CPU write/read and hold read output when not enabled.
 dg_q044_score_live_m10k live_ram(.clk(clk),.rd(access||scan_read),
  .addr(ram_addr),.wd(ram_data),.be(ram_be),.q(q));
 assign rdata={read_lanes[3]?q[31:24]:8'b0,read_lanes[2]?q[23:16]:8'b0,
               read_lanes[1]?q[15:8]:8'b0,read_lanes[0]?q[7:0]:8'b0};
 always @(posedge clk) begin
  if(cold_reset||game_reset)remaining<=9'd317;
  else if(access&&write_req&&ix<80)remaining<=remaining-{6'b0,fresh_count};
 end
 // Both RAM ports read synchronously. Port A shares read/write, port B
 // serves serial HPS capture. Output is ignored during any retained write.
 // No-wide reset; valid masks the initial contents, exactly as old retained=0.
 wire ret_we=!cold_reset&&!accept_restore&&(state==HOST_LOAD||state==STORE);
 // Synchronous read of word 0 precedes the initial HOST_LOAD edge.
 assign restore_addr=state==HOST_LOAD?copy_ix+7'd1:7'd0;
 wire [31:0] ret_wdata=state==HOST_LOAD?(SERIAL_RESTORE?restore_word:restore_data[copy_ix*32+:32]):
                      copy_ix==79?{24'h444753,q[7:0]}:q;
 wire [6:0] ret_addr=state==RESTORE?copy_ix+7'd1:copy_ix;
 // Use explicit true dual port with same-clock registered read address,
 // equivalent to existing board table RAM. Port A reads on READ/PRIME/RESTORE.
 dg_b02_retained_m10k retained_ram(.clk(clk),.we(ret_we),.addr(ret_addr),.data(ret_wdata),
  .rd(state==READ||state==RESTORE_PRIME||state==RESTORE),.q(ret_q),
  .external_addr(snapshot_addr),.external_q(ret_external));
 assign snapshot_word=valid?ret_external:32'b0;
 always @(posedge clk)begin
  vd<=vblank;reply<=0;
  if(cold_reset)begin
   state<=IDLE;copy_ix<=0;valid<=0;ready<=0;init_seen<=0;changed<=0;
   dirty<=0;revision<=0;tainted<=0;vd<=vblank;read_lanes<=0;
   first_sig<=0;last_sig<=0;scan_changed<=0;
  end else begin
   if(save_commit&&saved_revision==revision&&!snapshot_busy)dirty<=0;
   if(game_reset)begin
    ready<=0;init_seen<=0;changed<=0;read_lanes<=0;tainted<=0;
    first_sig<=0;last_sig<=0;
   end else begin
    if(cheating)tainted<=1;
    if(access)begin
     reply<=1;read_lanes<=old_flags;
     if(write_req)begin
      if(mask[0]&&ix==0)first_sig<=wdata[7:0];
      if(mask[0]&&ix==79)last_sig<=wdata[7:0];
      if(ready&&((ix<79&&|mask)||(ix==79&&mask[0])))changed<=1;
     end
    end
   end
   case(state)
    IDLE:if(!game_reset)begin
     if(vblank&&!vd&&!ready&&!signatures)init_seen<=0;
     if(vblank&&!vd&&!ready&&(remaining==0)&&signatures)begin
      if(init_seen&&!req)begin
       if(valid)begin state<=RESTORE_PRIME;copy_ix<=0;end
       else begin ready<=1;changed<=1;end
      end else init_seen<=1;
     end
     if(vblank&&!vd&&ready&&changed&&signatures&&!req&&!tainted&&!cheating)begin
      state<=READ;copy_ix<=0;changed<=0;scan_changed<=!valid;
     end
    end
    RESTORE_PRIME:if(game_reset)state<=IDLE;else state<=RESTORE;
    RESTORE:if(game_reset)state<=IDLE;
     else if(copy_ix==79)begin state<=IDLE;ready<=1;first_sig<=8'h20;last_sig<=8'h1b;end
     else copy_ix<=copy_ix+1'b1;
    READ:state<=STORE;
    STORE:begin
     if(copy_ix==79)begin
      state<=IDLE;valid<=1;
      if(scan_changed||q[7:0]!=ret_q[7:0])begin dirty<=1;revision<=revision+1'b1;end
     end else begin
      if(q!=ret_q)scan_changed<=1;
      copy_ix<=copy_ix+1'b1;state<=READ;
     end
    end
    HOST_LOAD:if(copy_ix==79)begin state<=IDLE;valid<=1;dirty<=0;end
     else copy_ix<=copy_ix+1'b1;
    default:state<=IDLE;
   endcase
   // Highest priority: overwrite every retained word from immutable
   // host staging. The host keeps its restore ACK pending until done.
   if(accept_restore)begin state<=HOST_LOAD;copy_ix<=0;dirty<=0;end
  end
 end
endmodule


module dg_q007_hiscore_valid_mlab(input wire clk,we,input wire [4:0] wa,ra,input wire [15:0] wd,output wire [15:0] q);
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

module dg_q044_score_live_m10k(
 input wire clk,rd,input wire [6:0] addr,input wire [31:0] wd,
 input wire [3:0] be,output wire [31:0] q);
`ifdef SIMULATION
 reg [31:0] words[0:127],qr;
 always @(posedge clk)begin
  if(rd)qr<=words[addr];
  for(integer k=0;k<4;k++)if(be[k])words[addr][k*8+:8]<=wd[k*8+:8];
 end
 assign q=qr;
`else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(32),.widthad_a(7),.numwords_a(128),
  .width_b(32),.widthad_b(7),.numwords_b(128),.width_byteena_a(4),.width_byteena_b(1),
  .byte_size(8),.address_reg_b("CLOCK0"),.rdcontrol_reg_b("CLOCK0"),
  .outdata_reg_b("UNREGISTERED"),.read_during_write_mode_mixed_ports("OLD_DATA"),
  .ram_block_type("M10K"),.intended_device_family("Cyclone V"),.power_up_uninitialized("TRUE")
 ) ram(.clock0(clk),.clocken0(1'b1),.address_a(addr),.data_a(wd),.wren_a(|be),.rden_a(1'b0),.q_a(),
  .address_b(addr),.data_b(32'b0),.wren_b(1'b0),.rden_b(rd),.q_b(q),
  .byteena_a(be),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
`endif
endmodule
