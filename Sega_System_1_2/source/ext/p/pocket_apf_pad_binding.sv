// P001 isolated APF PAD -> B24 logical joystick candidate.
// APF actual key bit identities: https://www.analogue.co/developer/docs/openfpga/bus-communication
// Do not copy donor p[6]/p[15] Start/Service interchange; APF bit15 is Start.
// P001 defaults: A/B/X triggers 1/2/3; Start local player, L other player,
// Select coin for that controller, R pause. Menu/test/service are separate controls.
// B24 direction wires are identical in both screen orientations; video rotation
// is not joystick rotation. Native vertical game program expects cabinet inputs.
// Snapshot CDC: stable report states (not guaranteed to preserve arbitrary short
// pulses). Destination capture is atomic across players and menu. Physical CDC
// bundle timing/MTBF and actual dock hardware remain to be qualified.
module pocket_apf_pad_binding(
 input wire host_clk, sys_clk, reset,
 input wire session_ready,
 input wire [31:0] pad1_key,pad2_key,
 input wire pad_timeout,in_menu,
 input wire pause_when_menu,
 output wire [15:0] joy1,joy2,
 output wire pause_game,
 output wire pad_snapshot_valid
);
 function automatic [13:0] decode_pad(input [31:0] p);
   reg [13:0] j;
   begin
     j=0;
     if(p[31:28]>=4'd1&&p[31:28]<=4'd3)begin
       j[3:0]={p[0],p[1],p[2],p[3]};
       j[4]=p[4];j[5]=p[5];j[6]=p[6];
       j[9]=p[15];j[10]=p[8];j[11]=p[14];j[12]=p[9];
     end
     decode_pad=j;
   end
 endfunction
 wire [13:0] h1=pad_timeout?14'd0:decode_pad(pad1_key);
 wire [13:0] h2=pad_timeout?14'd0:decode_pad(pad2_key);
 wire [31:0] payload={2'b00,pad_timeout,in_menu,h2,h1};
 wire [15:0] dst_hi,dst_lo;
 wire src_accept,dst_valid;
 pocket_stereo_mailbox pads(
   .src_clk(host_clk),.dst_clk(sys_clk),.reset(reset),
   .src_valid(1'b1),.src_ready(src_accept),
   .src_left(payload[31:16]),.src_right(payload[15:0]),
   .dst_valid(dst_valid),.dst_ready(1'b1),.dst_left(dst_hi),.dst_right(dst_lo));
 reg [31:0] snapshot;
 reg got_snapshot;
 always @(posedge sys_clk or posedge reset)begin
   if(reset)begin snapshot<=0;got_snapshot<=0;end
   else if(dst_valid)begin snapshot<={dst_hi,dst_lo};got_snapshot<=1;end
 end
 assign pad_snapshot_valid=got_snapshot&&!reset;
 wire menu=snapshot[28];
 wire timeout=snapshot[29];
 wire good=session_ready&&pad_snapshot_valid&&!timeout;
 wire r_pressed=snapshot[12]||snapshot[26];
 wire active=good&&!menu;
 assign joy1=active?{2'b00,snapshot[13:0]}:16'd0;
 assign joy2=active?{2'b00,snapshot[27:14]}:16'd0;
 reg pause_toggle,armed;
 // Disarm on load/reset or menu entry. Re-arm only after seeing R released
 // in an active game. Thus held R during loading/menu cannot create a toggle.
 always @(posedge sys_clk or posedge reset)begin
   if(reset)begin armed<=0;pause_toggle<=0;end
   else if(!session_ready)begin armed<=0;pause_toggle<=0;end
   else if(!active)armed<=0;
   else if(!r_pressed)armed<=1;
   else if(armed)begin armed<=0;pause_toggle<=~pause_toggle;end
 end
 assign pause_game=session_ready&&!reset&&(pause_toggle||(pad_snapshot_valid&&menu&&pause_when_menu));
endmodule
