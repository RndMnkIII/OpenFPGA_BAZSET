// Exact previously tested Model 2 Pocket audio donor modules; no change.
module pocket_model2_audio_mailbox(input wire src_clk,dst_clk,reset,input wire [31:0] src_data,output reg [31:0] dst_data);
 reg dst_epoch_ready,src_epoch_ready;
 reg [31:0] held;reg req,ack,settle;
 (* async_reg="true" *) reg [1:0] req_sync,ack_sync,sr,dr,ready_sync,src_ready_sync;
 always @(posedge src_clk or posedge reset)if(reset)sr<=3;else sr<={sr[0],1'b0};
 always @(posedge dst_clk or posedge reset)if(reset)dr<=3;else dr<={dr[0],1'b0};
 always @(posedge dst_clk or posedge dr[1])if(dr[1])dst_epoch_ready<=0;else dst_epoch_ready<=1;
 always @(posedge src_clk or posedge sr[1])if(sr[1])src_epoch_ready<=0;else src_epoch_ready<=1;
 always @(posedge src_clk)if(sr[1])begin req<=0;held<=0;ack_sync<=0;ready_sync<=0;end
 else begin
 ack_sync<={ack_sync[0],ack};
 ready_sync<={ready_sync[0],dst_epoch_ready};
 if(ready_sync[1]&&req==ack_sync[1])begin held<=src_data;req<=!req;end
 end
 always @(posedge dst_clk)if(dr[1])begin req_sync<=0;ack<=0;settle<=0;dst_data<=0;src_ready_sync<=0;end
 else begin
 req_sync<={req_sync[0],req};
 src_ready_sync<={src_ready_sync[0],src_epoch_ready};
 if(!src_ready_sync[1]||req_sync[1]==ack)settle<=0;
 else if(!settle)settle<=1;
 else begin dst_data<=held;ack<=req_sync[1];settle<=0;end
 end
endmodule
module pocket_model2_i2s(input wire mclk,reset,input wire signed [15:0] pcm_l,pcm_r,output reg lrck,output reg dac);
 reg [7:0] count;
 reg [31:0] sample;
 wire [4:0] bitnum=count[6:2];
 // 12.288MHz MCLK, 48k stereo, 32-bit slots, 16-bit signed PCM
 // MSB after the 1-bit I2S delay, no mono mixing or gain alteration.
 always @(negedge mclk or posedge reset)if(reset)begin count<=0;sample<=0;lrck<=1;dac<=0;end
 else begin
 count<=count+1'b1;
 if(count[1:0]==2'b11)begin
 lrck<=count[7];
 if(count==8'd3)sample<={pcm_l,pcm_r};
 if(bitnum>=1&&bitnum<=16)dac<=count[7]?sample[16-bitnum]:sample[32-bitnum];
 else dac<=0;
 end
 end
endmodule
