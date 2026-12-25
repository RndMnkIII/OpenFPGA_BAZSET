// P517 isolated APF target-read transport. Not production integration.
// All ports host_clk synchronous. Physical/config reset must fence both host
// and target traffic; use session_cancel, never config_reset, for game changes.
module p517_sd_apf_transport #(
 parameter integer TIMEOUT_WIDTH=27,
 parameter [31:0] TAIL_START=32'h04e80020,
 parameter [31:0] TAIL_END=32'h05080020
)(
 input wire host_clk, config_reset, runtime_enable, session_cancel,
 input wire fill_request, input wire [31:0] fill_offset,
 output wire fill_idle, fill_wr, output wire [9:0] fill_word_index,
 output wire [31:0] fill_data, output reg fill_done,fill_error,
 input wire target_grant, output wire target_wants,
 output reg target_read, output wire [15:0] target_id,
 output reg [31:0] target_offset,
 output wire [31:0] target_addr,target_length,
 input wire target_ack,target_done,input wire [2:0] target_err,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_data,
 input wire boot_bridge_valid,output wire ingress_valid,
 output wire busy,output reg timed_out,output reg [4:0] failure_detail
);
 localparam IDLE=2'd0, ACTIVE=2'd1, RELEASE=2'd2, PENDING=2'd3;
 reg [1:0] state;
 reg fresh_low,bad,canceled;
 reg [10:0] count;
 reg [TIMEOUT_WIDTH-1:0] timer;
 wire aperture=bridge_addr[31:16]==16'h1100; // reserve 64 KiB; exact page uses first 4 KiB
 wire word_ok=bridge_addr[15:12]==0&&bridge_addr[1:0]==0&&count<1024&&bridge_addr[11:2]==count[9:0];
 wire active_write=bridge_wr&&aperture&&state==ACTIVE&&fresh_low&&!target_done;
 wire stop=session_cancel||!runtime_enable||canceled||timed_out;
 wire completion=state==ACTIVE&&fresh_low&&target_done;
 wire offset_ok=fill_offset>=TAIL_START&&fill_offset<=TAIL_END-4096&&fill_offset[11:0]==TAIL_START[11:0];
 assign fill_idle=state==IDLE&&runtime_enable&&!session_cancel&&!config_reset;
 assign fill_wr=active_write&&word_ok&&!bad&&!stop&&!config_reset;
 assign fill_word_index=bridge_addr[11:2];
 assign fill_data={bridge_data[7:0],bridge_data[15:8],bridge_data[23:16],bridge_data[31:24]};
 assign ingress_valid=boot_bridge_valid&&!aperture;
 assign target_id=0;
 assign target_addr=32'h11000000;
 assign target_length=4096;
 assign busy=state==ACTIVE||state==PENDING;
 assign target_wants=(state==IDLE&&fill_idle&&fill_request&&offset_ok)||(state==PENDING&&!session_cancel&&runtime_enable);
 always @(posedge host_clk) begin
  if(config_reset) begin
   state<=IDLE; fresh_low<=0; bad<=0; canceled<=0; count<=0; timer<=0;
   fill_done<=0; fill_error<=0; target_read<=0;target_offset<=0;timed_out<=0;failure_detail<=0;
  end else begin
   fill_done<=0;fill_error<=0;target_read<=0;
   case(state)
    IDLE: if(fill_idle&&fill_request) begin
     bad<=0; canceled<=0; fresh_low<=0; count<=0;timer<=0;timed_out<=0;failure_detail<=0;
     if(!offset_ok) begin fill_done<=1;fill_error<=1;failure_detail<=5'b00001;state<=RELEASE;end
     else begin target_offset<=fill_offset;if(target_grant)begin target_read<=1;state<=ACTIVE;end else state<=PENDING;end
    end
    PENDING: begin
     if(session_cancel||!runtime_enable)state<=RELEASE;
     else if(target_grant)begin target_read<=1;timer<=0;state<=ACTIVE;end
    end
    ACTIVE: begin
     if(!target_done)fresh_low<=1;
     if(session_cancel||!runtime_enable)canceled<=1;
     if(active_write)begin
      if(!word_ok)bad<=1;else count<=count+1'b1;
     end
     if(completion)begin
      if(!stop)begin fill_done<=1;fill_error<=bad||target_err!=0||count!=1024;failure_detail<={1'b0,target_err!=0,count!=1024,bad,1'b0};end
      state<=RELEASE;
     end else if(!timed_out) begin
      if(&timer)begin
       if(!stop)begin fill_done<=1;fill_error<=1;end
       failure_detail<=5'b10000;timed_out<=1; // fail closed, but no retry until real APF completion
      end else timer<=timer+1'b1;
     end
    end
    RELEASE: if(!fill_request)state<=IDLE;
    default: state<=RELEASE;
   endcase
  end
 end
endmodule

