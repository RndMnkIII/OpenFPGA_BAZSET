// Bonk KC002 low-RAM subsystem. Parse the frame snapshot once, render one scanline ahead.
`timescale 1ns/1ps
`default_nettype none
module kaneko_kc002_line_sys_all16_shared #(parameter int unsigned SPRITES=1024,parameter int unsigned SDR_AW=25)(
 input wire clk,input wire rst,input wire frame_start,input wire line_start,input wire[9:0] current_y,
 input wire gp2_mode,input wire tier_mode,input wire bw_mode,input wire[17:0] sprite_elements,
 input wire[10:0] sprite_count,input wire[15:0] sprite_xoffs,input wire[15:0] sprite_yoffs,input wire[8:0] visarea_min_y,input wire wide_screen,input wire fliptype,
 input wire[9:0] clip_x0,input wire[9:0] clip_x1,input wire[9:0] clip_y0,input wire[9:0] clip_y1,
 output wire[11:0] ram_addr,input wire[15:0] ram_data,input wire[255:0] regs_flat,
 input wire[SDR_AW:1] rom_base,output wire sdr_req,output wire[SDR_AW:1] sdr_addr,input wire sdr_ack,input wire[63:0] sdr_dout,
 input wire[8:0] rd_x,output wire[13:0] spr_pix,output wire[1:0] spr_prio,output wire busy,output logic[15:0] overrun,
 output logic gp2_line_valid,output wire gp2_panic_cover);
 logic[46:0] tbl[0:SPRITES-1],filter_tbl_q;logic[9:0] tbl_wa,wr_idx;logic tbl_we;wire[9:0] tbl_ra;logic[46:0]tbl_wd;logic[9:0]filter_addr;
 logic par_start;wire par_busy,par_done,par_valid;
 wire[16:0]par_code;wire[5:0]par_colour;wire[1:0]par_prio;
 wire par_flipx,par_flipy;
 wire signed[9:0]par_x,par_y;
 gp2_m1691_panic_title_cover u_panic_cover(.clk(clk),.reset(rst),.gp2_mode(gp2_mode),
 .parse_start(par_start),.parse_done(par_done),.parsed_valid(par_valid),
 .code(par_code),.colour(par_colour),.prio(par_prio),.flipx(par_flipx),.flipy(par_flipy),
 .x(par_x),.y(par_y),.cover_active(gp2_panic_cover));

 wire kc_busy,kc_done,kc_valid,vu_busy,vu_done,vu_valid;
 wire[16:0]kc_code,vu_code;
 wire[5:0]kc_colour,vu_colour;
 wire[1:0]kc_prio,vu_prio;
 wire kc_flipx,kc_flipy,vu_flipx,vu_flipy;
 wire signed[9:0]kc_x,kc_y,vu_x,vu_y;
 wire[11:0]kc_ram_addr,vu_ram_addr;
 assign ram_addr=tier_mode?vu_ram_addr:kc_ram_addr;
 assign par_busy=tier_mode?vu_busy:kc_busy;
 assign par_done=tier_mode?vu_done:kc_done;
 assign par_valid=tier_mode?vu_valid:kc_valid;
 assign par_code=tier_mode?vu_code:kc_code;
 assign par_colour=tier_mode?vu_colour:kc_colour;
 assign par_prio=tier_mode?vu_prio:kc_prio;
 assign par_flipx=tier_mode?vu_flipx:kc_flipx;
 assign par_flipy=tier_mode?vu_flipy:kc_flipy;
 assign par_x=tier_mode?vu_x:kc_x;
 assign par_y=tier_mode?vu_y:kc_y;
 always_ff @(posedge clk)begin if(tbl_we)tbl[tbl_wa]<=tbl_wd;filter_tbl_q<=tbl[filter_addr];tbl_we<=0;if(rst||par_start)wr_idx<=0;else if(par_valid)begin tbl_we<=1;tbl_wa<=wr_idx;tbl_wd<={par_y,par_x,par_flipy,par_flipx,par_prio,par_colour,par_code};wr_idx<=wr_idx+1'b1;end end
 kaneko_kc002_spr #(.SPRITES(SPRITES)) u_kc_parse(.clk(clk),.rst(rst||tier_mode),.start(par_start&&!tier_mode),.busy(kc_busy),.done(kc_done),.ram_addr(kc_ram_addr),.ram_data(ram_data),.regs_flat(regs_flat),.sprite_xoffs(sprite_xoffs),.sprite_yoffs(sprite_yoffs),.visarea_min_y(visarea_min_y),.wide_screen(wide_screen),.fliptype(fliptype),.out_valid(kc_valid),.out_code(kc_code),.out_colour(kc_colour),.out_prio(kc_prio),.out_flipx(kc_flipx),.out_flipy(kc_flipy),.out_x(kc_x),.out_y(kc_y));
 kaneko_vuspr #(.SPRITES(SPRITES)) u_vu_parse(.clk(clk),.rst(rst||!tier_mode),.start(par_start&&tier_mode),.busy(vu_busy),.done(vu_done),.ram_addr(vu_ram_addr),.ram_data(ram_data),.regs_flat(regs_flat),.sprite_xoffs(sprite_xoffs),.sprite_yoffs(sprite_yoffs),.visarea_min_y(visarea_min_y),.wide_screen(wide_screen),.fliptype(fliptype),.out_valid(vu_valid),.out_code(vu_code),.out_colour(vu_colour),.out_prio(vu_prio),.out_flipx(vu_flipx),.out_flipy(vu_flipy),.out_x(vu_x),.out_y(vu_y));
 wire[24:0] dr_rom_addr;wire[0:0][24:0] reqa;wire[0:0][SDR_AW:1] base;wire[0:0][7:0]qd;wire[0:0]ready,sreq,sack;wire[0:0][SDR_AW:1]sa;wire[0:0][63:0]sd;
 assign reqa[0]=dr_rom_addr;assign base[0]=rom_base;assign sack[0]=sdr_ack;assign sd[0]=sdr_dout;
 kaneko_tilerom_all16_shared #(.NREQ(1),.SDR_AW(SDR_AW),.LINES(256),.REQ_W(25)) u_rom(.gp2_mode(gp2_mode),.clk(clk),.rst(rst),.req_addr(reqa),.base_addr(base),.req_data(qd),.port_ready(ready),.sdr_req(sreq),.sdr_addr(sa),.sdr_ack(sack),.sdr_dout(sd));
 assign sdr_req=sreq[0];assign sdr_addr=sa[0];
 logic parsed,front_bank,draw_bank,draw_start,launch_pending;wire draw_busy,draw_done;logic[9:0] draw_y,ready_y;logic ready_valid;wire[15:0] line_word;
 logic [1:0] frame_pipe;
 wire[9:0] frame_last_y=gp2_mode?10'd255:(bw_mode?10'd259:(tier_mode?10'd263:10'd259));
 wire[9:0] next_y=(current_y==frame_last_y)?10'd0:(current_y+1'b1);
 // Scratch prefilter: 1024 resolved sprites remain MAME-ordered in tbl.
