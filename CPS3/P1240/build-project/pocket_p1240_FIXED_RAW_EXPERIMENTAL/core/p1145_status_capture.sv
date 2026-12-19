// Passive, single-session diagnostics. Stable snapshot after enable falls.
// No RAM or gameplay feedback; all event inputs must be synchronous to game clock.
module p1145_status_capture #(parameter [31:0] BUILD=32'd1147)(
 input wire clk,rst,enable,game_running,frame_pulse,line_pulse,line_miss,
 input wire cpu_ce,cpu_stall,gfx_wait,mem_req,mem_done,
 input wire [2:0] owner,input wire [1:0] bank,input wire [25:0] addr,
 input wire [4:0] faults,input wire [31:0] rom_crc,rom_bytes,observed_crc,
 input wire video_frame,black_frame,yellow_frame,
 input wire identity_verified,
 output reg recording,sealed,
 input wire [4:0] word_index,output reg [31:0] word_data
);
 reg [39:0] offered,blocked,graphics;
 reg [31:0] frames,misses,crc,bytes,observed;
 reg verified;
 reg [39:0] elapsed;
 reg [9:0] boot_div;
 reg [25:0] boot_ticks;
 reg boot_done;
 reg [20:0] frame_blocked,peak_blocked,last_blocked;
 reg [23:0] peak_blocked_at;
 always @(posedge clk)begin
  if(rst)begin boot_div<=0;boot_ticks<=0;boot_done<=0;end
  else if(!boot_done)begin
   if(game_running)boot_done<=1;
   else if(!(&boot_ticks))begin boot_div<=boot_div+1'b1;if(&boot_div)boot_ticks<=boot_ticks+1'b1;end
  end
 end
 always @(posedge clk)begin
  if(rst)begin frame_blocked<=0;peak_blocked<=0;last_blocked<=0;peak_blocked_at<=0;end
  else if(enable&&game_running)begin
   if(frame_pulse)begin
    last_blocked<=frame_blocked;
    if(frame_blocked>peak_blocked)begin peak_blocked<=frame_blocked;peak_blocked_at<=frames[23:0];end
    frame_blocked<=(cpu_ce&&cpu_stall)?21'd1:21'd0;
   end else if(cpu_ce&&cpu_stall&&!(&frame_blocked))frame_blocked<=frame_blocked+1'b1;
  end
 end
 reg [23:0] video_frames,dark_peak_at,yellow_peak_at;
 reg [15:0] dark_total,dark_run,dark_peak,yellow_total,yellow_run,yellow_peak;
 reg [8:0] line_no,first_line;
 reg [22:0] first_frame;
 reg [31:0] first_ctx,peak_ctx;
 reg [15:0] age,peak;
 reg [23:0] peak_frame,first_fault_frame;
 reg [4:0] first_fault_type;
 reg [7:0] flags;
 reg first_fault,frame_seen;
 wire [31:0] ctx={mem_req,owner,bank,addr};
 wire [15:0] next_age=(&age)?age:age+1'b1;
 always @(posedge clk)begin
  if(rst)begin recording<=0;sealed<=0;offered<=0;blocked<=0;graphics<=0;frames<=0;misses<=0;crc<=0;bytes<=0;observed<=0;verified<=0;elapsed<=0;video_frames<=0;dark_total<=0;dark_run<=0;dark_peak<=0;dark_peak_at<=0;yellow_total<=0;yellow_run<=0;yellow_peak<=0;yellow_peak_at<=0;line_no<=0;first_line<=9'h1ff;first_frame<=0;first_ctx<=0;peak_ctx<=0;age<=0;peak<=0;peak_frame<=0;first_fault_frame<=0;first_fault_type<=0;flags<=0;first_fault<=0;frame_seen<=0;end
  else if(enable&&!recording&&!sealed&&game_running)begin
   recording<=1;offered<=0;blocked<=0;graphics<=0;frames<=0;misses<=0;crc<=rom_crc;bytes<=rom_bytes;observed<=observed_crc;verified<=identity_verified;elapsed<=0;video_frames<=0;dark_total<=0;dark_run<=0;dark_peak<=0;dark_peak_at<=0;yellow_total<=0;yellow_run<=0;yellow_peak<=0;yellow_peak_at<=0;line_no<=0;first_line<=9'h1ff;first_frame<=0;first_ctx<=0;peak_ctx<=0;age<=0;peak<=0;peak_frame<=0;first_fault_frame<=0;first_fault_type<=0;flags<=0;first_fault<=0;frame_seen<=0;
  end else if(recording)begin
   flags[4:0]<=flags[4:0]|faults;
   if(!first_fault&&|faults)begin first_fault<=1;first_fault_frame<=frames[23:0];first_fault_type<=faults;end
   if(!enable)begin recording<=0;sealed<=1;end
   else if(game_running)begin
    if(!(&elapsed))elapsed<=elapsed+1'b1;
    if(video_frame)begin
     if(!(&video_frames))video_frames<=video_frames+1'b1;
     if(black_frame)begin
      if(!(&dark_total))dark_total<=dark_total+1'b1;
      if(!(&dark_run))begin dark_run<=dark_run+1'b1;if(dark_run>=dark_peak)begin dark_peak<=dark_run+1'b1;dark_peak_at<=video_frames;end end
     end else dark_run<=0;
     if(yellow_frame)begin
      if(!(&yellow_total))yellow_total<=yellow_total+1'b1;
      if(!(&yellow_run))begin yellow_run<=yellow_run+1'b1;if(yellow_run>=yellow_peak)begin yellow_peak<=yellow_run+1'b1;yellow_peak_at<=video_frames;end end
     end else yellow_run<=0;
    end
    if(cpu_ce&&!(&offered))offered<=offered+1'b1;
    if(cpu_ce&&cpu_stall&&!(&blocked))blocked<=blocked+1'b1;
    if(gfx_wait&&!(&graphics))graphics<=graphics+1'b1;
    if((&offered)||(&blocked)||(&graphics)||(&frames)||(&misses))flags[6]<=1;
    if(frame_pulse)begin if(!(&frames))frames<=frames+1'b1;line_no<=0;frame_seen<=1;end
    else if(line_pulse&&!(&line_no))line_no<=line_no+1'b1;
    if(line_pulse&&line_miss)begin
     flags[5]<=1;if(!(&misses))misses<=misses+1'b1;
     if(misses==0)begin first_frame<=frame_pulse?23'(frames+1'b1):frames[22:0];first_line<=frame_pulse?9'd0:!frame_seen?9'h1ff:line_no;first_ctx<=ctx;end
    end
    if(mem_req)begin
     if(&next_age)flags[7]<=1;
     if(next_age>peak)begin peak<=next_age;peak_ctx<=ctx;peak_frame<=frames[23:0];end
    end
    if(!mem_req||mem_done)age<=0;else age<=next_age;
   end
   else age<=0;
  end
 end
 // Host selects one word only after synchronized sealed; hold payload until config reset.
 always @* begin
  case(word_index)
   0:word_data=32'h32545a42; // BZT2
   1:word_data=BUILD;
   2:word_data=crc;
   3:word_data=frames;
   4:word_data=offered[31:0];
   5:word_data=blocked[31:0];
   6:word_data=graphics[31:0];
   7:word_data={flags,graphics[39:32],blocked[39:32],offered[39:32]};
   8:word_data=misses;
   9:word_data={first_frame,first_line};
   10:word_data=first_ctx;
   11:word_data={16'd0,peak};
   12:word_data=peak_ctx;
   13:word_data={8'd0,peak_frame};
   14:word_data={3'd0,first_fault_type,first_fault_frame};
   15:word_data=bytes;
   16:word_data=observed;
   17:word_data=elapsed[31:0];
   18:word_data={23'd0,verified,elapsed[39:32]};
   19:word_data={8'd0,video_frames};
   20:word_data={dark_total,dark_peak};
   21:word_data={yellow_total,yellow_peak};
   22:word_data={8'd0,dark_peak_at};
   23:word_data={8'd0,yellow_peak_at};
   24:word_data=32'd96000000; // nominal P1122 game clock
   25:word_data={21'd0,(&yellow_peak),(&yellow_total),(&dark_peak),(&dark_total),(&video_frames),(&elapsed),5'd2};
   26:word_data={5'd0,boot_done,boot_ticks};
   27:word_data={11'd0,peak_blocked};
   28:word_data={8'd0,peak_blocked_at};
   29:word_data={11'd0,last_blocked};
   30:word_data={11'd0,frame_blocked};
   default:word_data=0;
  endcase
 end
endmodule
