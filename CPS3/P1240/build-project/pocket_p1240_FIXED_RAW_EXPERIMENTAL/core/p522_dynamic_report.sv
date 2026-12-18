module p522_dynamic_report #(
 parameter integer TIMEOUT=24_000_000,
 parameter [31:0] PARAM_ADDR=32'h20020000,
 parameter [31:0] REPORT_ADDR=32'h20020400
)(
 input logic clk,rst,start,enabled,slot_present,
 input logic [31:0] epoch,
 // Grant only when APF owner arbiter is idle; hold owner until completion.
 input logic grant,
 input logic target_done,
 input logic [2:0] target_result,
 output logic request_open,request_write,
 output wire request_pending,command_inflight,
 output wire [15:0] slot_id,
 output wire [31:0] param_addr,data_addr,data_length,
 input logic [6:0] struct_word,
 output logic [31:0] struct_data,
 output wire busy,
 output logic saved,failed,quarantined,
 output logic [15:0] sequence_used
);
 localparam [3:0] IDLE=0,CREATE=1,CREATE_LOW=2,CREATE_DONE=3,
 SIZE=4,SIZE_LOW=5,SIZE_DONE=6,WRITE=7,WRITE_LOW=8,WRITE_DONE=9,DRAIN_LOW=10,DRAIN_HIGH=11,DISABLED=12;
 logic [3:0] state;
 logic [31:0] stamp;
 logic [15:0] next_sequence;
 logic [7:0] collisions;
 logic [31:0] age;
 wire resizing=(state==SIZE||state==SIZE_LOW||state==SIZE_DONE);
 assign slot_id=16'd119;
 assign param_addr=PARAM_ADDR;
 assign data_addr=REPORT_ADDR;
 assign data_length=32'd64;
 assign request_pending=state==CREATE||state==SIZE||state==WRITE;
 assign command_inflight=state==CREATE_LOW||state==CREATE_DONE||state==SIZE_LOW||state==SIZE_DONE||state==WRITE_LOW||state==WRITE_DONE||state==DRAIN_LOW||state==DRAIN_HIGH;
 assign busy=state!=IDLE&&state!=DISABLED;
 function automatic [7:0] hexchar(input [3:0] n);
   hexchar=n<10?8'h30+{4'b0,n}:8'h41+{4'b0,n}-8'd10;
 endfunction
 // /Saves/cps3/common/BZC3_00000000_0000.bin
 // APF open struct: NUL-terminated 256 byte pathname, then flags, size.
 always_comb begin
   case(struct_word)
    0:struct_data=32'h2f536176;
    1:struct_data=32'h65732f63;
    2:struct_data=32'h7073332f;
    3:struct_data=32'h636f6d6d;
    4:struct_data=32'h6f6e2f42;
    5:struct_data=32'h5a43335f;
    6:struct_data={hexchar(stamp[31:28]),hexchar(stamp[27:24]),hexchar(stamp[23:20]),hexchar(stamp[19:16])};
    7:struct_data={hexchar(stamp[15:12]),hexchar(stamp[11:8]),hexchar(stamp[7:4]),hexchar(stamp[3:0])};
    8:struct_data={8'h5f,hexchar(sequence_used[15:12]),hexchar(sequence_used[11:8]),hexchar(sequence_used[7:4])};
    9:struct_data={hexchar(sequence_used[3:0]),24'h2e6269};
    10:struct_data=32'h6e000000;
    64:struct_data=resizing?32'd2:32'd1;
    65:struct_data=resizing?32'd64:32'd0;
    default:struct_data=0;
   endcase
 end
 always_ff @(posedge clk)begin
  if(rst)begin state<=IDLE;stamp<=0;next_sequence<=0;sequence_used<=0;collisions<=0;age<=0;
   request_open<=0;request_write<=0;saved<=0;failed<=0;quarantined<=0;
  end else begin
   request_open<=0;request_write<=0;saved<=0;failed<=0;
   if(state==IDLE||state==DISABLED||state==DRAIN_LOW||state==DRAIN_HIGH||request_pending)age<=0;else age<=age+1;
   // Never free/reassign a potentially outstanding APF command on timeout.
   // The external arbiter MUST keep owner until drained or configuration reset.
   if(command_inflight&&state!=DRAIN_LOW&&state!=DRAIN_HIGH&&age>=TIMEOUT)begin if((state==CREATE_LOW||state==SIZE_LOW||state==WRITE_LOW)&&target_done)state<=DRAIN_LOW; else state<=DRAIN_HIGH; failed<=1;quarantined<=1;end
   else case(state)
    IDLE:if(start)begin
      if(enabled&&slot_present)begin stamp<=epoch;sequence_used<=next_sequence;collisions<=0;state<=CREATE;end
      else failed<=1;
    end
    CREATE:if(grant)begin request_open<=1;state<=CREATE_LOW;end
    CREATE_LOW:if(!target_done)state<=CREATE_DONE;
    CREATE_DONE:if(target_done)begin
      if(target_result==1)state<=SIZE; // Only freshly created file may be resized!
      else if(target_result==0&&collisions!=255&&sequence_used!=16'hffff)begin
       sequence_used<=sequence_used+1'b1;collisions<=collisions+1'b1;state<=CREATE;
      end else begin failed<=1;state<=IDLE;end
    end
    SIZE:if(grant)begin request_open<=1;state<=SIZE_LOW;end
    SIZE_LOW:if(!target_done)state<=SIZE_DONE;
    SIZE_DONE:if(target_done)begin
     if(target_result==0)state<=WRITE;else begin failed<=1;state<=IDLE;end
    end
    WRITE:if(grant)begin request_write<=1;state<=WRITE_LOW;end
    WRITE_LOW:if(!target_done)state<=WRITE_DONE;
    WRITE_DONE:if(target_done)begin
     if(target_result==0)begin saved<=1;next_sequence<=sequence_used+1'b1;end
     else failed<=1;
     state<=IDLE;
    end
    DRAIN_LOW:if(!target_done)state<=DRAIN_HIGH; DRAIN_HIGH:if(target_done)state<=DISABLED; DISABLED:begin end
    default:state<=DISABLED;
   endcase
  end
 end
endmodule


