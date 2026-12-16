// SPDX-License-Identifier: GPL-3.0-or-later
// CPU-visible DECO32 gun board input ports; inputs below use active-high host controls.
module deco32_inputs(
 input wire vblank,
 input wire p1_fire,p1_reload,p1_start,p2_fire,p2_reload,p2_start,
 input wire coin1,coin2,service_coin,test_mode,
 input wire [15:0] dip_switch,
 output wire [15:0] port_a,port_b,port_c,
 output wire [31:0] in2
);
 assign port_a={~p2_start,1'b1,~p2_reload,~p2_fire,4'hf,~p1_start,1'b1,~p1_reload,~p1_fire,4'hf};
 assign port_b={12'b0,vblank,~service_coin,~coin2,~coin1};
 assign port_c=dip_switch;
 assign in2={24'b0,5'b11111,~test_mode,1'b1,~vblank};
endmodule
