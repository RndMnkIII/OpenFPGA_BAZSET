// Standard BAZSET diagnostic UI. Passive observer: never gates ROM or gameplay.
module p1146_record_control(
 input wire clk,rst,host_running,ready,full,fault,recording,sealed,read_ready,start,stop,reset_file,recoverable_fault,recover_committed,
 output reg enable,output wire append,clear_journal,recover_fault_request,output wire [3:0] menu_status
);
 reg [3:0] state;
 reg pending_start,pending_stop,reset_armed,reset_done;
 wire reset_allowed=!fault&&((ready&&(state==0||state==14))||((state==10||state==11)&&read_ready));
 assign recover_fault_request=fault&&recoverable_fault&&state==15&&reset_file&&reset_armed&&!start&&!stop;
 assign clear_journal=reset_file&&reset_armed&&reset_allowed&&!start&&!stop;
 // 0 waiting/ready, 1 starting, 2 recording, 3 sealing, 4 commit,
 // 10 success (queued for normal exit), 14 full, 15 error.
 assign menu_status=(fault&&recoverable_fault&&!reset_armed)?4'd12:(reset_armed?4'd7:((state==0&&reset_done)?4'd11:((state==0&&ready&&host_running)?4'd1:state)));
 assign append=state==3&&sealed&&ready&&!full&&!fault;
 always @(posedge clk)begin
  if(rst)begin state<=0;enable<=0;pending_start<=0;pending_stop<=0;reset_armed<=0;reset_done<=0;end
  else if(fault)begin
   state<=15;enable<=0;pending_start<=0;pending_stop<=0;
   if(!recoverable_fault||state!=15||start||stop)reset_armed<=0;
   else if(recover_fault_request)begin state<=recover_committed?4'd4:4'd0;reset_armed<=0;reset_done<=0;end
   else if(reset_file)reset_armed<=1;
  end
  else if(clear_journal)begin
   state<=(state==10||state==11)?4'd11:4'd0;
   reset_done<=1;reset_armed<=0;pending_start<=0;pending_stop<=0;enable<=0;
  end else begin
   if(start||stop)reset_armed<=0;
   else if(reset_file&&reset_allowed)reset_armed<=1;
   case(state)
   0:begin
     if(start)pending_start<=1;
     if(stop)pending_start<=0;
     if(ready&&full)begin state<=14;pending_start<=0;end
     else if((start||pending_start)&&!stop&&host_running&&ready)begin state<=1;enable<=1;pending_start<=0;end
   end
   1:begin
     if(stop)pending_stop<=1;
     if(recording)begin
      if(stop||pending_stop)begin state<=3;enable<=0;pending_stop<=0;end
      else state<=2;
     end
   end
   2:if(stop)begin state<=3;enable<=0;end
   3:if(append)state<=4;
   4:if(read_ready)state<=10;
   default:begin end
  endcase
  end
 end
endmodule
