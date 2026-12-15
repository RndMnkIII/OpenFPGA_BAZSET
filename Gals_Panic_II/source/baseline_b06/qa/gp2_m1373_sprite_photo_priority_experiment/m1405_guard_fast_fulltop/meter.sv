// U1850 PRIVATE passive original MC68000 BUS ACCEPT throughput and stall rate.
// No generated DTACK, no CPU clocks/ROM/SDRAM/graphics timing modification.
// One accepted transfer per true AS-low and DTACK-low bus transaction.
// Stall count is each real 48MHz SYS tick AS=0 && DTACK=1, divided by 16.
module gp2_accepted_bus_frame_rate_u1850(
 input wire clk,reset,active,frame_start,
 input wire main_as_n,main_dtack_n,sub_as_n,sub_dtack_n,
 output reg[15:0]main_accepted_per_frame=0,
 output reg[15:0]sub_accepted_per_frame=0,
 output reg[15:0]main_wait16_per_frame=0,
 output reg[15:0]sub_wait16_per_frame=0
);
reg main_accepted=0,sub_accepted=0;
reg[15:0]main_count=0,sub_count=0;
reg[23:0]main_wait=0,sub_wait=0;
always @(posedge clk)begin
 if(reset||!active)begin
  main_accepted<=0;sub_accepted<=0;
  main_count<=0;sub_count<=0;
  main_wait<=0;sub_wait<=0;
  main_accepted_per_frame<=0;sub_accepted_per_frame<=0;
  main_wait16_per_frame<=0;sub_wait16_per_frame<=0;
 end else begin
  if(main_as_n)main_accepted<=0;
  else if(!main_dtack_n&&!main_accepted)main_accepted<=1;
  if(sub_as_n)sub_accepted<=0;
  else if(!sub_dtack_n&&!sub_accepted)sub_accepted<=1;
  if(frame_start)begin
   main_accepted_per_frame<=main_count;
   sub_accepted_per_frame<=sub_count;
   main_wait16_per_frame<=main_wait[19:4];
   sub_wait16_per_frame<=sub_wait[19:4];
   main_count<={15'd0,!main_as_n&&!main_dtack_n&&!main_accepted};
   sub_count<={15'd0,!sub_as_n&&!sub_dtack_n&&!sub_accepted};
   main_wait<={23'd0,!main_as_n&&main_dtack_n};
   sub_wait<={23'd0,!sub_as_n&&sub_dtack_n};
  end else begin
   if(!main_as_n&&!main_dtack_n&&!main_accepted&&main_count!=16'hffff)
    main_count<=main_count+1'b1;
   if(!sub_as_n&&!sub_dtack_n&&!sub_accepted&&sub_count!=16'hffff)
    sub_count<=sub_count+1'b1;
   if(!main_as_n&&main_dtack_n&&main_wait!=24'hffffff)
    main_wait<=main_wait+1'b1;
   if(!sub_as_n&&sub_dtack_n&&sub_wait!=24'hffffff)
    sub_wait<=sub_wait+1'b1;
  end
 end
end
endmodule
