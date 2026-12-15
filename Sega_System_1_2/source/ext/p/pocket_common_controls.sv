// P001 candidate: B24 common digital keyboard/controller-to-raw-port mapping.
// Host Pocket/APF button decoding and CDC are deliberately outside this seam.
// sysmode[7:0] is B24 SYSMODE[0], sysmode[15:8] is SYSMODE[1].
// B24 ORs both joysticks and mirrors the result onto INP0/INP1.
// Do not silently use the common mapping for special control profiles.
module pocket_common_controls (
 input wire clk, reset, session_ready,
 input wire [31:0] sysmode,
 input wire [15:0] joy1, joy2, // B24 logical vectors; not native APF bits
 input wire key_start1,key_start2,key_coin1,key_coin2,
 input wire key_service,key_test,osd_service,osd_test,
 output wire common_supported,
 output reg [7:0] inp0,inp1,inp2
);
 wire special_mode=sysmode[3]||sysmode[5]||
                   sysmode[15:8]==8'd3|| // Shooting Master
                   sysmode[15:8]==8'd4|| // Dakkochan House
                   sysmode[15:8]==8'd5|| // Water Match
                   sysmode[15:8]==8'd6;  // Block Gal
 assign common_supported=!special_mode;
 wire [15:0] joy=joy1|joy2;
 wire [2:0] triggers={sysmode[7]?{joy[5],joy[4]}:{joy[4],joy[5]},joy[6]};
 wire start1=joy1[9]||joy2[10]||key_start1;
 wire start2=joy1[10]||joy2[9]||key_start2;
 wire coin1=joy1[11]||key_coin1;
 wire coin2=joy2[11]||key_coin2;
 wire service=key_service||osd_service;
 wire test=key_test||osd_test;
 wire [7:0] player_port=~{joy[1],joy[0],joy[3],joy[2],1'b0,triggers};
 always @(posedge clk) begin
  if(reset||!session_ready||!common_supported)begin
   inp0<=8'hff;inp1<=8'hff;inp2<=8'hff;
  end else begin
   inp0<=player_port;inp1<=player_port;
   inp2<=~{2'b00,start2,start1,service,test,coin2,coin1};
  end
 end
endmodule
