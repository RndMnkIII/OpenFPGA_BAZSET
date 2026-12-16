// Four-phase quiesce handshake. Never reuse a high acknowledgement for a
// new request; finish the return-to-zero phase before asserting again.
// Both domains must receive coordinated cold resets. A stopped CPU clock
// leaves ownership unacknowledged, rather than aliasing a request epoch.
module deco32_quiesce_bridge_v2(
 input wire sys_clk,sys_reset,cpu_clk,cpu_reset,
 input wire quiesce,input wire cpu_drained,gfx_drained,
 output wire cpu_quiesce,output wire runtime_quiesced
);
 localparam IDLE=0,ASSERT_REQ=1,HELD=2,RELEASE_REQ=3;
 reg [1:0] state;
 reg req;
 (* ASYNC_REG="TRUE" *) reg [1:0] req_sync,ack_sync;
 reg cpu_ack;
 assign cpu_quiesce=req_sync[1];
 assign runtime_quiesced=quiesce&&state==HELD&&ack_sync[1]&&gfx_drained;
 always @(posedge sys_clk)begin
  if(sys_reset)begin state<=IDLE;req<=0;ack_sync<=0;end
  else begin
   ack_sync<={ack_sync[0],cpu_ack};
   case(state)
    IDLE:if(quiesce&&!ack_sync[1])begin req<=1;state<=ASSERT_REQ;end
    ASSERT_REQ:if(ack_sync[1])begin
      if(quiesce)state<=HELD;
      else begin req<=0;state<=RELEASE_REQ;end
    end
    HELD:if(!quiesce)begin req<=0;state<=RELEASE_REQ;end
    RELEASE_REQ:if(!ack_sync[1])begin
      if(quiesce)begin req<=1;state<=ASSERT_REQ;end
      else state<=IDLE;
    end
    default:begin req<=0;state<=RELEASE_REQ;end
   endcase
  end
 end
 always @(posedge cpu_clk)begin
  if(cpu_reset)begin req_sync<=0;cpu_ack<=0;end
  else begin
   req_sync<={req_sync[0],req};
   if(!req_sync[1])cpu_ack<=0;
   else if(cpu_drained)cpu_ack<=1;
  end
 end
endmodule
