module bw_crash_recorder(
 input wire sys_clk,host_clk,run,accept,fault,
 input wire [63:0] bus,
 input wire host_wr,input wire [31:0] host_addr,host_data,
 output reg [31:0] report_data=0,output wire valid,
 output wire [31:0] status,
 input wire [15:0] sprite_overruns
);
 // Configuration-lifetime ring, no feedback into CPU, ROM or SRAM.
 (* ramstyle = "M10K" *) reg [63:0] history[0:63];
 (* preserve *) reg [5:0] next=0;
 (* preserve *) reg [6:0] count=0;
 reg triggered=0,sealed=0,seen=0;
 reg stack_export_done=0;
 reg [5:0] post=0;
 (* preserve *) reg [8:0] sprite_overrun_snapshot=0;
 reg [15:0] timeout_count=0;
 (* preserve *) reg [63:0] fault_bus=0;
 (* preserve *) reg [1:0] reason=0;
 reg manual_toggle=0;
 (* async_reg="true" *) reg [1:0] manual_sync=0;
 reg manual_seen=0;
 (* async_reg="true" *) reg [1:0] sealed_sync=0;
 // Pre-fault provenance for the four repeated stack words in both real
 // hardware crashes. Two last accepted writes per word, frozen BEFORE
 // exception stacking can overwrite the evidence. No CPU feedback.
 reg [31:0] last_fetch=0;
 reg [95:0] stack_write[0:7];
 integer i;
 initial for(i=0;i<8;i=i+1)stack_write[i]=0;
 wire fire=run&&fault&&!triggered;
 wire [23:0] stack_addr=bus[63:40];
 wire [1:0] stack_word=stack_addr[3:1]-3'd2;
 wire watched_stack=stack_addr>=24'h20df94&&stack_addr<=24'h20df9b;
 always @(posedge sys_clk) if(run&&accept&&!seen&&!triggered&&!sealed&&!fire)begin
   if(bus[36]&&bus[32]&&(bus[39:37]==3'b110||bus[39:37]==3'b010))last_fetch<=bus[63:32];
   if(!bus[36]&&bus[33]&&watched_stack)begin
     stack_write[{stack_word,1'b1}]<=stack_write[{stack_word,1'b0}];
     stack_write[{stack_word,1'b0}]<={last_fetch,bus};
   end
 end
 wire manual=manual_sync[1]!=manual_seen;
 wire take=run&&!sealed&&((accept&&!seen)||fire);
 always @(posedge host_clk) begin
  if(host_wr && (host_addr==32'hf7000004 || host_addr==32'h20000004) && host_data==1) manual_toggle<=~manual_toggle;
  sealed_sync<={sealed_sync[0],stack_export_done};
 end
 always @(posedge sys_clk) begin
  manual_sync<={manual_sync[0],manual_toggle};
  manual_seen<=manual_sync[1];
  seen<=accept&&run;
  if(take)begin
   history[next]<=bus;
   next<=next+1'b1;
   if(count<64) count<=count+1'b1;
  end
  if(!sealed) begin
   if(fire)begin
    triggered<=1;reason<=1;fault_bus<=bus;post<=0;timeout_count<=0;
    sprite_overrun_snapshot<=|sprite_overruns[15:9]?9'h1ff:sprite_overruns[8:0];
   end else if(triggered)begin
    timeout_count<=timeout_count+1'b1;
    if(take)post<=post+1'b1;
    if((take&&post==31)||(&timeout_count)||manual)sealed<=1;
   end else if(manual)begin
    reason<=2;fault_bus<=bus;sealed<=1;
    sprite_overrun_snapshot<=|sprite_overruns[15:9]?9'h1ff:sprite_overruns[8:0];
   end
  end
 end
 (* preserve *) reg [63:0] host_fault=0;
 (* preserve *) reg [6:0] host_count=0;
 (* preserve *) reg [5:0] host_next=0;
 (* preserve *) reg [1:0] host_reason=0;
 (* preserve *) reg [8:0] host_sprite_overrun=0;
 reg host_valid=0;
 always @(posedge host_clk) if(sealed_sync[1]&&!host_valid)begin
  host_fault<=fault_bus;host_count<=count;host_next<=next;host_reason<=reason;host_sprite_overrun<=sprite_overrun_snapshot;host_valid<=1;
 end
 assign valid=host_valid;
 assign status=valid?32'd10:32'd2;
 // Frozen metadata & M10K contents cross only after seal synchronization.
 // APF bridge grants four host clocks before capture.
 wire [9:0] word_index=host_addr[11:2]-10'd256;
 wire [6:0] row_index=(word_index-10'd16)>>3;
 wire [5:0] oldest=(host_count==64)?host_next:6'd0;
 wire [5:0] read_index=oldest+row_index[5:0];
 reg [63:0] row_q=0;
 reg [9:0] idx_q=0;
 reg [6:0] rownum_q=0;
 function [7:0] hx(input [3:0] v); begin hx=(v<10)?8'h30+v:8'h41+(v-10);end endfunction
 function [31:0] h4(input [15:0] v);begin h4={hx(v[15:12]),hx(v[11:8]),hx(v[7:4]),hx(v[3:0])};end endfunction
 // P012: transfer the frozen provenance through real dual-clock RAM,
 // not an asynchronous register mux. Snapshot is complete BEFORE
 // the host can observe a sealed report. One 32x32 M10K.
 (* ramstyle="M10K" *) reg [31:0] stack_export[0:31];
 reg [4:0] stack_export_index=0;
 wire [95:0] stack_source=stack_write[stack_export_index[4:2]];
 reg [31:0] stack_export_data;
 always @* begin
  case(stack_export_index[1:0])
   0:stack_export_data=stack_source[63:32];
   1:stack_export_data=stack_source[31:0];
   2:stack_export_data=stack_source[95:64];
   default:stack_export_data=32'h5354414b;
  endcase
 end
 always @(posedge sys_clk) if(sealed&&!stack_export_done)begin
  stack_export[stack_export_index]<=stack_export_data;
  if(stack_export_index==31)stack_export_done<=1;
  else stack_export_index<=stack_export_index+1'b1;
 end
 reg [31:0] stack_q=0;
 always @(posedge host_clk)stack_q<=stack_export[row_index[4:0]];
 wire [31:0] provenance=stack_q;
 wire [31:0] meta={6'd0,host_reason,host_sprite_overrun,host_count,2'd0,host_next};
 always @(posedge host_clk)begin
  idx_q<=word_index;rownum_q<=row_index;
  row_q<=history[read_index];
  report_data<=32'h20202020;
  if(valid)begin
   case(idx_q)
    0:report_data<=32'h42415a53;1:report_data<=32'h45542042;2:report_data<=32'h57205030;3:report_data<=32'h3133200a;
    4:report_data<=32'h45525220;5:report_data<=h4(host_fault[63:48]);6:report_data<=h4(host_fault[47:32]);7:report_data<=32'h2020200a;
    8:report_data<=32'h4d455441;9:report_data<=h4(meta[31:16]);10:report_data<=h4(meta[15:0]);11:report_data<=32'h2020200a;
    12:report_data<=32'h44415441;13:report_data<=h4(host_fault[31:16]);14:report_data<=h4(host_fault[15:0]);15:report_data<=32'h2020200a;
    default:if(rownum_q<64)begin
     if(rownum_q<host_count)begin
      case(idx_q[2:0])
       0:report_data<=h4(row_q[63:48]);1:report_data<=h4(row_q[47:32]);
       2:report_data<=32'h20202020;
       3:report_data<=h4(row_q[31:16]);4:report_data<=h4(row_q[15:0]);
       5:if(rownum_q<32)report_data<=h4(provenance[31:16]);
       6:if(rownum_q<32)report_data<=h4(provenance[15:0]);
       7:report_data<=32'h2020200a;default:report_data<=32'h20202020;
      endcase
     end else if(idx_q[2:0]==7) report_data<=32'h2020200a;
    end
   endcase
  end
 end
endmodule

module bw_report_slot(
 input wire clk,wr,valid,input wire [31:0] addr,data,
 output wire [9:0] table_addr,output wire table_wren,output wire [31:0] table_data
);
 reg known=0,dirty=0,published=0,table_write_d=0;
 reg [7:0] size_word=0;
 wire table_write=wr&&addr[31:24]==8'hf8&&addr[15:12]==4'h2&&addr[11:10]==0&&addr[1:0]==0;
 wire [7:0] word_idx=addr[9:2];
 assign table_wren=known&&!table_write&&!table_write_d&&(dirty||published!=valid);
 assign table_addr={2'b0,size_word};
 assign table_data=valid?32'd2112:32'd0;
 always @(posedge clk)begin
  table_write_d<=table_write;
  if(table_wren)begin dirty<=0;published<=valid;end
  if(table_write)begin
   if(!word_idx[0]&&data==32'd103)begin known<=1;size_word<={word_idx[7:1],1'b1};dirty<=1;end
   else if(known&&word_idx==size_word)dirty<=1;
   else if(known&&!word_idx[0]&&word_idx[7:1]==size_word[7:1])known<=0;
  end
 end
endmodule
