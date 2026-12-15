// Small ordered masked-write combiner. Adjacent writes to different lanes of
// the same word may share one downstream request; overlapping writes retain
// ordering. No whole payload is buffered. Flush is forwarded only after the
// pending word is accepted by the downstream durable bridge.
module pocket_rom_write_coalescer(
 input wire clk,reset,
 input wire ext_write,input wire [16:0] ext_word_addr,
 input wire [15:0] ext_data,input wire [1:0] ext_be,
 output wire ext_ready,
 input wire ext_flush,output wire ext_flush_ready,ext_done,ext_fault,
 output wire out_write,output wire [16:0] out_word_addr,
 output wire [15:0] out_data,output wire [1:0] out_be,
 input wire out_ready,
 output wire out_flush,input wire out_flush_ready,out_done,out_fault
);
 reg pending,fault,flush_seen;
 reg [16:0] addr;
 reg [15:0] data;
 reg [1:0] be;
 wire live=!reset&&!ext_fault&&!flush_seen;
 wire merge=pending&&ext_write&&ext_word_addr==addr&&(be&ext_be)==0&&ext_be!=0;
 assign ext_fault=fault||out_fault;
 assign out_write=live&&pending&&(be==2'b11||ext_flush||(ext_write&&!merge));
 wire emit=out_write&&out_ready;
 assign ext_ready=live&&!ext_flush&&(!pending||merge||emit);
 wire accept=ext_write&&ext_ready;
 assign out_word_addr=addr;
 assign out_data=data;
 assign out_be=be;
 assign out_flush=live&&ext_flush&&!pending;
 assign ext_flush_ready=out_flush&&out_flush_ready;
 assign ext_done=out_done;
 always @(posedge clk or posedge reset)begin
  if(reset)begin pending<=0;fault<=0;flush_seen<=0;addr<=0;data<=0;be<=0;end
  else begin
   if((ext_write&&ext_flush)||(ext_write&&(ext_be==0||flush_seen)))fault<=1;
   if(ext_flush_ready)flush_seen<=1;
   if(accept)begin
    if(merge)begin
     if(ext_be[0])data[7:0]<=ext_data[7:0];
     if(ext_be[1])data[15:8]<=ext_data[15:8];
     be<=be|ext_be;
    end else begin
     pending<=1;addr<=ext_word_addr;data<=ext_data;be<=ext_be;
    end
   end else if(emit)pending<=0;
  end
 end
endmodule
