// SPDX-License-Identifier: GPL-3.0-only
// BW-002 P1, P2 and SYSTEM port bus, verified against MAME 0.289 INPUT_PORTS_START(berlwall).
// Original active-low bits 8..15: U,D,L,R,B1,B2,B3,unused.
// SYSTEM 8..15: Start1,Start2,Coin1,Coin2,ServiceDip,Tilt,Service1,unused.
// Coin inputs use MAME PORT_IMPULSE(2) two-frame duration, with real frame tick.
// This is a game-input consumer; future MiSTer OSD must route actual controls to it.
module berlinwall_inputs(
 input wire clk_sys,reset,frame_tick,pause_quiescent,
 input wire [6:0] p1_pressed,p2_pressed, // bit0 U, 1 D, 2 L, 3 R, 4 Dig, 5 Fill, 6 Mystery
 input wire start1,start2,coin1,coin2,service_dip,tilt,service1,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,lds_n,read_n,
 output wire selected,
 output wire [15:0] cpu_read_data,
 output wire [7:0] p1_port_hi,p2_port_hi,sys_port_hi,
 output wire coin_impulse1,coin_impulse2
);
 reg prev_coin1=0,prev_coin2=0;
 // Capture an asynchronous raw rising edge until the next arcade frame
 // update. Load two FULL frame intervals rather than dropping the partial
 // interval at the first tick. Coin1 and coin2 are independent.
 reg pending_coin1=0,pending_coin2=0;
 reg[1:0]coin1_frames=0,coin2_frames=0;
 always @(posedge clk_sys)begin
   if(reset)begin
      coin1_frames<=0;coin2_frames<=0;
      prev_coin1<=0;prev_coin2<=0;
      pending_coin1<=0;pending_coin2<=0;
   end else begin
      prev_coin1<=coin1;
      prev_coin2<=coin2;
      // Always track raw levels, but don't queue new edges or consume pending
      // impulses while the CPU is quiescent. Existing bursts resume intact.
      if(!pause_quiescent)begin
      if(frame_tick)begin
         pending_coin1<=0;
         pending_coin2<=0;
         if(pending_coin1 || (coin1 && !prev_coin1))coin1_frames<=2;
         else if(coin1_frames!=0)coin1_frames<=coin1_frames-1'b1;
         if(pending_coin2 || (coin2 && !prev_coin2))coin2_frames<=2;
         else if(coin2_frames!=0)coin2_frames<=coin2_frames-1'b1;
      end else begin
         if(coin1 && !prev_coin1)pending_coin1<=1;
         if(coin2 && !prev_coin2)pending_coin2<=1;
      end
      end
   end
 end
 assign coin_impulse1=(coin1_frames!=0);
 assign coin_impulse2=(coin2_frames!=0);
 assign p1_port_hi=~{1'b0,p1_pressed};
 assign p2_port_hi=~{1'b0,p2_pressed};
 assign sys_port_hi=~{1'b0,service1,tilt,service_dip,coin_impulse2,coin_impulse1,start2,start1};
 wire bus_cycle=!as_n && (!uds_n||!lds_n) && read_n;
 wire p1_sel=bus_cycle && cpu_byte_addr==24'h680000;
 wire p2_sel=bus_cycle && cpu_byte_addr==24'h680002;
 wire sys_sel=bus_cycle && cpu_byte_addr==24'h680004;
 assign selected=p1_sel||p2_sel||sys_sel;
 assign cpu_read_data={p1_sel?p1_port_hi:(p2_sel?p2_port_hi:sys_port_hi),8'h00}; // MAME undeclared low-byte bits default 0
endmodule
