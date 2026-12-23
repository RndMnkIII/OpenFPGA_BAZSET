// B02 physical host options and explicit score action seam. Independent
// 32-bit little field values, APF bridge endian convention unchanged.
// Host options feed held-bundle CDC; one-shot action uses req/ack toggle.
module chase_pocket_host_ui_b02(
 input wire host_clk,clk_sys,cold_reset_host,cold_reset_sys,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_data,
 output reg [31:0] ui_rd_data,
 input wire game_running,score_busy,score_durable_save_done,score_save_failed,
 output reg ui_save_req=0,
 output reg analog_enable_host=0,analog_gas_enable_host=0,
 output reg [2:0] music_gain_sel_host=0,sfx_gain_sel_host=0,
 output reg enhanced_stereo_opt_host=0,mode_60hz_opt_host=0,
 output reg [7:0] dip_a_host=8'hff,dip_b_host=8'hff,
 output reg ui_rejected_host=0
);
 localparam [31:0] STEER=32'h11000000,SAVE=32'h11000004,GAS=32'h11000008,
                  MUSIC=32'h1100000c,SFX=32'h11000010,STEREO=32'h11000014,
                  RATE=32'h11000018,DIPA=32'h1100001c,DIPB=32'h11000020;
 reg req=0,ack=0,pending=0,result_ok=0,result_failed=0;
 (* async_reg="true" *) reg [1:0] ack_sync=0,req_sync=0,game_sync=0,busy_sync=0;
 (* async_reg="true" *) reg [1:0] ok_sync=0,fail_sync=0,pending_sync=0;
 reg game_src=0,busy_src=0; // registered before crossing to host
 always @(posedge clk_sys)begin game_src<=!cold_reset_sys&&game_running;busy_src<=!cold_reset_sys&&score_busy;end
 wire host_action_idle=(req==ack_sync[1])&&!pending_sync[1]&&!busy_sync[1];
 always @(posedge host_clk or posedge cold_reset_host)begin
   if(cold_reset_host)begin
     analog_enable_host<=0;analog_gas_enable_host<=0;
     music_gain_sel_host<=0;sfx_gain_sel_host<=0;
     enhanced_stereo_opt_host<=0;mode_60hz_opt_host<=0;
     dip_a_host<=8'hff;dip_b_host<=8'hff;
     req<=0;ui_rejected_host<=0;
     ack_sync<=0;game_sync<=0;busy_sync<=0;ok_sync<=0;fail_sync<=0;pending_sync<=0;
   end else begin
     ack_sync<={ack_sync[0],ack};game_sync<={game_sync[0],game_src};
     busy_sync<={busy_sync[0],busy_src};ok_sync<={ok_sync[0],result_ok};
     fail_sync<={fail_sync[0],result_failed};pending_sync<={pending_sync[0],pending};
     if(bridge_wr)case(bridge_addr)
       STEER:if(bridge_data<=1)analog_enable_host<=bridge_data[0];
       GAS:if(bridge_data<=1)analog_gas_enable_host<=bridge_data[0];
       MUSIC:if(bridge_data<=4)music_gain_sel_host<=bridge_data[2:0];
       SFX:if(bridge_data<=4)sfx_gain_sel_host<=bridge_data[2:0];
       STEREO:if(bridge_data<=1)enhanced_stereo_opt_host<=bridge_data[0];
       RATE:if(bridge_data<=1)mode_60hz_opt_host<=bridge_data[0];
       DIPA:if(bridge_data<=255)dip_a_host<=bridge_data[7:0];
       DIPB:if(bridge_data<=255)dip_b_host<=bridge_data[7:0];
       SAVE:if(bridge_data==1)begin
         if(host_action_idle&&game_sync[1])begin req<=~req;ui_rejected_host<=0;end
         else ui_rejected_host<=1;
       end
       default:;
     endcase
   end
 end
 // Only result of actual score adapter commit, not req ACK, is durable.
 // If run falls before controller observes request, report failed instead
 // of permanently blocking new UI requests. If native save already owns
 // transfer, await actual commit/failure rather than infer from reset.
 always @(posedge clk_sys or posedge cold_reset_sys)begin
   if(cold_reset_sys)begin
     req_sync<=0;ack<=0;ui_save_req<=0;pending<=0;result_ok<=0;result_failed<=0;
   end else begin
     req_sync<={req_sync[0],req};ui_save_req<=0;
     if(pending)begin
       if(score_durable_save_done||score_save_failed)begin
         pending<=0;
         result_ok<=score_durable_save_done&&!score_save_failed;
         result_failed<=score_save_failed;
       end else if(!game_running&&!score_busy)begin
         pending<=0;result_ok<=0;result_failed<=1;
       end
     end
     if(req_sync[1]!=ack)begin
       ack<=req_sync[1];
       if(game_running&&!score_busy&&!pending)begin
         ui_save_req<=1;pending<=1;result_ok<=0;result_failed<=0;
       end else if(!pending)begin result_ok<=0;result_failed<=1;end
     end
   end
 end
 always @*begin
   ui_rd_data=0;
   case(bridge_addr)
     STEER:ui_rd_data={31'b0,analog_enable_host};
     GAS:ui_rd_data={31'b0,analog_gas_enable_host};
     MUSIC:ui_rd_data={29'b0,music_gain_sel_host};
     SFX:ui_rd_data={29'b0,sfx_gain_sel_host};
     STEREO:ui_rd_data={31'b0,enhanced_stereo_opt_host};
     RATE:ui_rd_data={31'b0,mode_60hz_opt_host};
     DIPA:ui_rd_data={24'b0,dip_a_host};
     DIPB:ui_rd_data={24'b0,dip_b_host};
     SAVE:ui_rd_data={27'b0,ui_rejected_host,
        host_action_idle&&fail_sync[1],host_action_idle&&ok_sync[1],
        game_sync[1],!host_action_idle};
     default:;
   endcase
 end
endmodule


