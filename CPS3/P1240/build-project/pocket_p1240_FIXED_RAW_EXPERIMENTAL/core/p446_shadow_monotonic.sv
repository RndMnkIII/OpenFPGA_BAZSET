// P446 isolated monotonic shadow allocator. No slot reuse until hard reset.
// A reserve transaction must succeed BEFORE the first shadow write is admitted
// to the logical DMA cache; query-only misses never allocate.
module p446_shadow_monotonic(
 input logic clk,rst,req_valid,reserve,
 input logic [10:0] req_page,
 input logic [11:0] req_offset,
 output logic req_ready,init_done,done,
 output logic [2:0] status, // OK0, absent1, full2, malformed3, internal4
 output logic [10:0] slot,used_count,mapped_page,
 output logic [25:0] phys_addr
);
 localparam logic [10:0] CAP=11'd1280;
 localparam logic [25:0] BASE=26'h3800000;
 typedef enum logic [1:0]{CLEAR,IDLE,LOOK,RESP} state_t;
 state_t state;
 (* ramstyle="M10K, no_rw_check" *) logic [11:0] page_slot[0:2047];
 logic [10:0] clear_ptr,page_l;
 logic [11:0] map_l,off_l;
 logic reserve_l;
 wire clear_write=!rst&&state==CLEAR;
 wire reserve_write=!rst&&state==LOOK&&off_l[3:0]==0&&!map_l[11]&&reserve_l&&used_count<CAP;
 wire [10:0] ram_addr=clear_write?clear_ptr:reserve_write?page_l:req_page;
 wire [11:0] ram_din=clear_write?12'd0:{1'b1,used_count};
 always_ff @(posedge clk) begin
  if(clear_write||reserve_write)page_slot[ram_addr]<=ram_din;
  else map_l<=page_slot[ram_addr];
 end
 assign req_ready=state==IDLE&&!rst;
 assign init_done=state!=CLEAR&&!rst;
 task automatic reply(input logic [2:0] s,input logic [10:0] ix);
  begin
   status<=s;slot<=s==0?ix:11'd0;mapped_page<=s==0?page_l:11'd0;phys_addr<=s==0?BASE+{3'b0,ix,off_l}:26'd0;
   done<=1;state<=RESP;
  end
 endtask
 always_ff @(posedge clk)begin
  if(rst)begin state<=CLEAR;clear_ptr<=0;used_count<=0;done<=0;status<=0;slot<=0;mapped_page<=0;phys_addr<=0;page_l<=0;off_l<=0;reserve_l<=0;end
  else begin
   done<=0;
   case(state)
    CLEAR:begin
     if(clear_ptr==11'd2047)state<=IDLE;else clear_ptr<=clear_ptr+11'd1;
    end
    IDLE:if(req_valid)begin
     page_l<=req_page;off_l<=req_offset;reserve_l<=reserve;state<=LOOK;
    end
    LOOK:begin
     if(off_l[3:0]!=0)reply(3,0);
     else if(map_l[11])begin
      if(map_l[10:0]>=used_count||map_l[10:0]>=CAP)reply(4,0);
      else reply(0,map_l[10:0]);
     end else if(!reserve_l)reply(1,0);
     else if(used_count>=CAP)reply(2,0);
     else begin
      used_count<=used_count+11'd1;
      reply(0,used_count);
     end
    end
    RESP:state<=IDLE;
    default:state<=CLEAR;
   endcase
  end
 end
endmodule

