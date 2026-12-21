// SPDX-License-Identifier: GPL-3.0-only
// EXPRO02 Pocket P002 controls/DIP boundary.
// B96 emu.sv is the game-side input oracle. Pocket pad report bit order is
// documented in reference/APF_QIX_P036/apf_top.v's core_top interface;
// see metadata/controls/README.md for provenance and bundled CDC constraints.
module expro02_pocket_controls (
  input logic clk, host_clk, reset,
  input logic session_reset, game_active,
  input logic [3:0] board_mode,
  input logic [31:0] cont1_key, cont2_key,
  input logic dip1_wr, dip2_wr,
  input logic [15:0] dip1_data, dip2_data,
  output logic [15:0] dsw1, dsw2, system_in,
  output logic pause,
  output logic [15:0] dip_current
);
  // APF reports 1=built-in, 2/3=external digital controller.
  // Built-in is only valid in controller slot 1. Suppress stale disconnected
  // and non-pad reports even if their lower bits happen to be nonzero.
  function automatic [15:0] normalize (input [31:0] key, input builtin_ok);
    begin
      case (key[31:28])
        4'h1: normalize = builtin_ok ? key[15:0] : 16'h0000;
        4'h2, 4'h3: normalize = key[15:0];
        default: normalize = 16'h0000;
      endcase
    end
  endfunction
  wire [31:0] keys_src={normalize(cont2_key,1'b0),normalize(cont1_key,1'b1)};
  wire [31:0] keys;
  expro02_pocket_controls_mailbox pad_mail (
    .src_clk(host_clk),.dst_clk(clk),.reset(reset),.src_data(keys_src),.dst_data(keys));
  logic [7:0] dip_swa, dip_swb;
  assign dip_current={dip_swb,dip_swa};
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin dip_swa<=8'hff; dip_swb<=8'hff; end
    else begin
      if(dip1_wr) dip_swa<=dip1_data[7:0];
      if(dip2_wr) dip_swb<=dip2_data[7:0];
    end
  end

  wire mode_valid = board_mode<=4'd8;
  wire three_button_mode = (board_mode==4'd7)||(board_mode==4'd8);
  wire enabled = game_active&&!session_reset&&!reset&&mode_valid;
  wire [15:0] p1=enabled?keys[15:0]:16'b0;
  wire [15:0] p2=enabled?keys[31:16]:16'b0;
  // Local direction vector matches the B96 MiSTer oracle: [3]=Up, [2]=Down,
  // [1]=Left, [0]=Right. Neutralize opposites, and preserve the same
  // four-way diagonal tie-break/previous-switch behavior as B96.
  function automatic [3:0] joy_clean(input [3:0] d);
    joy_clean = {((d[3:2] == 2'b11) ? 2'b00 : d[3:2]),
                 ((d[1:0] == 2'b11) ? 2'b00 : d[1:0])};
  endfunction
  function automatic [3:0] joy_four(input [3:0] d, previous, selected);
    reg [3:0] choice;
    begin
      choice = d;
      if (d == previous) choice = selected & d;
      else if ((|d[3:2]) && (|d[1:0])) begin
        choice = d & ~previous;
        if ((|choice[3:2]) && (|choice[1:0]))
          choice[3:2] = 2'b00;
      end
      joy_four = choice;
    end
  endfunction
  wire [3:0] p1_clean=joy_clean({p1[0],p1[1],p1[2],p1[3]});
  wire [3:0] p2_clean=joy_clean({p2[0],p2[1],p2[2],p2[3]});
  logic [3:0] p1_prev,p2_prev,p1_selected,p2_selected;
  wire [3:0] p1_four=joy_four(p1_clean,p1_prev,p1_selected);
  wire [3:0] p2_four=joy_four(p2_clean,p2_prev,p2_selected);
  always_ff @(posedge clk or posedge reset) begin
    if(reset) begin
      p1_prev<=0; p2_prev<=0; p1_selected<=0; p2_selected<=0;
    end else if(!enabled) begin
      p1_prev<=0; p2_prev<=0; p1_selected<=0; p2_selected<=0;
    end else begin
      p1_prev<=p1_clean; p2_prev<=p2_clean;
      p1_selected<=p1_four; p2_selected<=p2_four;
    end
  end
  wire [3:0] p1_dir=three_button_mode?p1_clean:p1_four;
  wire [3:0] p2_dir=three_button_mode?p2_clean:p2_four;
  // Active-low game port bits [8:11]=U,D,L,R; [12:14]=Shot1,Shot2,Shot3.
  wire [7:0] hi1=~{1'b0,(three_button_mode&&p1[6]),p1[5],p1[4],
                   p1_dir[0],p1_dir[1],p1_dir[2],p1_dir[3]};
  wire [7:0] hi2=~{1'b0,(three_button_mode&&p2[6]),p2[5],p2[4],
                   p2_dir[0],p2_dir[1],p2_dir[2],p2_dir[3]};
  assign dsw1={hi1,dip_swa};
  assign dsw2={hi2,dip_swb};
  // System [8:11]=Start1,Start2,Coin1,Coin2; bit13=Tilt, bit14=Service.
  // Modes 7/8 implement the MAME SYSTEM_NO_TILT variant; leave both unused
  // cabinet inputs inactive as B96 does. L=tilt, R=service.
  assign system_in=~{1'b0,(!three_button_mode&&p1[9]),(!three_button_mode&&p1[8]),1'b0,
                      p2[14],p1[14],p2[15],p1[15],8'h00};
  // Fixed Pocket mapping: Y pause for all boards, X third button modes 7/8.
  // Sample the actual (ungated) pad level even while game inactive so a Y
  // already held at load completion cannot unexpectedly toggle pause.
  logic pause_prev;
  wire raw_pause=keys[7]||keys[23];
  always_ff @(posedge clk or posedge reset) begin
    if(reset) begin pause<=0; pause_prev<=0; end
    else begin
      pause_prev<=raw_pause;
      if(!enabled) pause<=0;
      else if(raw_pause&&!pause_prev) pause<=~pause;
    end
  end
endmodule

// Bundled-data, four-phase CDC with independently synchronized reset release.
// Payload held until destination has acknowledged, and destination captures
// only after three extra cycles following the synchronized offer. The user
// project Qix's tested coherent-pad CDC provided the protocol pattern; this
// implementation is local to EXPRO02 and requires a bundled-path SDC bound.
module expro02_pocket_controls_mailbox (
  input logic src_clk,dst_clk,reset,
  input logic [31:0] src_data,
  output logic [31:0] dst_data
);
  logic [31:0] payload;
  logic offer,ack;
  (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [1:0] src_release,dst_release;
  (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [1:0] ack_sync,offer_sync;
  logic [1:0] settle;
  always_ff @(posedge src_clk or posedge reset)
    if(reset) src_release<=0; else src_release<={src_release[0],1'b1};
  always_ff @(posedge dst_clk or posedge reset)
    if(reset) dst_release<=0; else dst_release<={dst_release[0],1'b1};
  // The raw reset asynchronously asserts only the local release chains.
  // Functional state still clears asynchronously, from the qualified local
  // signal, and can deassert only after two edges of its own clock.
  wire src_reset=!src_release[1],dst_reset=!dst_release[1];
  always_ff @(posedge src_clk or posedge src_reset) begin
    if(src_reset) begin payload<=0;offer<=0;ack_sync<=0;end
    else begin
      ack_sync<={ack_sync[0],ack};
      if(offer&&ack_sync[1]) offer<=0;
      else if(!offer&&!ack_sync[1]) begin payload<=src_data;offer<=1;end
    end
  end
  always_ff @(posedge dst_clk or posedge dst_reset) begin
    if(dst_reset) begin dst_data<=0;ack<=0;offer_sync<=0;settle<=0;end
    else begin
      offer_sync<={offer_sync[0],offer};
      if(!offer_sync[1]) begin ack<=0;settle<=0;end
      else if(!ack) begin
        if(settle==2) begin dst_data<=payload;ack<=1;end
        else settle<=settle+1'b1;
      end
    end
  end
endmodule
