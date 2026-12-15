// M930 VERIFIED ORIGINAL MAME 0.289 PISCES: 02/0A DMA FFFF, 10 clear FFFF,
 // UNKNOWN GIRL DEFAULT: MAIN descriptor=0000 + pending until original
 // subCPU decoder/dest scroll/bitmap physically ACKed. NEVER immediate FFFF.
 // Derived from and preserves original M512 GPL-3.0 game module and source.
 // Restores previous R12 girl-selection deferred behavior while retaining
 // M512 interface and physical ACK gating; no invented CPU acknowledgements.
// U1864: MAME unknown girl bitmap commands set descriptor=0000, defer
// actual mask generation, and clear queue LEN; do NOT assert false job done.
// Write main 0x680001 bit0 low->high and read queue at 0x100020.
// MAME source parser: size BYTE at 0x100020, command 0x100021+slot,
// pointer WORD at 0x100022+slot. Parameter descriptor in MAIN RAM at
// 0x100000|pointer: src at +2, dst at +6, count at +8.
// On success, set main ptr word=ffff and clear length HIGH byte only.
// Unknown/malformed command fails closed: no false done / no LEN clear.
// Native 68K BIG ENDIAN word addressing. Separate dual RAM DMA existing.
module gp2_mame_nmi1_queue_private(
 input wire clk,reset,active,ready,download,
 input wire trigger_write,input wire[7:0]trigger_data,
 output wire rd_req,output reg[15:0]rd_word,
 input wire rd_ack,input wire[15:0]rd_data,
 output wire wr_req,output reg[15:0]wr_word,wr_data,
 output reg[1:0]wr_be,input wire wr_ack,
 output wire dma_start,output reg[7:0]dma_cmd,
 output reg[15:0]dma_src,dma_dst,dma_size,
 input wire dma_done,input wire dma_unsupported,
 output reg unsupported,malformed,done,output wire busy,
 output reg[7:0]jobs_done,
 // R12: ONLY a completed, physically ACKed M461 2-word MAIN reply
 // is permitted to release the deferred girl bitmap request.
 input wire girl_bitmap_complete,
 input wire vblank_tick,girl_decoder_bound,
 output reg[15:0] orphan_recoveries=0,
 output wire girl_clear_pulse,
 output reg girl_request_pending=0,
 output reg girl_request_pulse=0,
 output reg[15:0] girl_request_descriptor=0,
 output reg[7:0] girl_request_command=0
);
localparam IDLE=0,RLEN=1,WLEN=2,RCMD=3,WCMD=4,RPTR=5,WPTR=6,
 RSRC=7,WSRC=8,RDST=9,WDST=10,RSIZE=11,WSIZE=12,
 DISPATCH=13,WAIT_DMA=14,FLAG=15,WFLAG=16,NEXT=17,
 CLEAR=18,WCLEAR=19,DONE=20,REJECT=21,DEFER=22,WDEFER=23;
