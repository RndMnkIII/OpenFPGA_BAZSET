// Isolated palette CPU conflict guard. No queue RAM read port/scan.
// CPU addresses are physical palette index, DMA cnt/dst are pre-XOR colour indices.
// Contract: a single held CPU access and palette DMA register trigger cannot overlap.
// Older already-admitted writes remain ordered by existing bridge completion tags.
module p1237_palette_conflict_guard(
 input logic clk,rst,req_event,
 input logic [16:0] req_dst,req_len,
 input logic [6:0] pending,
 input logic busy,go,
 input logic [16:0] active_cnt,active_rem,go_dst,go_len,
 input logic [16:0] cpu_addr,
 output logic block_cpu,active_hit,queued_hit,coarse_hit
);
 logic [15:0] masks;
 logic [16:0] tail_dst,tail_len;
 // Queue's simultaneous pop/push at full is legal; overflow-only trigger is not.
 wire accepted_input=req_event&&(pending<7'd64||(!busy&&!go));
 wire [17:0] last_ext={1'b0,req_dst}+{1'b0,req_len}-18'd1;
 wire [15:0] new_mask;
 genvar r;
 generate
 for(r=0;r<16;r=r+1)begin:G
  localparam logic [3:0] REGION=4'(r);
  assign new_mask[r]=req_len!=0&&(last_ext[17]?
      (REGION>=req_dst[16:13]||REGION<=last_ext[16:13]):
      (REGION>=req_dst[16:13]&&REGION<=last_ext[16:13]));
 end
 endgenerate
 always_ff @(posedge clk)begin
  if(rst)begin masks<=0;tail_dst<=0;tail_len<=0;end
  else begin
   if(pending==0)masks<=accepted_input?new_mask:16'b0;
   else if(accepted_input)masks<=masks|new_mask;
   if(accepted_input)begin tail_dst<=req_dst;tail_len<=req_len;end
  end
 end
 wire [16:0] cpu_index=cpu_addr^17'd1;
 wire [16:0] active_start=go?go_dst:active_cnt;
 wire [16:0] active_length=go?go_len:active_rem;
 wire [16:0] active_delta=cpu_index-active_start;
 wire [16:0] tail_delta=cpu_index-tail_dst;
 assign active_hit=(busy||go)&&active_delta<active_length;
 assign coarse_hit=pending>1&&masks[cpu_index[16:13]];
 assign queued_hit=(pending==1&&tail_delta<tail_len)||coarse_hit;
 assign block_cpu=!rst&&(active_hit||queued_hit);
endmodule