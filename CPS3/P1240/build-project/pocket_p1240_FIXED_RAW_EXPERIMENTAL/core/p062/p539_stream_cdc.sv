module p539_stream_cdc #(parameter bit ENABLE_SHORT_STREAM=0)(
 input wire src_clk,dst_clk,rst,
 input wire src_admit,dst_admit,dst_push,
 input wire src_pair,dst_pair,
 input wire [15:0] dst_data,
 input wire dst_retire,dst_error,src_take,
 output wire src_valid,output wire [15:0] src_data,
 output wire src_retired,src_fault,src_idle,dst_idle
);
 (* async_reg="true" *) reg [1:0] src_rel,dst_rel;
 always @(posedge src_clk or posedge rst) if(rst)src_rel<=0;else src_rel<={src_rel[0],1'b1};
 always @(posedge dst_clk or posedge rst) if(rst)dst_rel<=0;else dst_rel<={dst_rel[0],1'b1};
 wire srst=!src_rel[1],drst=!dst_rel[1];
 reg [15:0] fifo[0:31];
 reg [5:0] wbin,rbin,wgray,rgray;
 (* async_reg="true" *) reg [5:0] wmeta,wsync,rmeta,rsync;
 (* async_reg="true" *) reg retmeta,retsync,fmeta,fsync;
 reg dst_active,mem_fault,retire_tag;
 reg [4:0] written,dst_words;
 reg src_active,local_fault,expect_tag,held;
 reg [4:0] read_count,src_last;
 reg [11:0] src_age,dst_age;
 reg [15:0] word_q;
 wire [5:0] wn=wbin+1'b1,rn=rbin+1'b1;
 wire [5:0] wg=wn^(wn>>1),rg=rn^(rn>>1);
 wire full=wg=={~rsync[5:4],rsync[3:0]};
 wire empty=rgray==wsync;
 wire [4:0] target_words=ENABLE_SHORT_STREAM?dst_words:5'd16;
 wire final_word=read_count==(ENABLE_SHORT_STREAM?src_last:5'd15);
 wire push_ok=dst_push&&dst_active&&!full&&!mem_fault&&written<target_words;
 wire retire_ok=dst_active&&!mem_fault&&!dst_error&&(written+{4'd0,push_ok}==target_words)&&(!dst_push||push_ok);
 assign src_fault=local_fault||fsync;
 assign src_retired=src_active&&!src_fault&&(retsync==expect_tag);
 assign src_valid=src_active&&held&&!src_fault&&(!final_word||src_retired);
 assign src_data=word_q;
 wire take=src_take&&src_valid;
 wire prefetch=src_active&&!src_fault&&!empty&&(!held||take)&&!(take&&final_word);
 assign src_idle=!srst&&!src_active&&!held&&empty&&!src_fault;
 assign dst_idle=!drst&&!dst_active&&(wgray==rsync)&&!mem_fault;
 always @(posedge dst_clk or posedge drst)begin
  if(drst)begin wbin<=0;wgray<=0;rmeta<=0;rsync<=0;dst_active<=0;mem_fault<=0;retire_tag<=0;written<=0;dst_words<=5'd16;dst_age<=0;end
  else begin
   rmeta<=rgray;rsync<=rmeta;
   if(dst_active)begin if(&dst_age)mem_fault<=1;else dst_age<=dst_age+1'b1;end else dst_age<=0;
   if(!mem_fault)begin
    if(dst_admit)begin
     if(!dst_idle||dst_push||dst_retire||dst_error)mem_fault<=1;
     else begin dst_active<=1;written<=0;dst_words<=dst_pair?5'd16:5'd8;end
    end else if(dst_error||(dst_push&&!push_ok)||(dst_retire&&!retire_ok))mem_fault<=1;
    else begin
     if(push_ok)begin fifo[wbin[4:0]]<=dst_data;wbin<=wn;wgray<=wg;written<=written+1'b1;end
     if(dst_retire)begin dst_active<=0;retire_tag<=!retire_tag;end
    end
   end
  end
 end
 always @(posedge src_clk or posedge srst)begin
  if(srst)begin rbin<=0;rgray<=0;wmeta<=0;wsync<=0;retmeta<=0;retsync<=0;fmeta<=0;fsync<=0;src_active<=0;local_fault<=0;expect_tag<=0;held<=0;read_count<=0;src_last<=5'd15;src_age<=0;word_q<=0;end
  else begin
   wmeta<=wgray;wsync<=wmeta;retmeta<=retire_tag;retsync<=retmeta;fmeta<=mem_fault;fsync<=fmeta;
   if(src_active)begin if(&src_age)local_fault<=1;else src_age<=src_age+1'b1;end else src_age<=0;
   if(src_admit)begin
    if(!src_idle||src_take)local_fault<=1;
    else begin src_active<=1;expect_tag<=!expect_tag;read_count<=0;src_last<=src_pair?5'd15:5'd7;end
   end
   if(src_take&&!src_valid)local_fault<=1;
   if(take)begin
    held<=0;read_count<=read_count+1'b1;
    if(final_word)src_active<=0;
   end
   if(prefetch)begin word_q<=fifo[rbin[4:0]];rbin<=rn;rgray<=rg;held<=1;end
  end
 end
endmodule
