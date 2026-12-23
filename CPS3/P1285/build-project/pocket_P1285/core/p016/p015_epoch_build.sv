// P015 isolated actual P014 sparse + hybrid commit-version composition.
// Preserve logical commit epoch even if physical SRAM WE precedes fb_done.
module p015_epoch_build #(parameter PRESERVE_OLD=1)(
 input logic clk,rst,
 input logic src_valid,src_write,input logic [16:0] src_addr,
 input logic [15:0] src_data,input logic [1:0] src_mask,
 output logic src_ready,src_done,src_fault,output logic [15:0] src_result,
 input logic video_sample,input logic [16:0] video_addr,input logic [5:0] video_ctrl,
 output logic video_valid,output logic [15:0] video_data,output logic [5:0] delayed_ctrl,
 output logic terminal_fault,initialized,mem_idle,
 output logic req_valid,req_write,input logic req_ready,
 output logic [16:0] req_addr,output logic [15:0] req_data,output logic [1:0] req_be,
 input logic mem_done,mem_fault,input logic [15:0] mem_rdata
);
 logic sp_ready,sp_done,sp_fault,sp_terminal;
 logic sp_vvalid,sp_vmiss;logic [16:0] sp_vaddr;logic [15:0] sp_vdata;
 logic fb_req,fb_write,fb_done,fb_fault,fb_old_zero;logic [16:0] fb_addr;
 logic [15:0] fb_data,fb_result;logic [1:0] fb_mask;
 logic h_ready,h_rvalid,h_wretire,h_terminal,h_vidvalid,h_idle;
 logic [15:0] h_rdata,h_viddata;
 logic h_valid,h_write;logic [16:0] h_addr;logic [15:0] h_data;
 logic ctrl_sample;logic [5:0] ctrl_q;logic [16:0] va;
 typedef enum logic[2:0] {IDLE,READ_WAIT,WRITE_OFFER,WRITE_WAIT,RESPOND} st_t;
 st_t state;
 logic op_write;logic [16:0] op_addr;logic [15:0] op_data,old_snapshot,result;
 logic [1:0] op_mask;
 // Bridge accepts sparse result from the PRECEDING sample edge. At RESPOND
 // edge it consumes last precommit sample before sparse commits; next
 // bridge edge sees sparse's exact NEW_DATA commit forwarding or fresh miss.
 wire overlay_match=PRESERVE_OLD&&sp_vaddr==op_addr&&op_write&&
                    (state==WRITE_OFFER||state==WRITE_WAIT||state==RESPOND);
 wire overlay=sp_vmiss&&overlay_match;
 assign terminal_fault=h_terminal||sp_terminal||mem_fault;
 assign src_ready=sp_ready&&!terminal_fault;
 assign src_done=sp_done&&!terminal_fault;
 assign src_fault=sp_fault||terminal_fault;
 assign video_valid=h_vidvalid&&!terminal_fault;
 assign video_data=h_viddata;
 assign mem_idle=h_idle&&state==IDLE&&!fb_req;
 assign fb_done=state==RESPOND||(h_terminal&&fb_req);
 assign fb_fault=h_terminal||mem_fault;
 assign fb_result=result;
 assign h_valid=!terminal_fault&&((state==IDLE&&fb_req)||state==WRITE_OFFER);
 // First logically-zero spill has an authoritative zero old value;
 // sparse has already merged both bytes and marks the full backing write.
 wire direct_zero=state==IDLE&&fb_req&&fb_write&&fb_old_zero&&fb_mask==2'b11;
 assign h_write=state==WRITE_OFFER||direct_zero;
 assign h_addr=state==IDLE?fb_addr:op_addr;
 assign h_data=direct_zero?fb_data:result;
 p014_threeway sparse(.clk,.rst,.initialized,.terminal_fault(sp_terminal),
  .src_valid(src_valid&&!terminal_fault),.src_write,.src_addr,.src_data,.src_mask,
  .src_ready(sp_ready),.src_done(sp_done),.src_fault(sp_fault),.src_result,
  .vid_addr(video_addr),.vid_valid(sp_vvalid),.vid_miss(sp_vmiss),
  .vid_result_addr(sp_vaddr),.vid_data(sp_vdata),
  .fb_req,.fb_write,.fb_old_zero,.fb_addr,.fb_data,.fb_mask,.fb_done,.fb_fault,.fb_result);
 p015_hybrid_ring egress(.clk,.rst,.src_valid(h_valid),.src_write(h_write),
  .src_addr(h_addr),.src_data(h_data),.src_be(2'b11),.src_ready(h_ready),
  .src_rvalid(h_rvalid),.src_wretire(h_wretire),.src_rdata(h_rdata),
  .video_sample(ctrl_sample&&(sp_vvalid||sp_vmiss)&&!terminal_fault),
  .video_local(!ctrl_q[5]||!sp_vmiss||overlay_match),.video_addr(sp_vaddr),
  .video_local_data(!ctrl_q[5]?16'b0:overlay?old_snapshot:sp_vdata),.video_ctrl(ctrl_q),
  .video_valid(h_vidvalid),.video_data(h_viddata),.delayed_ctrl,
  .terminal_fault(h_terminal),.mem_idle(h_idle),
  .req_valid,.req_write,.req_ready,.req_addr,.req_data,.req_be,
  .mem_done,.mem_fault,.mem_rdata);
 always_ff @(posedge clk)begin
  if(rst)begin state<=IDLE;ctrl_sample<=0;ctrl_q<=0;op_write<=0;
    op_addr<=0;op_data<=0;op_mask<=0;old_snapshot<=0;result<=0;end
  else begin
   ctrl_sample<=video_sample&&initialized;ctrl_q<=video_ctrl;
   case(state)
    IDLE:if(h_valid&&h_ready)begin
      op_write<=fb_write;op_addr<=fb_addr;op_data<=fb_data;op_mask<=fb_mask;
      if(direct_zero)begin old_snapshot<=16'b0;result<=fb_data;state<=WRITE_WAIT;end
      else state<=READ_WAIT;
    end
    READ_WAIT:if(h_rvalid)begin
      old_snapshot<=h_rdata;
      result<=op_write?{op_mask[1]?op_data[15:8]:h_rdata[15:8],
                         op_mask[0]?op_data[7:0]:h_rdata[7:0]}:h_rdata;
      state<=op_write?WRITE_OFFER:RESPOND;
    end
    WRITE_OFFER:if(h_valid&&h_ready)state<=WRITE_WAIT;
    WRITE_WAIT:if(h_wretire)state<=RESPOND;
    RESPOND:state<=IDLE;
    default:state<=IDLE;
   endcase
  end
 end
endmodule
