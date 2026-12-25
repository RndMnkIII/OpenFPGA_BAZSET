// MiSTer standard joystick direction bits 0..3 and mapped buttons 4..8.
// Board inputs are active-low except reserved coin-port bit 3, which is low.
module arcade_input_mapper(
 input wire clk,reset,
 input wire[31:0]joy1,joy2,
 input wire dip_write,input wire[7:0]dip_data,
 output wire[15:0]controls,dips,coins
);
 reg[7:0]dip;
 always @(posedge clk)
  if(reset)dip<=8'hb8;else if(dip_write)dip<=dip_data;
 assign controls={~(joy2[6]||joy1[10]),1'b1,~joy2[5],~joy2[4],~joy2[0],~joy2[1],~joy2[2],~joy2[3],
                  ~joy1[6],1'b1,~joy1[5],~joy1[4],~joy1[0],~joy1[1],~joy1[2],~joy1[3]};
 assign dips={8'h00,dip};
 assign coins={8'h00,4'hf,1'b0,~(joy1[8]||joy2[8]),~joy2[7],~joy1[7]};
endmodule
