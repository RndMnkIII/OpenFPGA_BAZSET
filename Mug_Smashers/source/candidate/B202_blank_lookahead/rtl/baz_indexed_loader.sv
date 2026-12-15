// Generic indexed byte-stream loader. No content or game-specific stream map.
// A set begins explicitly when idle; each enabled file must arrive once, from
// byte zero in order. Two byte entries tolerate a delayed host wait response.
// Downstream request/ACK contract: hold controls, retire ACK, require low gap.
module baz_indexed_loader #(
 parameter integer LEN0=0,LEN2=0,LEN3=0,LEN4=0,LEN5=0
)(
 input logic clk,rst,begin_set,
 input logic download,wr,
 input logic [15:0] index,
 input logic [26:0] addr,
 input logic [7:0] data,
 output logic host_wait,ready,busy,fault,
 output logic [5:0] complete,
 output wire accepted_push,
 output logic req,
 output logic [2:0] region,
 output logic [26:0] offset,
 output logic [7:0] wdata,
 input logic ack,invalid
);
 localparam logic [5:0] REQUIRED={LEN5>0,LEN4>0,LEN3>0,LEN2>0,1'b0,LEN0>0};
 logic armed,prev_download,prev_begin,active,closing;
 logic [2:0] selected;
 logic [26:0] accepted,committed;
 logic [26:0] selected_len;
 logic [1:0] count;
 logic head,tail;
 logic [37:0] fifo[0:1]; // region + byte offset + data
 logic gap;
 logic start_file,push,pop;
 assign accepted_push=push;
 logic [26:0] index_len,chosen_len,chosen_count;
 logic [2:0] chosen_region;
 function automatic [26:0] file_len(input logic [15:0] i);
  case(i)
   16'd0:file_len=27'(LEN0);
   16'd2:file_len=27'(LEN2);
   16'd3:file_len=27'(LEN3);
   16'd4:file_len=27'(LEN4);
   16'd5:file_len=27'(LEN5);
   default:file_len=0;
  endcase
 endfunction
 always_comb begin
  index_len=file_len(index);
  start_file=download&&!prev_download;
  chosen_region=start_file?index[2:0]:selected;
  chosen_len=start_file?index_len:selected_len;
  chosen_count=start_file?27'd0:accepted;
  req=count!=0&&!gap;
  {region,offset,wdata}=fifo[head];
  pop=req&&ack;
  // Wait early, leaving one spare entry for a host beat already in flight.
  host_wait=wr||count!=0||gap||closing;
  busy=download||active||closing||count!=0||gap;
  ready=armed&&!begin_set&&!wr&&!fault&&!busy&&REQUIRED!=0&&(complete&REQUIRED)==REQUIRED;
  push=wr&&download&&armed&&!fault&&!closing&&
       (start_file?(index_len!=0&&!complete[index[2:0]]&&!active):active)&&
       index=={13'd0,chosen_region}&&addr==chosen_count&&chosen_count<chosen_len&&
       (count<2||pop);
 end
 always_ff @(posedge clk) begin
  if(rst) begin
   armed<=0;prev_download<=0;prev_begin<=0;active<=0;closing<=0;fault<=0;complete<=0;
   selected<=0;selected_len<=0;accepted<=0;committed<=0;
   count<=0;head<=0;tail<=0;gap<=0;
  end else begin
   prev_download<=download;prev_begin<=begin_set;
   if(gap&&!ack) gap<=0;
   if(pop) begin
    head<=~head;gap<=1;
    committed<=committed+1'b1;
    if(invalid) fault<=1;
   end
   if(push) begin
    fifo[tail]<={chosen_region,addr,data};tail<=~tail;
    accepted<=chosen_count+1'b1;
   end
   case({push,pop})
    2'b10:count<=count+1'b1;
    2'b01:count<=count-1'b1;
    default:;
   endcase
   if(begin_set&&!prev_begin) begin
    if(!busy&&!wr&&!ack) begin
     armed<=1;fault<=0;complete<=0;accepted<=0;committed<=0;
    end else fault<=1;
   end
   if(start_file) begin
    if(!armed||active||closing||count!=0||gap||index_len==0||complete[index[2:0]]||fault)
     fault<=1;
    else begin
     selected<=index[2:0];selected_len<=index_len;
     active<=1;accepted<=push?27'd1:27'd0;committed<=0;
    end
   end
   if(wr&&!push) fault<=1;
   if(active&&download&&index!={13'd0,selected}) fault<=1;
   if(prev_download&&!download&&active) begin active<=0;closing<=1; end
   if(closing&&count==0&&!gap&&!ack) begin
    closing<=0;
    if(!fault&&accepted==selected_len&&committed==selected_len)
     complete[selected]<=1;
    else fault<=1;
   end
  end
 end
 initial begin
  if(LEN0<0||LEN2<0||LEN3<0||LEN4<0||LEN5<0||LEN0>134217727||LEN2>134217727||LEN3>134217727||LEN4>134217727||LEN5>134217727)
   $fatal(1,"invalid loader length");
 end
endmodule
