// Isolated P001 Water Match candidate, not yet connected to the integrated board.
// B24 source/Arcade-SEGASYS1.sv Water Match branch, exact active-low equations.
// Only the retained known wmatch profile 0E 00 00 00 is qualified.
// Pocket mapping follows retained Water Match MRA: P1 D-pad left stick,
// A/B/X/Y right stick right/left/down/up, R dive, L Start1, Start Start2,
// Select coin1. P2 D-pad duplicates B24 right-stick override, Start=Start2,
// L=Start1, Select=coin2. R is not pause in this game; host menu pause is.
// The B24 logical vectors are available for later independent tests.
module pocket_water_match_b24_ports(
 input wire [15:0] joy1,joy2,
 input wire key_start1,key_start2,key_coin1,key_coin2,
 output wire [7:0] inp0,inp1,inp2
);
 wire m_lup=joy1[3],m_ldown=joy1[2],m_lleft=joy1[1],m_lright=joy1[0];
 wire m_rup=joy1[7]|joy2[3],m_rdown=joy1[6]|joy2[2];
 wire m_rleft=joy1[5]|joy2[1],m_rright=joy1[4]|joy2[0];
 wire m_trig=joy1[8];
 wire m_start1=joy1[9]|joy2[10]|key_start1;
 wire m_start2=joy1[10]|joy2[9]|key_start2;
 wire m_coin1=joy1[11]|key_coin1,m_coin2=joy2[11]|key_coin2;
 assign inp0=~{m_lleft,m_lright,m_lup,m_ldown,m_rleft,m_rright,m_rup,m_rdown};
 assign inp1=inp0;
 assign inp2=~{m_trig,m_trig,m_start2,m_start1,2'b00,m_coin2,m_coin1};
endmodule

module pocket_apf_water_match_candidate(
 input wire host_clk,sys_clk,reset,session_ready,
 input wire [31:0] sysmode,pad1_key,pad2_key,
 input wire pad_timeout,in_menu,pause_when_menu,
 output wire water_match_supported,pause_game,pad_snapshot_valid,
 output wire [15:0] joy1,joy2,
 output reg [7:0] inp0,inp1,inp2
);
 assign water_match_supported=(sysmode==32'h0000000e);
 wire eligible=session_ready&&water_match_supported&&!reset;
 function automatic [11:0] p1_decode(input [31:0] p);
 begin
   p1_decode=0;
   if(p[31:28]>=4'd1&&p[31:28]<=4'd3)begin
      p1_decode[3:0]={p[0],p[1],p[2],p[3]};
      p1_decode[7:4]={p[7],p[6],p[5],p[4]};
      p1_decode[8]=p[9]; // R = Dive, NOT pause
      p1_decode[9]=p[8]; // L = start1 (retained MRA)
      p1_decode[10]=p[15]; // Start = start2
      p1_decode[11]=p[14];
   end
 end endfunction
 function automatic [11:0] p2_decode(input [31:0] p);
 begin
   p2_decode=0;
   if(p[31:28]>=4'd1&&p[31:28]<=4'd3)begin
      p2_decode[3:0]={p[0],p[1],p[2],p[3]};
      p2_decode[9]=p[15];p2_decode[10]=p[8];p2_decode[11]=p[14];
   end
 end endfunction
 wire [11:0] h1=p1_decode(pad1_key),h2=p2_decode(pad2_key);
 wire [31:0] payload={6'b0,pad_timeout,in_menu,h2,h1};
 wire [15:0] dst_hi,dst_lo;
 wire src_accept,dst_valid;
 // Continuously snapshot full PAD pair and menu/timeout atomically.
 // A report is sampled only on mailbox acceptance as in existing common mapper;
 // physical CDC constraints and host minimum hold time remain to qualify.
 pocket_stereo_mailbox pads(
 .src_clk(host_clk),.dst_clk(sys_clk),.reset(reset),.src_valid(1'b1),.src_ready(src_accept),
 .src_left(payload[31:16]),.src_right(payload[15:0]),.dst_valid(dst_valid),.dst_ready(1'b1),
 .dst_left(dst_hi),.dst_right(dst_lo));
 reg [31:0] snapshot;
 reg got_snapshot,armed;
 always @(posedge sys_clk or posedge reset)begin
   if(reset)begin snapshot<=0;got_snapshot<=0;armed<=0;end
   else begin
     if(dst_valid) snapshot<={dst_hi,dst_lo};
     if(!eligible)begin got_snapshot<=0;armed<=0;end
     else if(dst_valid)begin
       got_snapshot<=1;
       if(dst_hi[9]||dst_hi[8])armed<=0; // timeout/menu are bits25/24
       // Require fresh neutral after load/timeout/menu to avoid stale coin,
       // start, dive or movement. No additional reset history in game inputs.
       else if({dst_hi[7:0],dst_lo}==24'b0)armed<=1;
     end
   end
 end
 wire active=eligible&&got_snapshot&&armed&&!snapshot[25]&&!snapshot[24];
 assign pad_snapshot_valid=eligible&&got_snapshot;
 assign joy1=active?{4'b0,snapshot[11:0]}:16'd0;
 assign joy2=active?{4'b0,snapshot[23:12]}:16'd0;
 assign pause_game=eligible&&got_snapshot&&snapshot[24]&&pause_when_menu;
 wire [7:0] raw0,raw1,raw2;
 pocket_water_match_b24_ports raw(joy1,joy2,1'b0,1'b0,1'b0,1'b0,raw0,raw1,raw2);
 always @(posedge sys_clk or posedge reset)begin
   if(reset)begin inp0<=8'hff;inp1<=8'hff;inp2<=8'hff;end
   else if(!eligible)begin inp0<=8'hff;inp1<=8'hff;inp2<=8'hff;end
   else begin inp0<=raw0;inp1<=raw1;inp2<=raw2;end
 end
endmodule