// Every line, filter the next-next scanline into the opposite compact BRAM
// while the KC002 renderer consumes the previously filtered scanline.
// Dual BRAM banks ensure the producer never overwrites the consumer list.
logic[46:0] active_list0[0:SPRITES-1],active_list1[0:SPRITES-1];
logic[46:0] active0_q,active1_q;
logic active_read_bank,active_build_bank,ready_bank;
logic[10:0] active_count,filter_count,ready_count;
logic[9:0] filter_scan;
logic[9:0] filter_y,filter_ready_y;
logic filter_ready;
logic pending_late;
logic [9:0] pending_y;
logic pending_bank;
logic [10:0] pending_count;
typedef enum logic[1:0]{F_IDLE,F_PRIME,F_SCAN} fstate_t;
fstate_t fst;
wire[46:0] active_tbl_q=active_read_bank?active1_q:active0_q;
wire signed[10:0] ft_y=$signed(filter_tbl_q[46:37]);
wire signed[10:0] ft_x=$signed(filter_tbl_q[36:27]);
wire signed[10:0] filter_signed_y=$signed({1'b0,filter_y});
wire [16:0] ft_code=filter_tbl_q[16:0];
// Only zero/nonzero is consumed by the prefilter. Check exact multiples
// of the selected tile count, not a complete 17-bit modulo result.
// Exhaustive 17-bit proof against original subtract chains.
wire [5:0] ft_hi=ft_code[16:11];
wire gp2_asia_zero=(ft_code[10:0]==11'd0)&&
 ((ft_hi==6'd0)||(ft_hi==6'd9)||(ft_hi==6'd18)||(ft_hi==6'd27)||(ft_hi==6'd36)||(ft_hi==6'd45)||(ft_hi==6'd54)||(ft_hi==6'd63));
wire gp2_se_zero=(ft_code[10:0]==11'd0)&&
 ((ft_hi==6'd0)||(ft_hi==6'd10)||(ft_hi==6'd20)||(ft_hi==6'd30)||(ft_hi==6'd40)||(ft_hi==6'd50)||(ft_hi==6'd60));
wire gp2_wrapped_zero=(sprite_elements==18'h05000)?gp2_se_zero:gp2_asia_zero;
wire ft_wrapped_zero=gp2_mode?gp2_wrapped_zero:(tier_mode?(ft_code==17'd0):(ft_code==17'd0||ft_code==17'h1e000));
wire filter_keep=(filter_signed_y>=ft_y)&&(filter_signed_y<ft_y+11'sd16)&&
 (ft_x<11'sd320)&&(ft_x+11'sd15>=0)&&(tier_mode||!ft_wrapped_zero);
// The current renderer and queued next line can own BOTH active lists.
 // Do not let the filter overwrite either list on a missed deadline.
 wire draw_inflight=draw_busy||launch_pending||draw_start;
 wire ready_for_next=filter_ready&&filter_ready_y==next_y;
 wire filter_bank_available=!pending_late&&!(draw_inflight&&ready_for_next);
 wire[9:0] two_ahead=(current_y>=frame_last_y-10'd1)?current_y-(frame_last_y-10'd1):(current_y+10'd2);
always_ff @(posedge clk) begin
 active0_q<=active_list0[tbl_ra];
 active1_q<=active_list1[tbl_ra];
 if(fst==F_SCAN && filter_keep)begin
   if(active_build_bank)active_list1[filter_count[9:0]]<=filter_tbl_q;
   else active_list0[filter_count[9:0]]<=filter_tbl_q;
 end
end
kaneko_kc002_line_draw_all16_shared u_draw(.gp2_mode(gp2_mode),.clk(clk),.rst(rst),.tier_mode(tier_mode),.sprite_elements(sprite_elements),.ce(ready[0]),.start(draw_start),.draw_bank(draw_bank),.line_y(draw_y),.sprite_count(active_count),.busy(draw_busy),.done(draw_done),.tbl_addr(tbl_ra),.tbl_data({17'd0,active_tbl_q}),.rom_addr(dr_rom_addr),.rom_data(qd[0]),.clip_x0(clip_x0),.clip_x1(clip_x1),.front_bank(front_bank),.rd_x(rd_x),.rd_word(line_word));
 assign spr_pix=line_word[13:0];assign spr_prio=line_word[15:14];assign busy=par_busy|draw_busy;
 always_ff @(posedge clk)begin
 par_start<=0;draw_start<=0;
 if(rst)begin
   parsed<=0;front_bank<=0;draw_bank<=1;ready_valid<=0;launch_pending<=0;gp2_line_valid<=0;
   overrun<=0;frame_pipe<=0;
   active_read_bank<=0;active_build_bank<=1;active_count<=0;
   filter_count<=0;filter_scan<=0;filter_addr<=0;filter_ready<=0;
   fst<=F_IDLE;pending_late<=0;
 end else begin
   frame_pipe<={frame_pipe[0],frame_start};
   if(frame_start)parsed<=0;
   if(frame_pipe[1])begin par_start<=1;filter_ready<=0;end
   if(par_done)parsed<=1;
   if(draw_done)begin ready_y<=draw_y;ready_valid<=1;end
   if(launch_pending&&!draw_busy)begin draw_start<=1;launch_pending<=0;end
   // Handle a one-line workload spill without dropping the next ready sprite
   // list at a display boundary. Keep the list bank protected from the next
   // builder while waiting for the prior draw to finish.
   if(pending_late&&!draw_inflight)begin
     draw_y<=pending_y;launch_pending<=1;
     active_read_bank<=pending_bank;active_count<=pending_count;
     pending_late<=0;
   end
   // Build one line ahead of the next display slot. Registered 1024-word
   // source table is read once per cycle. Append only sprites crossing
   // that line, preserving increasing MAME RAM index/last-first draw order.
   case(fst)
    F_IDLE:if(line_start && parsed && filter_bank_available)begin
      // Consume the previous ready list at this line boundary and
      // immediately start scanning the following line.  Checking
      // !filter_ready here dropped every other line.
      filter_y<=two_ahead;filter_scan<=0;filter_addr<=0;
      filter_count<=0;
      active_build_bank<=~(filter_ready&&filter_ready_y==next_y ? ready_bank : active_read_bank);
      filter_ready<=0;
      fst<=F_PRIME;
    end
    F_PRIME:begin filter_addr<=1;fst<=F_SCAN;end
    F_SCAN:begin
      if(filter_keep)filter_count<=filter_count+1'b1;
      if(filter_scan==SPRITES-1)begin
        fst<=F_IDLE;filter_ready<=1;filter_ready_y<=filter_y;
        ready_count<=filter_count+(filter_keep?11'd1:11'd0);
        ready_bank<=active_build_bank;
      end else begin filter_scan<=filter_scan+1'b1;filter_addr<=filter_addr+1'b1;end
    end
    default:fst<=F_IDLE;
   endcase
   if(line_start)begin
     // U1704: only a freshly completed scanline may expose KC002 sprite RGB.
     // Missing/late lines retain the front BRAM but MUST be transparent.
     // This output is consumed exclusively by GP2's sprite palette path.
     gp2_line_valid<=gp2_mode && ready_valid && ready_y==current_y;
     if(ready_valid&&ready_y==current_y)begin
       front_bank<=draw_bank;draw_bank<=front_bank;ready_valid<=0;
     end else if(ready_valid)ready_valid<=0;
     if(next_y<=clip_y1&&next_y>=clip_y0&&parsed)begin
       if(filter_ready&&filter_ready_y==next_y)begin
         filter_ready<=0;
         if(!draw_inflight&&!pending_late)begin
           draw_y<=next_y;launch_pending<=1;
           active_read_bank<=ready_bank;active_count<=ready_count;
         end else if(!pending_late)begin
           pending_late<=1;pending_y<=next_y;
           pending_bank<=ready_bank;pending_count<=ready_count;
         end else overrun<=overrun+1'b1;
       end else overrun<=overrun+1'b1;
     end
   end
 end
end
endmodule
`default_nettype wire


// Original Asia PANIC title: five resolved KC002 glyph groups at their
// settled display positions. Frame-coherent containment only, not a fix
// for the underlying BG8 mask corruption. Never modify game RAM or ROM.

// M1711 containment, source-derived triple-instance PANIC stage-title animation.
// Attract logos use only one instance per letter; require >=8 tile records
// for each of the five animated letters and the P group still in title region.
// The original PANIC1 reference becomes bright at frame 2048, P x=171.
// No game RAM/ROM modification. Exact round2/3 hardware parity is open.
module gp2_m1691_panic_title_cover(
 input wire clk,reset,gp2_mode,parse_start,parse_done,parsed_valid,
 input wire [16:0] code,input wire[5:0] colour,input wire[1:0] prio,
 input wire flipx,flipy,input wire signed[9:0] x,y,
 output reg cover_active
);
reg [3:0] n0=0,n1=0,n2=0,n3=0,n4=0;
reg p_inside=0;
wire title_palette=colour==6'd47&&prio==2'd3&&!flipx&&!flipy;
always @(posedge clk) begin
 if(reset||!gp2_mode)begin
  n0<=0;n1<=0;n2<=0;n3<=0;n4<=0;p_inside<=0;cover_active<=0;
 end else begin
  if(parse_start)begin n0<=0;n1<=0;n2<=0;n3<=0;n4<=0;p_inside<=0;end
  else if(parsed_valid&&title_palette)begin
   if(code>=17'd1059&&code<=17'd1130)begin if(!n0[3])n0<=n0+1'b1;if(x<=10'sd170)p_inside<=1;end
   if(code>=17'd987&&code<=17'd1058&&!n1[3])n1<=n1+1'b1;
   if(code>=17'd915&&code<=17'd986&&!n2[3])n2<=n2+1'b1;
   if(code>=17'd645&&code<=17'd716&&!n3[3])n3<=n3+1'b1;
   if(code>=17'd843&&code<=17'd914&&!n4[3])n4<=n4+1'b1;
  end
  if(parse_done)cover_active<=n0[3]&&n1[3]&&n2[3]&&n3[3]&&n4[3]&&p_inside;
 end
end
endmodule
