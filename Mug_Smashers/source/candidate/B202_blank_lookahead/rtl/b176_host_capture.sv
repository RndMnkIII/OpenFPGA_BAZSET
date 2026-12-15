// Passive independent ordered host-byte capture into a destination clock.
// Common reset aborts both sides; reset deassertion is synchronized locally.
// Integrate using actual ingress acceptance (not a reconstructed valid/wait).
// Source ready is informative only: an accepted selected byte while !ready is
// diagnosed as a sticky fault and never treated as successful capture.
// Data crosses through a small dual-clock FIFO; only Gray pointers and sticky
// fault cross control synchronizers. Board STA/CDC constraint qualification
// is external to this generic helper.
module b176_host_capture #(
 parameter integer LEN_BYTES=16,
 parameter integer TARGET_INDEX=0,
 parameter integer FIFO_LOG2=3,
 parameter integer BX=$clog2(LEN_BYTES+1)
)(
 input wire src_clk,dst_clk,rst,accepted,
 input wire [15:0] host_index,
 input wire [26:0] host_addr,
 input wire [7:0] host_data,
 output wire src_ready,
 output reg src_fault,src_complete,
 output wire dst_fault,
 output reg dst_complete,capture_start,byte_valid,
 output reg [BX-1:0] byte_index,
 output reg [7:0] byte_data
);
 localparam integer PW=FIFO_LOG2+1;
 localparam [PW-1:0] FULL_XOR=(1<<FIFO_LOG2)|(1<<(FIFO_LOG2-1));
 localparam [26:0] LAST_BYTE=LEN_BYTES-1;
 (* async_reg="true" *) reg [1:0] srst,drst;
 always @(posedge src_clk or posedge rst)
  if(rst) srst<=2'b11; else srst<={srst[0],1'b0};
 always @(posedge dst_clk or posedge rst)
  if(rst) drst<=2'b11; else drst<={drst[0],1'b0};
 reg [PW-1:0] wbin,wgray,rbin,rgray;
 (* async_reg="true" *) reg [PW-1:0] rgray_sync1,rgray_sync2,wgray_sync1,wgray_sync2;
 (* async_reg="true" *) reg [1:0] fault_sync;
 wire [PW-1:0] wnext=wbin+1'b1;
 wire [PW-1:0] rnext=rbin+1'b1;
 wire full=(wgray==(rgray_sync2^FULL_XOR));
 wire empty=(rgray==wgray_sync2);
 wire selected=host_index==TARGET_INDEX;
 reg [26:0] src_pos,dst_pos;
 reg local_fault,started;
 reg [34:0] storage [0:(1<<FIFO_LOG2)-1];
 assign src_ready=!srst[1]&&!src_fault&&!src_complete&&!full;
 assign dst_fault=local_fault||fault_sync[1];
 wire [34:0] selected_entry=storage[rbin[FIFO_LOG2-1:0]];
 wire [26:0] entry_index=selected_entry[34:8];
 always @(posedge src_clk or posedge rst) begin
  if(rst) begin
   rgray_sync1<=0;rgray_sync2<=0;
  end else if(srst[1]) begin
   rgray_sync1<=0;rgray_sync2<=0;
  end else begin
   rgray_sync1<=rgray;rgray_sync2<=rgray_sync1;
  end
 end
 always @(posedge dst_clk or posedge rst) begin
  if(rst) begin
   wgray_sync1<=0;wgray_sync2<=0;fault_sync<=0;
  end else if(drst[1]) begin
   wgray_sync1<=0;wgray_sync2<=0;fault_sync<=0;
  end else begin
   wgray_sync1<=wgray;wgray_sync2<=wgray_sync1;
   fault_sync<={fault_sync[0],src_fault};
  end
 end
 // Only advance write pointer when an accepted, correctly indexed byte fits.
 wire enqueue=!rst&&accepted&&selected&&src_ready&&host_addr==src_pos;
 always @(posedge src_clk) begin
  if(enqueue) storage[wbin[FIFO_LOG2-1:0]]<={host_addr,host_data};
 end
 always @(posedge src_clk or posedge rst) begin
  if(rst) begin
   wbin<=0;wgray<=0;src_pos<=0;src_fault<=0;src_complete<=0;
  end else if(srst[1]) begin
   wbin<=0;wgray<=0;src_pos<=0;src_fault<=0;src_complete<=0;
  end else if(accepted&&selected&&!src_fault) begin
   if(!enqueue) src_fault<=1;
   else begin
    wbin<=wnext;wgray<=wnext^(wnext>>1);
    src_pos<=src_pos+1'b1;
    if(src_pos==LAST_BYTE) src_complete<=1;
   end
  end
 end
 always @(posedge dst_clk or posedge rst) begin
  if(rst) begin
   rbin<=0;rgray<=0;dst_pos<=0;local_fault<=0;started<=0;dst_complete<=0;
   capture_start<=0;byte_valid<=0;byte_index<=0;byte_data<=0;
  end else if(drst[1]) begin
   rbin<=0;rgray<=0;dst_pos<=0;local_fault<=0;started<=0;dst_complete<=0;
   capture_start<=0;byte_valid<=0;byte_index<=0;byte_data<=0;
  end else begin
   capture_start<=0;byte_valid<=0;
   if(!dst_fault&&!empty) begin
    if(dst_complete||entry_index!=dst_pos) local_fault<=1;
    else if(!started) begin
     started<=1;capture_start<=1;
    end else begin
     byte_valid<=1;byte_index<=BX'(entry_index);byte_data<=selected_entry[7:0];
     rbin<=rnext;rgray<=rnext^(rnext>>1);
     dst_pos<=dst_pos+1'b1;
     if(dst_pos==LAST_BYTE) dst_complete<=1;
    end
   end
  end
 end
 initial begin
  if(LEN_BYTES<1||LEN_BYTES>134217727||FIFO_LOG2<1||FIFO_LOG2>8||
     TARGET_INDEX<0||TARGET_INDEX>65535||BX<$clog2(LEN_BYTES+1))
   $fatal(1,"invalid generic accepted-byte capture parameters");
 end
endmodule
