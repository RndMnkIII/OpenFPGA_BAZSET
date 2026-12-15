 // Generic continuously refreshed coherent sample transport. Bundled data remains
 // stable until destination has captured it and returned acknowledgement.
module baz_pocket_coherent # (parameter integer W=32)(
 input logic src_clk,dst_clk,rst,
 input logic [W-1:0] src_data,
 output logic [W-1:0] dst_data
);
 logic tx,rx;
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] tx_sync,rx_sync;
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] sr,dr;
 logic [W-1:0] hold;
 always_ff @(posedge src_clk or posedge rst)if(rst)sr<=3;else sr<={sr[0],1'b0};
 always_ff @(posedge dst_clk or posedge rst)if(rst)dr<=3;else dr<={dr[0],1'b0};
 always_ff @(posedge src_clk or posedge sr[1])begin
  if(sr[1])begin tx<=0;rx_sync<=0;hold<=0;end
  else begin
   rx_sync<={rx_sync[0],rx};
   if(rx_sync[1]==tx)begin hold<=src_data;tx<=!tx;end
  end
 end
 always_ff @(posedge dst_clk or posedge dr[1])begin
  if(dr[1])begin tx_sync<=0;rx<=0;dst_data<=0;end
  else begin
   tx_sync<={tx_sync[0],tx};
   if(tx_sync[1]!=rx)begin dst_data<=hold;rx<=tx_sync[1];end
  end
 end
endmodule

// 12.288 MHz MCLK, 48 kHz stereo I2S at 32-bit slots.
// APF uses MCLK, LRCK and DAC data; outputs change on falling MCLK.
// Stereo pairs latched once per frame, 16 signed bits followed by zero padding.
module baz_pocket_stereo(
 input logic sys_clk,mclk,rst,
 input logic [15:0] pcm_l,pcm_r,
 output logic lrck,dac
);
 wire [31:0] pair;
 baz_pocket_coherent #(.W(32)) cdc(.src_clk(sys_clk),.dst_clk(mclk),.rst,.src_data({pcm_l,pcm_r}),.dst_data(pair));
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] audio_reset;
 always_ff @(negedge mclk or posedge rst)if(rst)audio_reset<=2'b11;else audio_reset<={audio_reset[0],1'b0};
 logic [31:0] frame;
 logic [7:0] count;
 wire [4:0] bitnum=count[6:2];
 always_ff @(negedge mclk or posedge audio_reset[1])begin
  if(audio_reset[1])begin count<=0;frame<=0;lrck<=1;dac<=0;end
  else begin
   count<=count+1'b1;
   if(count[1:0]==3)begin
    lrck<=count[7];
    if(count==3)frame<=pair;
    if(bitnum>=1&&bitnum<=16)begin
     if(count[7])dac<=frame[16-bitnum];else dac<=frame[32-bitnum];
    end else dac<=0;
   end
  end
 end
endmodule


