// SPDX-License-Identifier: GPL-3.0-only
// Registered asynchronous SRAM interface. Never acknowledge an unverified write.
// AS6C2016-55BIN: 55ns access, 45ns WE low. 49.21875MHz sys clock.
module bw_pocket_external_wram(
 input wire clk_sys, reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,lds_n,read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,ready,
 output reg [15:0] cpu_read_data=0,
 output reg initialized=0,
 output wire [16:0] sram_a,
 input wire [15:0] sram_dq_in,
 output wire [15:0] sram_dq_out,
 output wire sram_dq_oe,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 localparam [3:0] IDLE=0,SETUP=1,WSTROBE=2,WHOLD=3,TURN=4,READ_WAIT=5,
                  READ_SAMPLE=6,READ_CHECK=7,RETRY=8,ACK=9,FAULT=10;
 reg [3:0] state=IDLE;
 reg [14:0] addr_latched=0,clear_ptr=0;
 reg [15:0] data_latched=0,first_sample=0;
 reg [1:0] be=0;
 reg writing=0,clearing=0;
 reg [2:0] wait_count=0,tries=0;
 // The four external qualifiers and DQ output enable are registered, not
 // decoded combinationally from a binary state. No intermediate-state pulses.
 (* preserve *) reg we_out=1,oe_out=1,ub_out=1,lb_out=1,drive_out=0;
 assign selected=!as_n&&(!uds_n||!lds_n)&&
     cpu_byte_addr>=24'h200000&&cpu_byte_addr<=24'h20fffe;
 assign ready=initialized&&selected&&(state==ACK)&&!reset;
 assign sram_a={2'b00,addr_latched};
 assign sram_dq_out=data_latched;
 assign sram_dq_oe=drive_out;
 assign sram_oe_n=oe_out;
 assign sram_we_n=we_out;
 assign sram_ub_n=ub_out;
 assign sram_lb_n=lb_out;
 wire write_matches=(!be[1]||first_sample[15:8]==data_latched[15:8])&&
                    (!be[0]||first_sample[7:0]==data_latched[7:0]);
 task finish_access;
 begin
  oe_out<=1;ub_out<=1;lb_out<=1;
  if(clearing)begin
   if(clear_ptr==15'h7fff)initialized<=1;
   else clear_ptr<=clear_ptr+1'b1;
   state<=IDLE;
  end else state<=ACK;
 end
 endtask
 always @(posedge clk_sys)begin
  if(reset)begin
   state<=IDLE;initialized<=0;clear_ptr<=0;clearing<=0;
   writing<=0;be<=0;cpu_read_data<=0;tries<=0;wait_count<=0;
   we_out<=1;oe_out<=1;ub_out<=1;lb_out<=1;drive_out<=0;
  end else case(state)
   IDLE:begin
    if(!initialized || selected)begin
     addr_latched<=!initialized?clear_ptr:cpu_byte_addr[15:1];
     data_latched<=!initialized?16'd0:cpu_write_data;
     be<=(!initialized||read_n)?2'b11:{!uds_n,!lds_n};
     writing<=!initialized||!read_n;clearing<=!initialized;
     drive_out<=!initialized||!read_n;
     ub_out<=!initialized||read_n?1'b0:uds_n;
     lb_out<=!initialized||read_n?1'b0:lds_n;
     tries<=0;state<=SETUP;
    end
   end
   SETUP:begin
    // Address/data/byte enables set at the previous edge; strobe only now.
    wait_count<=0;
    if(writing)begin we_out<=0;state<=WSTROBE;end
    else begin oe_out<=0;state<=READ_WAIT;end
   end
   WSTROBE:begin
    if(wait_count==4)begin we_out<=1;state<=WHOLD;end
    else wait_count<=wait_count+1'b1;
   end
   WHOLD:begin
    // A full cycle after WE rises before DQ release and byte-enable change.
    drive_out<=0;ub_out<=0;lb_out<=0;wait_count<=0;state<=TURN;
   end
   TURN:begin
    // Explicit bus turnaround, no FPGA and SRAM drive overlap.
    if(wait_count==1)begin oe_out<=0;wait_count<=0;state<=READ_WAIT;end
    else wait_count<=wait_count+1'b1;
   end
   READ_WAIT:begin
    if(wait_count==4)state<=READ_SAMPLE;
    else wait_count<=wait_count+1'b1;
   end
   READ_SAMPLE:begin first_sample<=sram_dq_in;state<=READ_CHECK;end
   READ_CHECK:begin
    // Two consecutive settled samples: reject transient input capture.
    if(first_sample==sram_dq_in && (!writing||write_matches))begin
     if(!writing)cpu_read_data<=first_sample;
     finish_access();
    end else begin
     oe_out<=1;ub_out<=1;lb_out<=1;
     // Fail closed on a persistent fault; never pass a corrupt word to CPU.
     if(tries==3)state<=FAULT;
     else begin tries<=tries+1'b1;wait_count<=0;state<=RETRY;end
    end
   end
   RETRY:begin
    // 2 idle cycles allow SRAM outputs to release before driving writes again.
    if(wait_count==1)begin
     ub_out<=!be[1];lb_out<=!be[0];drive_out<=writing;state<=SETUP;
    end else wait_count<=wait_count+1'b1;
   end
   ACK:if(!selected)state<=IDLE;
   FAULT:begin we_out<=1;oe_out<=1;ub_out<=1;lb_out<=1;drive_out<=0;end
   default:state<=FAULT;
  endcase
 end
endmodule

// P009: upper 16 KiB (20C000-20FFFF) on-chip, including initial SP 20DFF0.
// Local high/low byte RAMs need only 16 M10K by depth; no CPU/ROM alteration.
// Existing verified external controller serves the lower 48 KiB exclusively.
module bw_pocket_wram(
 input wire clk_sys,reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,lds_n,read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,ready,
 output wire [15:0] cpu_read_data,
 output wire initialized,
 output wire [16:0] sram_a,
 input wire [15:0] sram_dq_in,
 output wire [15:0] sram_dq_out,
 output wire sram_dq_oe,sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 wire stack_range=cpu_byte_addr[23:14]==10'h083;
 wire local_selected=stack_range&&!as_n&&(!uds_n||!lds_n);
 wire ext_selected,ext_ready,ext_initialized;
 wire [15:0] ext_data;
 bw_pocket_external_wram u_external(
  .clk_sys(clk_sys),.reset(reset),.cpu_byte_addr(cpu_byte_addr),
  .as_n(as_n||stack_range),.uds_n(uds_n),.lds_n(lds_n),.read_n(read_n),
  .cpu_write_data(cpu_write_data),.selected(ext_selected),.ready(ext_ready),
  .cpu_read_data(ext_data),.initialized(ext_initialized),
  .sram_a(sram_a),.sram_dq_in(sram_dq_in),.sram_dq_out(sram_dq_out),
  .sram_dq_oe(sram_dq_oe),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),
  .sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
 (* ramstyle = "M10K" *) reg [7:0] high[0:8191],low[0:8191];
 reg [12:0] clear_ptr=0;
 reg local_initialized=0,held=0;
 reg [7:0] q_hi=0,q_lo=0;
 wire clear_pass=!local_initialized&&!reset;
 wire [12:0] word_index=cpu_byte_addr[13:1];
 wire [12:0] write_index=clear_pass?clear_ptr:word_index;
 wire write_one=initialized&&local_selected&&!read_n&&!held&&!reset;
 assign initialized=local_initialized&&ext_initialized;
 assign selected=local_selected||ext_selected;
 assign ready=!reset&&initialized&&(local_selected?held:ext_ready);
 assign cpu_read_data=local_selected?{q_hi,q_lo}:ext_data;
 always @(posedge clk_sys) begin
  if(reset)begin clear_ptr<=0;local_initialized<=0;held<=0;end
  else if(!local_initialized)begin
   clear_ptr<=clear_ptr+1'b1;
   if(&clear_ptr)local_initialized<=1;
   held<=0;
  end else if(!initialized||!local_selected)held<=0;
  else held<=1;
  if(clear_pass||(write_one&&!uds_n))high[write_index]<=clear_pass?8'd0:cpu_write_data[15:8];
  if(clear_pass||(write_one&&!lds_n))low[write_index]<=clear_pass?8'd0:cpu_write_data[7:0];
  q_hi<=high[word_index];q_lo<=low[word_index];
 end
endmodule
