// SPDX-License-Identifier: GPL-3.0-only
// BAZSET EXPRO02 Pocket: platform-neutral coherent two-line bitmap cache.
// External PSRAM0 is authoritative, logical pair address {y,x}, data {BG,FG}.
// An ordered 32-bit request adapter performs two physical 16-bit words.
// This is a first functional adapter, not a qualified physical PSRAM PHY.
module expro02_pocket_bitmap_burst_cache(
 input logic clk,reset,
 input logic prefetch_valid,input logic [7:0] prefetch_y,
 output logic prefetch_ready, output logic fill_busy,
 input logic [15:0] pix_addr, output logic [31:0] pix_data,
 output logic pix_valid,
 input logic cpu_valid,input logic [16:0] cpu_addr,input logic cpu_write,
 input logic [1:0] cpu_be,input logic [15:0] cpu_wdata,
 output logic cpu_ready,cpu_ack,output logic [15:0] cpu_rdata,
 output logic mem_req,mem_write,output logic [15:0] mem_addr,
 output logic [4:0] mem_count,
 output logic [31:0] mem_wdata,output logic [3:0] mem_be,
 input logic mem_ready,mem_rsp,input logic [31:0] mem_rdata
);
 // Both caches have a synchronous display read and one byte-qualified update.
 // Four independent byte lanes share the two-line address space. Each has one synchronous read and one write.
 logic v0,v1;logic [7:0] tag0,tag1;
 logic fill_slot;logic [7:0] fill_y,fill_x;
 logic cpu_pending,cpu_bank_q,cpu_wr_q;
 logic [15:0] cpu_pair_q;
 logic [1:0] cpu_be_q;logic [15:0] cpu_data_q;
 typedef enum logic [1:0] {IDLE,ISSUE,WAIT_RSP} st_t;
 st_t st;
 logic doing_cpu,last_cpu;
 logic [4:0] burst_left;
 logic [15:0] pix_tag_q;logic pix_hit_q; logic [3:0] fwd_mask_q; logic [31:0] fwd_data_q; wire [31:0] ram_q;
 wire prefetch_hit=(v0&&tag0==prefetch_y)||(v1&&tag1==prefetch_y);
 wire active0=v0&&tag0==pix_addr[15:8];
 wire active1=v1&&tag1==pix_addr[15:8];
 wire accept_fill=prefetch_valid&&prefetch_ready&&!prefetch_hit;
 // Never evict the display line, regardless of physical raster direction.
 wire chosen_slot=active0 ? 1'b1 : active1 ? 1'b0 : v0 ? 1'b1 : 1'b0;
 wire wr_commit=(st==WAIT_RSP)&&mem_rsp&&doing_cpu&&cpu_wr_q;
 wire updating_fill=(st==WAIT_RSP)&&mem_rsp&&!doing_cpu;
 wire cpu_line0=(v0&&tag0==cpu_pair_q[15:8])||(fill_busy&&!fill_slot&&fill_y==cpu_pair_q[15:8]);
 wire cpu_line1=(v1&&tag1==cpu_pair_q[15:8])||(fill_busy&&fill_slot&&fill_y==cpu_pair_q[15:8]);
 wire [3:0] write_mask=cpu_bank_q?{cpu_be_q,2'b0}:{2'b0,cpu_be_q};
 wire [31:0] write_pair={cpu_data_q,cpu_data_q};
 function automatic [31:0] merge(input [31:0] old_data,new_data,input [3:0] mask);
  integer j;begin merge=old_data;for(j=0;j<4;j=j+1)if(mask[j])merge[j*8+:8]=new_data[j*8+:8];end
 endfunction
 assign mem_req=(st==ISSUE);
 assign prefetch_ready=!reset&&!fill_busy;
 assign cpu_ready=!reset&&!cpu_pending;
 assign pix_valid=pix_hit_q&&(pix_tag_q==pix_addr);
 assign pix_data=pix_hit_q ? merge(ram_q,fwd_data_q,fwd_mask_q) : 32'b0;
 // The cache never holds two copies of the same valid row: misses allocate
 // one non-display slot, and no second allocation occurs during fill.
 wire [8:0] read_addr={(!active0&&active1),pix_addr[7:0]};
 wire [8:0] write_addr=updating_fill ? {fill_slot,fill_x} : {(!cpu_line0&&cpu_line1),cpu_pair_q[7:0]};
 wire [31:0] ram_write_data=updating_fill ? mem_rdata : write_pair;
 wire [3:0] ram_write_mask=reset ? 4'b0 : updating_fill ? 4'hf :
      wr_commit&&(cpu_line0||cpu_line1) ? write_mask : 4'b0;
 genvar lane;
 generate for(lane=0;lane<4;lane=lane+1) begin: bytes
   (* ramstyle="M10K, no_rw_check" *) logic [7:0] data_ram[0:511];
   logic [7:0] read_q;
   always_ff @(posedge clk) begin
     if(ram_write_mask[lane]) data_ram[write_addr]<=ram_write_data[lane*8+:8];
     read_q<=data_ram[read_addr];
   end
   assign ram_q[lane*8+:8]=read_q;
 end endgenerate
 always_ff @(posedge clk)begin
  cpu_ack<=0;
  if(reset)begin
   st<=IDLE;v0<=0;v1<=0;tag0<=0;tag1<=0;fill_busy<=0;fill_y<=0;fill_x<=0;fill_slot<=0;
   cpu_pending<=0;cpu_pair_q<=0;cpu_bank_q<=0;cpu_wr_q<=0;cpu_be_q<=0;cpu_data_q<=0;cpu_rdata<=0;
   last_cpu<=0;doing_cpu<=0;mem_write<=0;mem_addr<=0;mem_wdata<=0;mem_be<=0;mem_count<=0;burst_left<=0;
   pix_tag_q<=0;pix_hit_q<=0;fwd_mask_q<=0;fwd_data_q<=0;
  end else begin
   pix_tag_q<=pix_addr;
   pix_hit_q<=active0||active1;
   // The RAM read and the forwarding metadata are registered on the same edge.
   // Only bytes written to the displayed address override the old RAM value.
   fwd_mask_q<=wr_commit&&cpu_pair_q==pix_addr&&((active0&&cpu_line0)||(active1&&cpu_line1)) ? write_mask : 4'b0;
   fwd_data_q<=write_pair;
   if(accept_fill)begin
    fill_busy<=1;fill_y<=prefetch_y;fill_x<=0;fill_slot<=chosen_slot;
    if(chosen_slot)begin v1<=0;tag1<=prefetch_y;end
    else begin v0<=0;tag0<=prefetch_y;end
   end
   if(cpu_valid&&cpu_ready)begin
    cpu_pending<=1;cpu_pair_q<=cpu_addr[15:0];cpu_bank_q<=cpu_addr[16];
    cpu_wr_q<=cpu_write;cpu_be_q<=cpu_be;cpu_data_q<=cpu_wdata;
   end
   // External transactions are strictly ordered; each 8-pair fill chunk emits 8 ordered responses. CPU writes also snoop the
   // currently filling bank (needed after its corresponding pixel has arrived).
   case(st)
    IDLE:begin
     if(cpu_pending&&(!fill_busy||!last_cpu))begin
      doing_cpu<=1;mem_addr<=cpu_pair_q;mem_write<=cpu_wr_q;
      mem_be<=write_mask;mem_wdata<=write_pair;mem_count<=1;burst_left<=1;st<=ISSUE;
     end else if(fill_busy)begin
      doing_cpu<=0;mem_addr<={fill_y,fill_x};mem_write<=0;
      mem_be<=4'b0;mem_wdata<=0;mem_count<=8;burst_left<=8;st<=ISSUE;
     end
    end
    ISSUE:if(mem_ready)st<=WAIT_RSP;
    WAIT_RSP:if(mem_rsp)begin
     if(burst_left==1)begin last_cpu<=doing_cpu;st<=IDLE;end
     else burst_left<=burst_left-1;
     if(doing_cpu)begin
      cpu_rdata<=cpu_bank_q?mem_rdata[31:16]:mem_rdata[15:0];
      cpu_pending<=0;cpu_ack<=1;
     end else begin
      if(fill_x==8'hff)begin
       fill_busy<=0;if(fill_slot)v1<=1;else v0<=1;
      end else fill_x<=fill_x+1'b1;
     end
    end
    default:st<=IDLE;
   endcase
  end
 end
endmodule
