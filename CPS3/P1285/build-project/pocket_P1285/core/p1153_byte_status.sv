// P1153 byte-serial micro recorder. A single 8-bit memory data path for
// all snapshot fields and a shared 9-bit accumulator for sampled totals.
// 128 consecutive sys clocks sampled per 524288 clocks. Count saturation
// and sample cadence are explicitly encoded. Host holds word index 16 clocks.
module p1153_byte_status #(parameter [31:0] BUILD=32'd1153)(
 input wire clk,rst,enable,game_running,frame_pulse,line_pulse,line_miss,
 input wire cpu_ce,cpu_stall,gfx_wait,mem_req,mem_done,
 input wire [2:0] owner,input wire [1:0] bank,input wire [25:0] addr,
 input wire [4:0] faults,input wire [15:0] qos_detail,input wire [31:0] rom_crc,rom_bytes,observed_crc,
 input wire video_frame,black_frame,yellow_frame,band_frame,identity_verified,
 output wire recording,sealed,input wire [4:0] word_index,output reg [31:0] word_data
);
 localparam [2:0] IDLE=0,INIT=1,RUN=2,ACC=3,FINAL=4,DONE=5;
 reg[2:0] state;
 reg[6:0] pos;
 reg[1:0] metric,byte_idx;
 reg phase,carry,stop_pending;
 reg[18:0] div;
 reg[16:0] ticks,boot;
 reg[15:0] frames,video_frames,misses,first_miss_frame,first_fault_frame,first_band_frame,peak_cpu_frame;
 reg[8:0] line_no,first_miss_line,age,peak_age;
 reg[31:0] first_ctx;
 // P1217 isolated recorder event timestamps; no added CDC or game control.
 // Value at the event edge is the pre-increment coarse tick and age.
 // Age is consecutive prior cycles with mem_req&&!mem_done, zero if idle.
 reg[16:0] first_miss_tick,first_qos_tick;
 reg[8:0] first_miss_age;
 reg[15:0] first_qos_frame,last_miss_frame;
 reg[7:0] win_o,win_b,win_g,win_c,last_o,last_b,last_g,peak_b;
 reg[7:0] black_total,yellow_total,band_total,run,black_peak,yellow_peak;
 reg[1:0] last_color;
 reg[4:0] faults_seen,first_fault;
 reg[15:0] first_qos;
 reg[3:0] qos_seen;
 reg boot_done,verified,sat;
 // Export source-registered, monotonic status levels to the host CDC.
 // Keep original state decode local; neither the capture/read sequence nor
 // metrics use the exported status regs. Exact cycle equality is tested.
 wire recording_now=state==RUN||state==ACC||state==FINAL;
 wire sealed_now=state==DONE;
 (* preserve *) reg recording_q,sealed_q;
 assign recording=recording_q;
 assign sealed=sealed_q;
 wire sample=recording_now&&state!=FINAL&&enable&&game_running&&state!=ACC&&div[18:7]==0;
 wire[7:0] cnext=win_c+{7'd0,sample};
 wire[7:0] onext=win_o+{7'd0,(sample&&cpu_ce)};
 // Keep late gameplay/sample permission out of the peak compare datapath.
 wire b_step=(sample&&cpu_ce&&cpu_stall);
 (* keep *) wire [7:0] b_inc=win_b+8'd1;
 (* keep *) wire b_peak_hold=win_b>peak_b;
 (* keep *) wire b_peak_inc=b_inc>peak_b;
 reg [7:0] bnext;
 reg bnew_peak;
 // Case default preserves original arithmetic X propagation in simulation.
 always @* begin
  case(b_step)
   1'b0:begin bnext=win_b+8'd0;bnew_peak=b_peak_hold;end
   1'b1:begin bnext=b_inc;bnew_peak=b_peak_inc;end
   default:begin bnext=8'hxx;bnew_peak=1'bx;end
  endcase
 end
 wire[7:0] gnext=win_g+{7'd0,(sample&&gfx_wait)};
 wire[1:0] color=black_frame ? 2'd1 : yellow_frame ? 2'd2 : 2'd0;
 wire[7:0] next_run=color==0 ? 8'd0 : color!=last_color ? 8'd1 : (&run) ? run : run+1'b1;
 wire[8:0] next_age=(&age) ? age : age+1'b1;
 function [7:0] octet(input[31:0] w,input[1:0] n);
  case(n)0:octet=w[31:24];1:octet=w[23:16];2:octet=w[15:8];default:octet=w[7:0];endcase
 endfunction
 (* ramstyle="M10K" *) reg[7:0] scratch[0:127];
 reg[6:0] ra;reg[7:0] rd,wd;reg we;
 reg[7:0] delta;
 wire[4:0] metric_word=5'd7+{3'd0,metric};
 wire[8:0] add9={1'b0,rd}+{1'b0,delta};
 reg[31:0] shift;
 (* async_reg="true" *) reg[4:0] idx0,idx1;
 reg[4:0] read_idx;
 reg[2:0] read_phase;
 reg read_started;
 // Shared coarse timer: boot phase until arming, relative recording phase afterward.
 // The divider is NOT restarted. Start on a divider wrap counts the crossing tick.
 always @* begin
  delta=0;
  if(byte_idx==0)case(metric)0:delta=win_c;1:delta=win_o;2:delta=win_b;default:delta=win_g;endcase
  else delta={7'd0,carry};
  ra=0;wd=0;we=0;
  case(state)
   INIT:begin ra=pos;we=1;case(pos[6:2])
    0:wd=octet(32'h32545a42,pos[1:0]);1:wd=octet(BUILD,pos[1:0]);2:wd=octet(rom_crc,pos[1:0]);3:wd=octet(observed_crc,pos[1:0]);4:wd=octet(rom_bytes,pos[1:0]);default:wd=0;
   endcase end
   ACC:begin ra={metric_word,2'd3}- {5'd0,byte_idx};we=phase;wd=add9[7:0];end
   FINAL:begin ra=pos;we=1;case(pos[6:2])
    5:wd=octet({video_frames,frames},pos[1:0]);
    6:wd=octet({15'd0,boot},pos[1:0]);
    7,8,9,10:we=0;
    11:wd=octet({first_miss_frame,misses},pos[1:0]);
    12:wd=octet(first_ctx,pos[1:0]);
    13:wd=octet({14'd0,peak_age,first_miss_line},pos[1:0]);
    14:wd=octet({6'd0,first_fault,faults_seen,first_fault_frame},pos[1:0]);
    15:wd=octet({black_total,black_peak,yellow_total,yellow_peak},pos[1:0]);
    16:wd=octet({8'd0,band_total,first_band_frame},pos[1:0]);
    17:wd=octet({last_o,last_b,last_g,peak_b},pos[1:0]);
    18:wd=octet({15'd0,ticks},pos[1:0]);
    19:wd=octet({16'd0,peak_cpu_frame},pos[1:0]);
    20:wd=octet(32'd96000000,pos[1:0]);
    21:wd=octet({21'd0,sat,((&ticks)||(&boot)),(&frames),(&video_frames),boot_done,verified,5'd6},pos[1:0]);
    22:wd=octet(32'd524288,pos[1:0]);23:wd=octet(32'd128,pos[1:0]);24:wd=octet(32'd524288,pos[1:0]);
    27:wd=octet({first_qos,12'd0,qos_seen},pos[1:0]);
    // A marker is not implemented: bit3 and word30 low15 always zero.
    28:wd=octet({first_miss_tick,first_miss_age,(misses!=0),((&first_miss_age)&&(misses!=0)),1'b0,(|qos_seen),2'b00},pos[1:0]);
    29:wd=octet({first_qos_tick,first_qos_frame[14:0]},pos[1:0]);
    30:wd=octet({first_qos_frame[15],last_miss_frame,15'd0},pos[1:0]);
    default:wd=0;
   endcase end
   DONE:ra={read_idx,read_phase[1:0]};
   default:begin end
  endcase
 end
 always @(posedge clk)begin if(we)scratch[ra]<=wd;rd<=scratch[ra];end
 // Word output is reassembled only when sealed. Index is held by the host
 // journal for 16 clock cycles, then sampled atomically.
 always @(posedge clk)begin
  if(rst)begin idx0<=0;idx1<=0;read_idx<=0;read_phase<=0;read_started<=0;shift<=0;word_data<=0;end
  else begin
   idx0<=word_index;idx1<=idx0;
   if(!sealed_now)begin read_started<=0;read_phase<=0;end
   else if(!read_started||idx1!=read_idx)begin read_idx<=idx1;read_started<=1;read_phase<=0;end
   else if(read_phase<5)begin
    read_phase<=read_phase+1'b1;
    if(read_phase!=0)shift<={shift[23:0],rd};
    if(read_phase==4)word_data<={shift[23:0],rd};
   end
  end
 end
 always @(posedge clk)begin
  if(rst)begin
   state<=IDLE;recording_q<=0;sealed_q<=0;pos<=0;metric<=0;byte_idx<=0;phase<=0;carry<=0;stop_pending<=0;div<=0;ticks<=0;boot<=0;
   frames<=0;video_frames<=0;misses<=0;first_miss_frame<=0;first_fault_frame<=0;first_band_frame<=0;peak_cpu_frame<=0;
   line_no<=0;first_miss_line<=9'h1ff;age<=0;peak_age<=0;first_ctx<=0;
   first_miss_tick<=0;first_qos_tick<=0;first_miss_age<=0;first_qos_frame<=0;last_miss_frame<=0;win_o<=0;win_b<=0;win_g<=0;win_c<=0;last_o<=0;last_b<=0;last_g<=0;peak_b<=0;
   black_total<=0;yellow_total<=0;band_total<=0;run<=0;black_peak<=0;yellow_peak<=0;last_color<=0;faults_seen<=0;first_fault<=0;first_qos<=0;qos_seen<=0;boot_done<=0;verified<=0;sat<=0;
  end else begin
   if(state!=FINAL&&!sealed_now)begin div<=div+1'b1;if((&div)&&!(&ticks))ticks<=ticks+1'b1;if(!boot_done&&game_running)begin boot<=ticks;boot_done<=1;end end
   if(recording_now&&state!=FINAL)begin
    if(!enable)stop_pending<=1;
    if(enable&&!stop_pending)begin
     faults_seen<=faults_seen|faults;
     qos_seen<=qos_seen|qos_detail[15:12];
     if(qos_seen==0&&|qos_detail[15:12])begin first_qos<=qos_detail;first_qos_tick<=ticks;first_qos_frame<=frames;end
     if(first_fault==0&&|faults)begin first_fault<=faults;first_fault_frame<=frames;end
     if(game_running)begin
      if(frame_pulse)begin if(!(&frames))frames<=frames+1'b1;else sat<=1;line_no<=0;end
      else if(line_pulse&&!(&line_no))line_no<=line_no+1'b1;
      if(line_pulse&&line_miss)begin
       if(!(&misses))misses<=misses+1'b1;else sat<=1;
       last_miss_frame<=frames;
       if(misses==0)begin first_miss_frame<=frames;first_miss_line<=line_no;first_ctx<={mem_req,owner,bank,addr};first_miss_tick<=ticks;first_miss_age<=mem_req?age:9'd0;end
      end
      if(!mem_req||mem_done)age<=0;else age<=next_age;
      if(mem_req&&next_age>peak_age)peak_age<=next_age;
      if(video_frame)begin
       if(!(&video_frames))video_frames<=video_frames+1'b1;else sat<=1;
       run<=next_run;last_color<=color;
       if(black_frame)begin if(!(&black_total))black_total<=black_total+1'b1;else sat<=1;if(next_run>black_peak)black_peak<=next_run;end
       if(yellow_frame)begin if(!(&yellow_total))yellow_total<=yellow_total+1'b1;else sat<=1;if(next_run>yellow_peak)yellow_peak<=next_run;end
       if(band_frame)begin if(!(&band_total))band_total<=band_total+1'b1;else sat<=1;if(band_total==0)first_band_frame<=video_frames;end
      end
     end
    end
   end
   case(state)
    IDLE:if(enable&&game_running)begin state<=INIT;pos<=0;ticks<={16'd0,(&div)};verified<=identity_verified;end
    INIT:if(pos==127)begin state<=RUN;recording_q<=1;pos<=0;end else pos<=pos+1'b1;
    RUN:begin
     if(sample)begin win_c<=cnext;win_o<=onext;win_b<=bnext;win_g<=gnext;end
     if(!enable||div==19'd127)begin
      if(cnext!=0)begin
       state<=ACC;metric<=0;byte_idx<=0;phase<=0;carry<=0;last_o<=onext;last_b<=bnext;last_g<=gnext;
       if(bnew_peak)begin peak_b<=bnext;peak_cpu_frame<=frames;end
      end else if(!enable)begin state<=FINAL;pos<=20;end
     end
    end
    ACC:if(!phase)phase<=1;
    else begin
     phase<=0;carry<=add9[8];
     if(byte_idx==2)begin
      if(add9[8])sat<=1;
      byte_idx<=0;carry<=0;
      if(metric==3)begin
       win_c<=0;win_o<=0;win_b<=0;win_g<=0;
       if(stop_pending||!enable)begin state<=FINAL;pos<=20;end else state<=RUN;
      end else metric<=metric+1'b1;
     end else byte_idx<=byte_idx+1'b1;
    end
    FINAL:if(pos==127)begin state<=DONE;recording_q<=0;sealed_q<=1;end else pos<=pos+1'b1;
    default:begin end
   endcase
  end
 end
endmodule
