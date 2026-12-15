// GP2 MAME INPUT_PORTS_START(galpani2) four 16-bit read-only CPU registers.
// 780000 DSW1_P1, 780002 DSW2_P2, 780004 SPECIAL, 780006 SERVICE.
// PRIVATE test-only source; no artificially ACKed unknown memory/peripherals.
module gp2_mame_main_input_regs #(
 parameter BAD_SWAP_SPECIAL_SERVICE=0
)(
 input wire clk48,reset,active,game_ready,ioctl_download,
 input wire[23:1]main_addr,input wire[23:0]main_cs,
 input wire main_as_n,main_rw_n,main_uds_n,main_lds_n,
 input wire[2:0]main_fc,
 input wire[7:0]dsw1,dsw2,
 input wire[1:0]dir_up,dir_down,dir_left,dir_right,
 input wire[1:0]button1,button2,button3,start,coin,
 input wire service1,service2,tilt,
 output reg[15:0]main_rdata,
 output reg main_dtack_n
);
wire enabled=active&&game_ready&&!reset&&!ioctl_download;
wire valid_addr=main_cs[16]&&main_addr>=23'h3c0000&&main_addr<=23'h3c0003;
wire selected=enabled&&!main_as_n&&main_rw_n&&main_fc!=3'b111&&
 (!main_uds_n||!main_lds_n)&&valid_addr;
reg served=0;
wire[15:0]port0={~coin[0],~start[0],~button2[0],~button1[0],
 ~dir_right[0],~dir_left[0],~dir_down[0],~dir_up[0],dsw1};
wire[15:0]port1={~coin[1],~start[1],~button2[1],~button1[1],
 ~dir_right[1],~dir_left[1],~dir_down[1],~dir_up[1],dsw2};
wire[15:0]port2={5'b11111,~button3[0],2'b11,8'hff};
wire[15:0]port3={~service1,~tilt,~service2,2'b11,~button3[1],2'b11,8'hff};
reg[15:0]new_data;
always @*begin
 case(main_addr[2:1])
  0:new_data=port0;
  1:new_data=port1;
  2:new_data=BAD_SWAP_SPECIAL_SERVICE?port3:port2;
  3:new_data=BAD_SWAP_SPECIAL_SERVICE?port2:port3;
 endcase
end
always @(posedge clk48)begin
 if(!enabled)begin served<=0;main_dtack_n<=1;main_rdata<=16'hffff;end
 else if(main_as_n)begin served<=0;main_dtack_n<=1;end
 else if(selected&&!served)begin
  served<=1;main_dtack_n<=0;main_rdata<=new_data;
 end
end
endmodule
