// SPDX-License-Identifier: GPL-3.0-only
// Registered asynchronous SRAM interface. Never acknowledge an unverified write.
// AS6C2016-55BIN: 55ns access, 45ns WE low. 49.21875MHz sys clock.
module packbang_pocket_wram(
 input wire clk_sys, reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,lds_n,read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,ready,
 output reg [15:0] cpu_read_data=0,
 output reg initialized=0,
 output wire [16:0] sram_a,
 inout wire [15:0] sram_dq,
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
 assign sram_dq=drive_out?data_latched:16'hzzzz;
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
   READ_SAMPLE:begin first_sample<=sram_dq;state<=READ_CHECK;end
   READ_CHECK:begin
    // Two consecutive settled samples: reject transient input capture.
    if(first_sample==sram_dq && (!writing||write_matches))begin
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
