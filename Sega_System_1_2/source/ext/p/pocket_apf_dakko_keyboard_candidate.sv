// Isolated Dakkochan House APF keyboard + B24 row mux candidate.
// Exact retained ROM profile: mode 01 04 01 5F (little order 5F010401).
// APF PAD3 type4 keyboard: six unordered USB HID usages; modifier bits [15:0].
// Mux equations source: source/Arcade-SEGASYS1.sv B24.
// A physical dock keyboard is required; no guessed handheld mahjong chord UI.
module pocket_dakko_usb_decode(
 input wire [31:0] pad3_key,pad3_joy,
 input wire [15:0] pad3_trig,
 output wire keyboard_good,
 output wire [27:0] keys
);
 // Logical matrix bits (KEY0 through KEY5, KEY6 always empty):
 //  [4:0] A,B,C,D,RAlt  [8:5] E,F,G,H  [12:9] I,J,K,L
 //  [17:13] M,N,Space,LAlt,Y  [19:18] Start,Bet
 //  [22:20] LCtrl,LShift,Z   [27:23] coin1,coin2,test,service,reset.
 function automatic [27:0] usage(input [7:0] u);
 begin
   usage=0;
   case(u)
    8'h04:usage[0]=1;8'h05:usage[1]=1;8'h06:usage[2]=1;8'h07:usage[3]=1;
    8'h08:usage[5]=1;8'h09:usage[6]=1;8'h0a:usage[7]=1;8'h0b:usage[8]=1;
    8'h0c:usage[9]=1;8'h0d:usage[10]=1;8'h0e:usage[11]=1;8'h0f:usage[12]=1;
    8'h10:usage[13]=1;8'h11:usage[14]=1;8'h2c:usage[15]=1;
    8'h1c:usage[17]=1;
    8'h1e,8'h1f:usage[18]=1;8'h20:usage[19]=1;8'h1d:usage[22]=1;
    8'h22:usage[23]=1;8'h23:usage[24]=1;8'h3b:usage[25]=1;
    8'h26:usage[26]=1;8'h3c:usage[27]=1;
    default:usage=0;
   endcase
 end endfunction
 function automatic invalid_usage(input [7:0] u);
 begin invalid_usage=(u>=8'h01&&u<=8'h03);end endfunction
 wire [47:0] held_usages={pad3_joy,pad3_trig};
 wire [27:0] modifiers=(pad3_key[6]?28'h0000010:28'd0)|
                       (pad3_key[2]?28'h0010000:28'd0)|
                       (pad3_key[0]?28'h0100000:28'd0)|
                       (pad3_key[1]?28'h0200000:28'd0);
 assign keyboard_good=(pad3_key[31:28]==4'd4)&&
    !(invalid_usage(held_usages[7:0]) || invalid_usage(held_usages[15:8]) ||
      invalid_usage(held_usages[23:16]) || invalid_usage(held_usages[31:24]) ||
      invalid_usage(held_usages[39:32]) || invalid_usage(held_usages[47:40]));
 assign keys=keyboard_good?(modifiers|
   usage(held_usages[7:0]) | usage(held_usages[15:8]) |
   usage(held_usages[23:16]) | usage(held_usages[31:24]) |
   usage(held_usages[39:32]) | usage(held_usages[47:40])):28'd0;
endmodule

module pocket_apf_dakko_keyboard_candidate(
 input wire host_clk,sys_clk,reset,session_ready,
 input wire [31:0] sysmode,pad1_key,pad2_key,pad3_key,pad3_joy,
 input wire [15:0] pad3_trig,
 input wire pad_timeout,in_menu,pause_when_menu,mux_clock,
 input wire osd_service,osd_test,
 output wire dakko_supported,pause_game,soft_reset_game,keyboard_ready,pad_snapshot_valid,
 output reg [7:0] inp0,inp1,inp2
);
 assign dakko_supported=(sysmode==32'h5f010401);
 wire eligible=(session_ready&&dakko_supported&&!reset);
 // Shared mailbox flush on every session change, not simply mask a stale
 // destination snapshot. Asynchronous assertion and local release in
 // pocket_stereo_mailbox. Physical bundled-data STA is a separate gate.
 wire epoch_reset=reset||!eligible;
 wire keyboard_good;
 wire [27:0] keyboard_keys;
 pocket_dakko_usb_decode kbd(pad3_key,pad3_joy,pad3_trig,keyboard_good,keyboard_keys);
 wire p1_good=(pad1_key[31:28]>=1&&pad1_key[31:28]<=3);
 wire p2_good=(pad2_key[31:28]>=1&&pad2_key[31:28]<=3);
 wire pad_start=(p1_good&&(pad1_key[15]||pad1_key[8])) ||
                (p2_good&&(pad2_key[15]||pad2_key[8]));
 wire pad_coin1=p1_good&&pad1_key[14],pad_coin2=p2_good&&pad2_key[14];
 // B24 joy1[8] duplicated system trigger; use P1 R (as Water Match).
 // This is not a substitute for actual mahjong keys. Pause via menu.
 wire pad_trigger=p1_good&&pad1_key[9];
 wire [27:0] allkeys=keyboard_keys |
             (pad_start?28'h0040000:28'd0) |
             (pad_coin1?28'h0800000:28'd0) |
             (pad_coin2?28'h1000000:28'd0);
 // All keyboard and pad logical levels sampled atomically. Physical reports
 // must hold across mailbox acceptance; no guarantee of arbitrary short pulses.
 wire [31:0] payload={keyboard_good,pad_timeout,in_menu,pad_trigger,allkeys};
 wire [15:0] hi,lo;wire accepted,valid;
 pocket_stereo_mailbox mailbox(.src_clk(host_clk),.dst_clk(sys_clk),.reset(epoch_reset),
 .src_valid(1'b1),.src_ready(accepted),.src_left(payload[31:16]),.src_right(payload[15:0]),
 .dst_valid(valid),.dst_ready(1'b1),.dst_left(hi),.dst_right(lo));
 reg [31:0] snapshot;
 reg got_snapshot,armed;
 always @(posedge sys_clk or posedge epoch_reset) begin
   if(epoch_reset)begin snapshot<=0;got_snapshot<=0;armed<=0;end
   else if(valid)begin
     snapshot<={hi,lo};got_snapshot<=1;
     // Invalid keyboard/disconnect/rollover/menu/timeout disarm all active
     // controls. A fresh valid neutral combined report re-arms after each.
     if(!hi[15]||hi[14]||hi[13])armed<=0;
     else if({hi[12:0],lo}==29'd0)armed<=1;
   end
 end
 wire active=eligible&&got_snapshot&&armed&&snapshot[31]&&!snapshot[30]&&!snapshot[29];
 wire [28:0] ctl=active?snapshot[28:0]:29'd0;
 assign keyboard_ready=active;
 assign pad_snapshot_valid=eligible&&got_snapshot;
 assign pause_game=eligible&&got_snapshot&&snapshot[29]&&pause_when_menu;
 // Level as original F3 key_reset. Integrator must not feed this into
 // epoch_reset or reset the mailbox (otherwise a held F3 would re-arm).
 assign soft_reset_game=ctl[27];
 reg [2:0] row;
 reg [6:0] onehot;
 reg prev_mux;
 reg [7:0] current_keys;
 always @* begin
   case(row)
    0:current_keys={3'b0,ctl[4:0]};
    1:current_keys={4'b0,ctl[8:5]};
    2:current_keys={4'b0,ctl[12:9]};
    3:current_keys={3'b0,ctl[17:13]};
    4:current_keys={6'b0,ctl[19:18]};
    5:current_keys={5'b0,ctl[22:20]};
    default:current_keys=0;
   endcase
 end
 always @(posedge sys_clk or posedge epoch_reset)begin
   if(epoch_reset)begin
     row<=0;onehot<=1;prev_mux<=0;
     inp0<=8'hff;inp1<=8'hff;inp2<=8'hff;
   end else begin
     // Exact B24 pre-edge current row and one-hot: output advances one
     // sys cycle after detecting a rising mux_clock. Keep tracking mux
     // through menu/disconnect; never synthesize an extra scan edge.
     if(mux_clock&&!prev_mux)begin
       row<=(row==6)?3'd0:row+1'b1;
       onehot<={onehot[5:0],onehot[6]};
     end
     prev_mux<=mux_clock;
     inp0<=~current_keys;
     inp1<={1'b0,onehot};
     inp2<=~{ctl[28],ctl[28],2'b00,ctl[26]||(active&&osd_service),
                  ctl[25]||(active&&osd_test),ctl[24],ctl[23]};
   end
 end
endmodule