reg[4:0]state=IDLE;
reg oldbit=0;reg[7:0]length=0,slot=0;
reg pending_nmi1_rise=0;
wire new_nmi1_rise=trigger_write&&trigger_data[0]&&!oldbit;
reg[15:0]ptr=0;
wire enabled=active&&ready&&!reset&&!download;
assign busy=state!=IDLE;
assign girl_clear_pulse=state==FLAG && dma_cmd==8'h10 && wr_ack;
assign dma_start=state==DISPATCH;
assign rd_req=state==RLEN||state==RCMD||state==RPTR||state==RSRC||state==RDST||state==RSIZE;
assign wr_req=state==FLAG||state==CLEAR||state==DEFER;
always @*begin
 rd_word=16'h0010;
 case(state)
 RCMD:rd_word=16'h0010+({8'd0,slot}>>1);
 RPTR:rd_word=16'h0011+({8'd0,slot}>>1);
 RSRC:rd_word=(ptr+16'd2)>>1;
 RDST:rd_word=(ptr+16'd6)>>1;
 RSIZE:rd_word=(ptr+16'd8)>>1;
 default:rd_word=16'h0010;
 endcase
 wr_word=(state==CLEAR||state==WCLEAR)?16'h0010:ptr>>1;
 wr_data=(state==CLEAR||state==WCLEAR||state==DEFER)?16'd0:16'hffff;
 wr_be=(state==CLEAR||state==WCLEAR)?2'b10:2'b11;
end
always @(posedge clk)begin
 if(!enabled)begin
  state<=IDLE;oldbit<=0;length<=0;slot<=0;ptr<=0;done<=0;pending_nmi1_rise<=0;
  unsupported<=0;malformed<=0;jobs_done<=0;
  dma_cmd<=0;dma_src<=0;dma_dst<=0;dma_size<=0;
  girl_request_pending<=0;girl_request_pulse<=0;
  girl_request_descriptor<=0;girl_request_command<=0;
  orphan_recoveries<=0;
 end else begin
  done<=0;girl_request_pulse<=0;
  // MAME clears pending after bitmap and the final physical descriptor ACK.
  // This is NOT the CPU queue's unrelated original 0x10 command.
  // Completion from the previous epoch must never clear a newly posted picture.
  if(girl_bitmap_complete&&girl_request_pending&&!girl_request_pulse)
   girl_request_pending<=0;
  if(trigger_write)oldbit<=trigger_data[0];
  if(new_nmi1_rise&&state!=IDLE)pending_nmi1_rise<=1;
  case(state)
  IDLE:if(new_nmi1_rise||pending_nmi1_rise)begin
   pending_nmi1_rise<=new_nmi1_rise&&pending_nmi1_rise;
   slot<=0;unsupported<=0;malformed<=0;jobs_done<=0;state<=RLEN;
  end
  RLEN:if(rd_ack)begin length<=rd_data[15:8];state<=WLEN;end
  WLEN:if(!rd_ack)begin
   if(length==0)state<=DONE;
   // MAME: for(slot=0;slot<len;slot+=4), even len 1..3 must process one descriptor.
   else state<=RCMD;
  end
  RCMD:if(rd_ack)begin dma_cmd<=rd_data[7:0];state<=WCMD;end
  WCMD:if(!rd_ack)begin
   if(dma_cmd==8'h00)state<=NEXT;
   else if(dma_cmd==8'h10)state<=RPTR;
   // MAME's default branch posts a deferred girl bitmap request.
   // An unknown nonzero command must not wedge LEN / later MCU jobs.
   else if(dma_cmd!=8'h02&&dma_cmd!=8'h0a)begin unsupported<=1;state<=RPTR;end
   else state<=RPTR;
  end
  RPTR:if(rd_ack)begin ptr<=rd_data;state<=WPTR;end
  WPTR:if(!rd_ack)begin
   if(ptr[0])begin malformed<=1;state<=REJECT;end
   else if(dma_cmd==8'h10)state<=FLAG;
   else if(dma_cmd!=8'h02&&dma_cmd!=8'h0a)state<=DEFER; // M930 MAME default: descriptor 0000 pending
   else state<=RSRC;
  end
  RSRC:if(rd_ack)begin dma_src<=rd_data;state<=WSRC;end
  WSRC:if(!rd_ack)state<=RDST;
  RDST:if(rd_ack)begin dma_dst<=rd_data;state<=WDST;end
  WDST:if(!rd_ack)state<=RSIZE;
  RSIZE:if(rd_ack)begin dma_size<=rd_data;state<=WSIZE;end
  WSIZE:if(!rd_ack)state<=DISPATCH;
  DISPATCH:state<=WAIT_DMA;
  WAIT_DMA:if(dma_done)begin
    if(dma_unsupported)begin unsupported<=1;state<=REJECT;end
    else state<=FLAG;
   end
  // Match MAME process_main_queue default: descriptor=0 (pending).
  // Image coverage/decode reply is NOT implemented and MUST NOT be faked.
  DEFER:if(wr_ack)begin
   girl_request_pending<=1;
   girl_request_pulse<=1;
   girl_request_descriptor<=ptr;
   girl_request_command<=dma_cmd;
   state<=WDEFER;
  end
  WDEFER:if(!wr_ack)state<=NEXT;
  FLAG:if(wr_ack)begin
   // MAME 0.289 process_main_queue writes FFFF to the descriptor of
   // EVERY nonzero job inside the same NMI call. Here it waits for
   // the actual existing physically acknowledged MAIN P0 write.
   if(dma_cmd==8'h10)girl_request_pending<=0;
   state<=WFLAG;
  end
  WFLAG:if(!wr_ack)begin jobs_done<=jobs_done+1'b1;state<=NEXT;end
  NEXT:if(({1'b0,slot}+9'd4)>= {1'b0,length})state<=CLEAR;
       else begin slot<=slot+8'd4;state<=RCMD;end
  CLEAR:if(wr_ack)state<=WCLEAR;
  WCLEAR:if(!wr_ack)state<=DONE;
  DONE:begin done<=1;state<=IDLE;end
  REJECT:state<=IDLE;
  default:state<=IDLE;
  endcase
 end
end
endmodule
