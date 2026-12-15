// M228 SOURCE-ONLY GP2 post-LAST CHECK accepted CPU bus trace.
// Observe, never alter ACK, timing, ROM bytes, state machine or MCU replies.
module gp2_lastcheck_trace_probe_u1845 (
 input wire clk, reset, active,
 input wire main_as_n, main_ack_n, main_rw_n,
 input wire [2:0] main_fc, input wire [23:1] main_addr,
 input wire [15:0] main_rdata, main_wdata,
 input wire sub_as_n, sub_ack_n, sub_rw_n,
 input wire [2:0] sub_fc, input wire [23:1] sub_addr,
 input wire [15:0] sub_rdata, sub_wdata,
 input wire nmi2_trigger, input wire [7:0] nmi2_trigger_byte,
 input wire sub_queue_done, mcu_job_done,
 output reg [23:0] main_fetch_addr, sub_fetch_addr,
 output reg [23:0] main_data_addr, sub_data_addr,
 output reg [15:0] main_data_value, sub_data_value,
 output reg main_data_write, sub_data_write,
 output reg [15:0] main_fetch_count, sub_fetch_count,
 output reg [15:0] main_data_count, sub_data_count,
 output reg [7:0] nmi2_count, queue_done_count, mcu_done_count,
 output reg [7:0] last_nmi2_byte, sub_watchdog_count
);
 reg main_captured,sub_captured;
 reg prev_nmi2,prev_queue_done,prev_mcu_done;
 wire main_accept = active && !main_as_n && !main_ack_n && !main_captured;
 wire sub_accept = active && !sub_as_n && !sub_ack_n && !sub_captured;
 wire main_if = main_fc==3'b010 || main_fc==3'b110;
 wire sub_if  = sub_fc==3'b010 || sub_fc==3'b110;
 wire main_data_fc = main_fc==3'b001 || main_fc==3'b101;
 wire sub_data_fc = sub_fc==3'b001 || sub_fc==3'b101;
 always @(posedge clk) begin
   if (reset || !active) begin
     main_captured<=0;sub_captured<=0;
     main_fetch_addr<=0;sub_fetch_addr<=0;
     main_data_addr<=0;sub_data_addr<=0;
     main_data_value<=0;sub_data_value<=0;
     main_data_write<=0;sub_data_write<=0;
     main_fetch_count<=0;sub_fetch_count<=0;
     main_data_count<=0;sub_data_count<=0;
     nmi2_count<=0;queue_done_count<=0;mcu_done_count<=0;
     last_nmi2_byte<=0;sub_watchdog_count<=0;
     prev_nmi2<=0;prev_queue_done<=0;prev_mcu_done<=0;
   end else begin
     prev_nmi2<=nmi2_trigger;
     prev_queue_done<=sub_queue_done;
     prev_mcu_done<=mcu_job_done;
     if (main_as_n) main_captured<=0;
     else if (main_accept) begin
       main_captured<=1;
       if (main_rw_n && main_if) begin
         main_fetch_addr<={main_addr,1'b0};
         if (main_fetch_count!=16'hffff) main_fetch_count<=main_fetch_count+1'b1;
       end else if (main_data_fc) begin
         main_data_addr<={main_addr,1'b0};
         main_data_value<=main_rw_n?main_rdata:main_wdata;
         main_data_write<=!main_rw_n;
         if(main_data_count!=16'hffff)main_data_count<=main_data_count+1'b1;
       end
     end
     if (sub_as_n) sub_captured<=0;
     else if (sub_accept) begin
       sub_captured<=1;
       if (sub_rw_n && sub_if) begin
         sub_fetch_addr<={sub_addr,1'b0};
         if(sub_fetch_count!=16'hffff)sub_fetch_count<=sub_fetch_count+1'b1;
       end else if (sub_data_fc) begin
         sub_data_addr<={sub_addr,1'b0};
         sub_data_value<=sub_rw_n?sub_rdata:sub_wdata;
         sub_data_write<=!sub_rw_n;
         if(sub_data_count!=16'hffff)sub_data_count<=sub_data_count+1'b1;
         if({sub_addr,1'b0}==24'h700000 &&
            sub_watchdog_count!=8'hff)
           sub_watchdog_count<=sub_watchdog_count+1'b1;
       end
     end
     if(nmi2_trigger&&!prev_nmi2)begin
       last_nmi2_byte<=nmi2_trigger_byte;
       if(nmi2_count!=8'hff)nmi2_count<=nmi2_count+1'b1;
     end
     if(sub_queue_done&&!prev_queue_done&&queue_done_count!=8'hff)
       queue_done_count<=queue_done_count+1'b1;
     if(mcu_job_done&&!prev_mcu_done&&mcu_done_count!=8'hff)
       mcu_done_count<=mcu_done_count+1'b1;
   end
 end
endmodule
