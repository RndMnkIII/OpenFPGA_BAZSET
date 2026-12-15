// Config-lifetime host-domain first-fault; no dependence on PLL or game reset.
module bw_pocket_diag_v1(
 input wire host_clk,sys_clk,pll_locked,host_error,
 input wire [7:0] host_events,sys_events,progress_events,
 input wire completion,input wire [3:0] sys_faults,
 output wire [31:0] normal,alternate);
 (* preserve, dont_merge *) reg [7:0] s_seen=0,p_seen=0,gray=0;
 reg [7:0] h_seen=0,count=0;
 (* preserve, dont_merge *) reg [3:0] f_seen=0;
 wire [7:0] next_count=count+8'd1;
 always @(posedge sys_clk)begin
  s_seen<=s_seen|sys_events;p_seen<=p_seen|progress_events;f_seen<=f_seen|sys_faults;
  if(completion)begin count<=next_count;gray<=next_count^(next_count>>1);end
 end
 (* async_reg="true", preserve, dont_merge *) reg [7:0] s1=0,s2=0,p1=0,p2=0,g1=0,g2=0;
 (* async_reg="true", preserve, dont_merge *) reg [3:0] f1=0,f2=0;
 (* async_reg="true", preserve, dont_merge *) reg [1:0] lock_q=0;
 reg ever_lock=0;reg [7:0] first_fault=0;
 always @(posedge host_clk)begin
  s1<=s_seen;s2<=s1;p1<=p_seen;p2<=p1;g1<=gray;g2<=g1;f1<=f_seen;f2<=f1;
  lock_q<={lock_q[0],pll_locked};h_seen<=h_seen|host_events|{7'd0,lock_q[1]};
  if(lock_q[1])ever_lock<=1;
  if(first_fault==0)begin
   if(ever_lock&&!lock_q[1])first_fault<=8'h02;
   else if(f2[0])first_fault<=8'h03;
   else if(host_error)first_fault<=8'h01;
   else if(f2[1])first_fault<=8'h04;
   else if(f2[2])first_fault<=8'h05;
   else if(f2[3])first_fault<=8'h06;
  end
 end
 assign normal={16'hc101,s2,h_seen};
 assign alternate=first_fault==0?{16'hc102,p2,g2}:{16'hc103,8'd0,first_fault};
endmodule
