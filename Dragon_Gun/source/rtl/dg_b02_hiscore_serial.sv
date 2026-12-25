// Dragon Gun score table with retained image in synchronous block RAM.
// Live CPU accesses remain a one-clock reply. Retained image writes are
// serialized; host restore data must remain stable until snapshot_busy falls.
module dg_b02_hiscore_serial #(parameter SERIAL_RESTORE=0)(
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
 (* ramstyle="M10K" *) reg [31:0] words[0:127];
 reg [31:0] q;
 reg [3:0] read_lanes;
 reg [319:0] initialized;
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
 always @(posedge clk)begin
  if(access||scan_read)q<=words[ram_addr];
  for(integer k=0;k<4;k++)if(ram_be[k])words[ram_addr][k*8+:8]<=ram_data[k*8+:8];
 end
 assign rdata={read_lanes[3]?q[31:24]:8'b0,read_lanes[2]?q[23:16]:8'b0,
               read_lanes[1]?q[15:8]:8'b0,read_lanes[0]?q[7:0]:8'b0};
 genvar j;
 generate for(j=0;j<80;j=j+1)begin:lanes
  always @(posedge clk)begin
   if(cold_reset||game_reset)initialized[j*4+:4]<=0;
   else if(access&&write_req&&ix==j)initialized[j*4+:4]<=initialized[j*4+:4]|mask;
  end
 end endgenerate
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
     reply<=1;read_lanes<=initialized[ix*4+:4];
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
     if(vblank&&!vd&&!ready&&(&initialized[316:0])&&signatures)begin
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

module dg_b02_retained_m10k(
 input wire clk,we,rd,input wire [6:0] addr,external_addr,
 input wire [31:0] data,output wire [31:0] q,external_q);
 `ifdef SIMULATION
 reg [31:0] mem[0:127],a_q,b_q;
 always @(posedge clk)begin
  if(we)mem[addr]<=data;
  if(rd)a_q<=mem[addr];
  b_q<=mem[external_addr];
 end
 assign q=a_q;assign external_q=b_q;
 `else
 altsyncram #(
  .operation_mode("BIDIR_DUAL_PORT"),.width_a(32),.widthad_a(7),.numwords_a(128),
  .width_b(32),.widthad_b(7),.numwords_b(128),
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
  .address_b(external_addr),.data_b(32'b0),.wren_b(1'b0),.rden_b(1'b1),.q_b(external_q),
  .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif
endmodule
