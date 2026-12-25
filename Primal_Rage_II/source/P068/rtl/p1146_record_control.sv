// Standard BAZSET diagnostic UI. Passive observer: never gates ROM or gameplay.
module p1146_record_control #(parameter PENDING_START=0, parameter WAIT_BITS=11)(
 input wire clk,rst,host_running,ready,full,fault,recording,sealed,read_ready,start,stop,
 input wire wait_tick,
 output reg enable,output wire append,output wire [3:0] menu_status
);
 reg [3:0] state;
 reg [WAIT_BITS-1:0] wait_count;
 // 0 waiting/ready, 1 starting, 2 recording, 3 sealing, 4 commit,
 // 10 success (queued for normal exit), 14 full, 15 error.
 assign menu_status=(state==0&&ready&&host_running)?4'd1:state;
 assign append=state==3&&sealed&&ready&&!full&&!fault;
 always @(posedge clk)begin
  if(rst)begin state<=0;enable<=0;wait_count<=0;end
  else if(fault)begin state<=15;enable<=0;end
  else case(state)
   0:if(ready&&full)state<=14;
     else if(start&&host_running&&ready)begin state<=1;enable<=1;end
     else if(PENDING_START&&start)begin state<=6;wait_count<=0;end
   1:if(stop)begin state<=3;enable<=0;end else if(recording)state<=2;
   2:if(stop)begin state<=3;enable<=0;end
   3:if(append)state<=4;
   4:if(read_ready)state<=10;
   6:if(stop)begin state<=0;wait_count<=0;end
     else if(ready&&full)state<=14;
     else if(host_running&&ready)begin state<=1;enable<=1;end
     else if(wait_tick)begin
      if(&wait_count)state<=7;
      else wait_count<=wait_count+1'b1;
     end
   7:if(stop)state<=0;
     else if(start)begin
      if(ready&&full)state<=14;
      else if(host_running&&ready)begin state<=1;enable<=1;end
      else begin state<=6;wait_count<=0;end
     end
   default:begin end
  endcase
 end
endmodule
