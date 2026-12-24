// B02 physical video line retimer candidate, SOURCE ONLY. Game 96MHz,
// video 14.318MHz (+90deg external forwarded clock). No native CE feedback.
// Dual-clock line store: only the owned bank is read or written.
// Native 424x262, visible 320x240. A complete source line is published
// with a held toggle; acknowledgement returns only after both clocks of
// the final output sample. Actual output clocks, RAM inference, CDC/STA
// and scaler skip/blank acceptance require physical qualification.
module chase_pocket_line_retimer_b02(
 input wire clk_sys,video_clk,reset_async,
 input wire native_ce,
 input wire [8:0] native_h,native_v,
 input wire native_hblank,native_vblank,
 input wire [4:0] native_r,native_g,native_b,
 output reg [23:0] video_rgb=0,
 output reg video_de=0,video_skip=0,video_hs=0,video_vs=0,
 output reg sample_valid=0,
 output reg input_fault=0,output reg output_fault=0
);
 // Async assert, synchronous release in each clock domain. The parent
 // asserts reset on game STOP or any transport/video lock failure.
 (* async_reg="true" *) reg [1:0] sys_reset=2'b11,vid_reset=2'b11;
 always @(posedge clk_sys or posedge reset_async)
   if(reset_async)sys_reset<=2'b11;else sys_reset<={sys_reset[0],1'b0};
 always @(posedge video_clk or posedge reset_async)
   if(reset_async)vid_reset<=2'b11;else vid_reset<={vid_reset[0],1'b0};

 // Reset epoch rendezvous only: local-ready arises after the existing
 // two-clock local reset sequencer. Synchronize it at the peer with
 // common asynchronous assertion. No new clocks, no payload changes,
 // no combinational remote-ready use in either state machine.
 (* async_reg="true" *) reg [1:0] vid_live_sys=0,sys_live_vid=0;
 always @(posedge clk_sys or posedge reset_async)
   if(reset_async)vid_live_sys<=0;
   else if(sys_reset[1])vid_live_sys<=0;
   else vid_live_sys<={vid_live_sys[0],!vid_reset[1]};
 always @(posedge video_clk or posedge reset_async)
   if(reset_async)sys_live_vid<=0;
   else if(vid_reset[1])sys_live_vid<=0;
   else sys_live_vid<={sys_live_vid[0],!sys_reset[1]};

 (* ramstyle="M10K, no_rw_check" *) reg [17:0] lines[0:1023];
 reg [1:0] pub=0,ack=0;
 (* async_reg="true" *) reg [1:0] ack_meta=0,ack_sync=0;
 (* async_reg="true" *) reg [1:0] pub_meta=0,pub_sync=0;
 reg wb=0,collect=0;
 reg [8:0] expected_h=0,line_v=0;
 wire free_bank=(pub[wb]==ack_sync[wb]);
 // A RAM write is only possible on valid expected source position.
 wire start_line=!collect&&native_h==0&&free_bank;
 wire next_pixel=collect&&native_h==expected_h&&native_v==line_v;
 wire wr_en=!sys_reset[1]&&!input_fault&&native_ce&&(start_line||next_pixel);
 wire visible=!native_hblank&&!native_vblank;
 wire [17:0] wr_data={native_h==9'd336,
                     native_h==9'd334&&native_v==9'd256,
                     visible,native_r,native_g,native_b};
 always @(posedge clk_sys) if(wr_en) lines[{wb,native_h}]<=wr_data;
 always @(posedge clk_sys) begin
   if(sys_reset[1])begin
     pub<=0;ack_meta<=0;ack_sync<=0;
     wb<=0;collect<=0;expected_h<=0;line_v<=0;input_fault<=0;
   end else begin
     if(!vid_live_sys[1])begin ack_meta<=0;ack_sync<=0;end
     else begin ack_meta<=ack;ack_sync<=ack_meta;end
     if(native_ce&&!input_fault)begin
       if(!collect)begin
         // Ignore a partial line at initial release. If a complete line
         // is offered and the next bank is still held, fail without overwrite.
         if(native_h==0)begin
           if(!free_bank)input_fault<=1;
           else begin collect<=1;expected_h<=1;line_v<=native_v;end
         end
       end else if(!next_pixel)begin
         input_fault<=1;collect<=0;
       end else if(native_h==9'd423)begin
         // With write enabled on this same edge, data is stable before
         // the two synchronizer stages publish to the read domain.
         pub[wb]<=~pub[wb];wb<=~wb;collect<=0;expected_h<=0;
       end else expected_h<=expected_h+1'b1;
     end
   end
 end

 localparam [1:0] WAIT_LINE=0,PREFETCH=1,SHOW=2,HOLD=3;
 reg [1:0] state=WAIT_LINE;
 reg rb=0,seen_line=0;
 reg [8:0] rd_h=0;
 reg [9:0] rd_addr=0;
 reg [17:0] rd_data;
 reg [7:0] gap=0;
 reg [23:0] rgb_i=0;
 reg de_i=0,skip_i=0,hs_i=0,vs_i=0,sample_i=0;
 always @(posedge video_clk) rd_data<=lines[rd_addr];
 always @(posedge video_clk) begin
   if(vid_reset[1]||!sys_live_vid[1])begin
     pub_meta<=0;pub_sync<=0;ack<=0;rb<=0;state<=WAIT_LINE;
     seen_line<=0;rd_h<=0;rd_addr<=0;gap<=0;output_fault<=0;
     rgb_i<=0;de_i<=0;skip_i<=0;hs_i<=0;vs_i<=0;sample_i<=0;
   end else begin
     pub_meta<=pub;pub_sync<=pub_meta;
     hs_i<=0;vs_i<=0;sample_i<=0;
     case(state)
       WAIT_LINE:begin
         rgb_i<=0;de_i<=0;skip_i<=0;
         if(pub_sync[rb]!=ack[rb]&&!output_fault)begin
           rd_addr<={rb,9'd0};rd_h<=0;state<=PREFETCH;gap<=0;
         end else if(seen_line&&!output_fault)begin
           // Expected nominal blank slack ~60 output clocks. Allow
           // >2x that margin, but detect stalled source/clock promptly.
           if(gap==8'd128)output_fault<=1;
           else gap<=gap+1'b1;
         end
       end
       PREFETCH:begin state<=SHOW;end
       SHOW:begin
         sample_i<=1;hs_i<=rd_data[17];vs_i<=rd_data[16];
         de_i<=rd_data[15];skip_i<=0;
         rgb_i<=rd_data[15]?{rd_data[14:10],3'b0,rd_data[9:5],3'b0,
                            rd_data[4:0],3'b0}:24'b0;
         if(rd_h!=9'd423)rd_addr<=rd_addr+1'b1;
         state<=HOLD;
       end
       HOLD:begin
         // Exact donor rule: skip only repeated active pixels.
         skip_i<=de_i;
         if(rd_h==9'd423)begin
           ack[rb]<=pub_sync[rb];rb<=~rb;state<=WAIT_LINE;seen_line<=1;
         end else begin rd_h<=rd_h+1'b1;state<=SHOW;end
       end
     endcase
   end
 end

 // Registered falling-edge launch with forwarded +90deg clock supplied
 // externally to the unchanged official APF DDR wrapper.
 always @(negedge video_clk or posedge reset_async) begin
   if(reset_async)begin
     video_rgb<=0;video_de<=0;video_skip<=0;video_hs<=0;video_vs<=0;sample_valid<=0;
   end else if(vid_reset[1]||!sys_live_vid[1]||output_fault)begin
     video_rgb<=0;video_de<=0;video_skip<=0;video_hs<=0;video_vs<=0;sample_valid<=0;
   end else begin
     video_rgb<=rgb_i;video_de<=de_i;video_skip<=skip_i;
     video_hs<=hs_i;video_vs<=vs_i;sample_valid<=sample_i;
   end
 end
endmodule
