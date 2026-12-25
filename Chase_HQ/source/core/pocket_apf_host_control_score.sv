// Actual donor APF command adapter split from qualified command candidate.
// The board/loader owns transaction reset and the physical-memory frontend.
module pocket_apf_host_control_score #(
 parameter integer PAYLOAD_BYTES=524288, READY_TIMEOUT=1024, WBML_HISCORE_ENABLE=0
)(
 input wire host_clk,reset,boot_ready,load_admit,
 input wire bridge_rd,bridge_wr,
 input wire [31:0] bridge_addr,bridge_data,
 output wire [31:0] bridge_rd_data,
 input wire loader_ready,setup_done,running,core_ack,core_ok,
 output wire host_run,rearm,core_req,allcomplete,osnotify_inmenu,
 output wire [31:0] request_size,
 output wire save_write_req,save_read_req,
 output wire [15:0] save_write_id,save_read_id,
 output wire [31:0] save_write_size,
 input wire save_write_ack,save_write_ok,save_read_ack,save_read_ok,
 input wire target_write,input wire [15:0] target_id,
 input wire [31:0] target_offset,target_addr,target_length,
 output wire target_ack,target_done,output wire [2:0] target_err
);

 wire req,rr,slot_ack,slot_ok;
 wire [15:0] rid,rrid;
 wire rom_req=req&&!save_write_req;
 assign save_write_req=WBML_HISCORE_ENABLE&&req&&rid==16'd2;
 assign save_read_req=WBML_HISCORE_ENABLE&&rr&&rrid==16'd2;
 assign save_write_id=rid;
 assign save_write_size=size;
 assign save_read_id=rrid;
 wire [31:0] size;
 wire [31:0] cmd_rd;
 assign bridge_rd_data=(bridge_addr[31:24]==8'hf8)?cmd_rd:32'd0;
 core_bridge_cmd cmd(
  .clk(host_clk),.reset_n(host_run),.bridge_endian_little(1'b0),
  .bridge_addr(bridge_addr),.bridge_rd(bridge_rd),.bridge_rd_data(cmd_rd),
  .bridge_wr(bridge_wr),.bridge_wr_data(bridge_data),
  .status_boot_done(boot_ready),.status_setup_done(setup_done&&!host_run),.status_running(running),
  .dataslot_requestread(rr),.dataslot_requestread_id(rrid),
  .dataslot_requestread_ack(save_read_req?save_read_ack:rr),.dataslot_requestread_ok(save_read_req?save_read_ok:1'b0),
  .dataslot_requestwrite(req),.dataslot_requestwrite_id(rid),.dataslot_requestwrite_size(size),
  .dataslot_requestwrite_ack(slot_ack),.dataslot_requestwrite_ok(slot_ok),
  .dataslot_allcomplete(allcomplete),.osnotify_inmenu(osnotify_inmenu),
  .savestate_supported(1'b0),.savestate_addr(32'd0),.savestate_size(32'd0),.savestate_maxloadsize(32'd0),
  .savestate_start_ack(1'b0),.savestate_start_busy(1'b0),.savestate_start_ok(1'b0),.savestate_start_err(1'b1),
  .savestate_load_ack(1'b0),.savestate_load_busy(1'b0),.savestate_load_ok(1'b0),.savestate_load_err(1'b1),
  .target_dataslot_read(1'b0),.target_dataslot_write(target_write),.target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
  .target_dataslot_id(target_id),.target_dataslot_slotoffset(target_offset),.target_dataslot_bridgeaddr(target_addr),.target_dataslot_length(target_length),
  .target_dataslot_ack(target_ack),.target_dataslot_done(target_done),.target_dataslot_err(target_err),
  .target_buffer_param_struct(32'd0),.target_buffer_resp_struct(32'd0),
  .datatable_addr(10'd0),.datatable_wren(1'b0),.datatable_data(32'd0)
 );
 localparam [2:0] IDLE=0, ARM=1, WAIT_READY=2, FORWARD=3, HOLD=4, REJECT=5;
 localparam integer TW=$clog2(READY_TIMEOUT+1);
 reg [2:0] state=IDLE;
 reg allowed=1;
 reg [TW-1:0] timer=0;
 wire enter_reset=bridge_wr&&((bridge_addr&32'hff00ffff)==32'hf8000000)&&bridge_data==32'h434d0010;
 wire request_valid=rid==16'd1 && size==PAYLOAD_BYTES && boot_ready && !host_run;
 assign rearm=(state==ARM)&&rom_req&&!allcomplete&&!host_run&&boot_ready&&load_admit&&timer!=READY_TIMEOUT-1;
 assign core_req=(state==FORWARD)&&rom_req;
 assign request_size=size;
 assign slot_ack=save_write_req?save_write_ack:((state==REJECT&&rom_req)||(state==FORWARD&&core_ack));
 assign slot_ok=save_write_req?save_write_ok:(state==FORWARD&&core_ack&&core_ok);
 always @(posedge host_clk or posedge reset)begin
  if(reset)begin state<=IDLE;allowed<=1;timer<=0;end
  else begin
   // Serialized commands are required by the vendor bridge itself.
   // 0010 is the explicit authorization for the *next* load, not a load reset.
   if(enter_reset)allowed<=1;
   case(state)
    IDLE:if(rom_req)begin
     if(allowed&&request_valid)begin state<=ARM;allowed<=0;timer<=0;end
     else state<=REJECT;
    end
    ARM:if(!rom_req||host_run||!boot_ready||timer==READY_TIMEOUT-1)state<=REJECT;
        else if(rearm)begin state<=WAIT_READY;timer<=0;end
        else timer<=timer+1'b1;
    WAIT_READY:if(!rom_req||host_run||!boot_ready||!load_admit||timer==READY_TIMEOUT-1)state<=REJECT;
               else if(loader_ready)begin state<=FORWARD;timer<=0;end
               else timer<=timer+1'b1;
    FORWARD:if(!rom_req)state<=IDLE;
            else if(!load_admit)state<=REJECT;
            else if(core_ack)state<=HOLD;
            else if(timer==READY_TIMEOUT-1)state<=REJECT;
            else timer<=timer+1'b1;
    REJECT:if(!rom_req)state<=IDLE;
    HOLD:if(!rom_req)state<=IDLE;
    default:state<=IDLE;
   endcase
  end
 end
endmodule



