// Bonk KC002 low-RAM subsystem. Parse the frame snapshot once, render one scanline ahead.
`timescale 1ns/1ps
`default_nettype none
module kaneko_kc002_line_sys #(parameter int unsigned SPRITES=1024,parameter int unsigned SDR_AW=25)(
 input wire clk,input wire rst,input wire frame_start,input wire line_start,input wire[9:0] current_y,
 input wire[10:0] sprite_count,input wire[15:0] sprite_xoffs,input wire[15:0] sprite_yoffs,input wire[8:0] visarea_min_y,input wire wide_screen,input wire fliptype,
 input wire[9:0] clip_x0,input wire[9:0] clip_x1,input wire[9:0] clip_y0,input wire[9:0] clip_y1,
 output wire[11:0] ram_addr,input wire[15:0] ram_data,input wire[255:0] regs_flat,
 input wire[SDR_AW:1] rom_base,output wire sdr_req,output wire[SDR_AW:1] sdr_addr,input wire sdr_ack,input wire[63:0] sdr_dout,
 input wire[8:0] rd_x,output wire[13:0] spr_pix,output wire[1:0] spr_prio,output wire busy
`ifdef BW_SIM_DIAGNOSTICS
 ,output logic[15:0] overrun
`endif
 );
 logic[46:0] tbl0[0:SPRITES-1],tbl1[0:SPRITES-1],filter_tbl_q0,filter_tbl_q1;
 logic table_read_bank,table_write_bank,table_pending;
 wire[46:0] filter_tbl_q=table_read_bank?filter_tbl_q1:filter_tbl_q0;
 wire table_promote=line_start && current_y>=240 && table_pending;logic[9:0] tbl_wa,wr_idx;logic tbl_we;wire[9:0] tbl_ra;logic[46:0]tbl_wd;logic[9:0]filter_addr;
 logic par_start;wire par_busy,par_done,par_valid;wire[16:0]par_code;wire[5:0]par_colour;wire[1:0]par_prio;wire par_flipx,par_flipy;wire signed[9:0]par_x,par_y;
 always_ff @(posedge clk)begin
  if(tbl_we) begin
   if(table_write_bank)tbl1[tbl_wa]<=tbl_wd;else tbl0[tbl_wa]<=tbl_wd;
  end
  filter_tbl_q0<=tbl0[filter_addr];filter_tbl_q1<=tbl1[filter_addr];
  tbl_we<=0;
  if(rst||par_start)wr_idx<=0;
  else if(par_valid)begin tbl_we<=1;tbl_wa<=wr_idx;tbl_wd<={par_y,par_x,par_flipy,par_flipx,par_prio,par_colour,par_code};wr_idx<=wr_idx+1'b1;end
 end
 kaneko_kc002_spr #(.SPRITES(SPRITES)) u_parse(.clk(clk),.rst(rst),.start(par_start),.busy(par_busy),.done(par_done),.ram_addr(ram_addr),.ram_data(ram_data),.regs_flat(regs_flat),.sprite_xoffs(sprite_xoffs),.sprite_yoffs(sprite_yoffs),.visarea_min_y(visarea_min_y),.wide_screen(wide_screen),.fliptype(fliptype),.out_valid(par_valid),.out_code(par_code),.out_colour(par_colour),.out_prio(par_prio),.out_flipx(par_flipx),.out_flipy(par_flipy),.out_x(par_x),.out_y(par_y));
 wire[24:0] dr_rom_addr;wire[0:0][24:0] reqa;wire[0:0][SDR_AW:1] base;wire[0:0][7:0]qd;wire[0:0]ready,sreq,sack;wire[0:0][SDR_AW:1]sa;wire[0:0][63:0]sd;
 assign reqa[0]=dr_rom_addr;assign base[0]=rom_base;assign sack[0]=sdr_ack;assign sd[0]=sdr_dout;
 kaneko_tilerom_sync_tags #(.NREQ(1),.SDR_AW(SDR_AW),.LINES(256),.REQ_W(25)) u_rom(.clk(clk),.rst(rst),.req_addr(reqa),.base_addr(base),.req_data(qd),.port_ready(ready),.sdr_req(sreq),.sdr_addr(sa),.sdr_ack(sack),.sdr_dout(sd));
 assign sdr_req=sreq[0];assign sdr_addr=sa[0];
 logic parsed,front_bank,draw_bank,draw_start,launch_pending;wire draw_busy,draw_done;logic[9:0] draw_y,ready_y;logic ready_valid;wire[15:0] line_word;
 logic [1:0] frame_pipe;
 wire[9:0] next_y=(current_y==10'd259)?10'd0:(current_y+1'b1);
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
logic front_valid;
typedef enum logic[1:0]{F_IDLE,F_PRIME,F_SCAN} fstate_t;
fstate_t fst;
wire[46:0] active_tbl_q=active_read_bank?active1_q:active0_q;
wire signed[10:0] ft_y=$signed(filter_tbl_q[46:37]);
wire signed[10:0] ft_x=$signed(filter_tbl_q[36:27]);
wire signed[10:0] filter_signed_y=$signed({1'b0,filter_y});
wire [16:0] ft_code=filter_tbl_q[16:0];
wire [16:0] ft_wrapped=(ft_code>=17'h1e000)?ft_code-17'h1e000:ft_code;
wire filter_keep=(filter_signed_y>=ft_y)&&(filter_signed_y<ft_y+11'sd16)&&
 (ft_x<11'sd320)&&(ft_x+11'sd15>=0)&&(ft_wrapped!=0);
wire[9:0] two_ahead=(current_y>=10'd258)?current_y-10'd258:(current_y+10'd2);
always_ff @(posedge clk) begin
 active0_q<=active_list0[tbl_ra];
 active1_q<=active_list1[tbl_ra];
 if(fst==F_SCAN && filter_keep)begin
   if(active_build_bank)active_list1[filter_count[9:0]]<=filter_tbl_q;
   else active_list0[filter_count[9:0]]<=filter_tbl_q;
 end
end
kaneko_kc002_line_draw u_draw(.clk(clk),.rst(rst),.ce(ready[0]),.start(draw_start),.draw_bank(draw_bank),.line_y(draw_y),.sprite_count(active_count),.busy(draw_busy),.done(draw_done),.tbl_addr(tbl_ra),.tbl_data({17'd0,active_tbl_q}),.rom_addr(dr_rom_addr),.rom_data(qd[0]),.clip_x0(clip_x0),.clip_x1(clip_x1),.front_bank(front_bank),.rd_x(rd_x),.rd_word(line_word));
 assign spr_pix=front_valid?line_word[13:0]:14'd0;assign spr_prio=front_valid?line_word[15:14]:2'd0;assign busy=par_busy|draw_busy;
 always_ff @(posedge clk)begin
 par_start<=0;draw_start<=0;
 if(rst)begin
   parsed<=0;table_read_bank<=0;table_write_bank<=1;table_pending<=0;front_bank<=0;draw_bank<=1;ready_valid<=0;launch_pending<=0;
   
`ifdef BW_SIM_DIAGNOSTICS
 overrun<=0;
`endif
 frame_pipe<=0;
   active_read_bank<=0;active_build_bank<=1;active_count<=0;
   filter_count<=0;filter_scan<=0;filter_addr<=0;filter_ready<=0;
   fst<=F_IDLE;front_valid<=0;
 end else begin
   frame_pipe<={frame_pipe[0],frame_start};
   // Parse the preceding captured v224 snapshot into the inactive table.
   // Do not disrupt the currently visible y224-239 lines. Promote only
   // in vertical blank, when the old table no longer belongs on-screen.
   if(frame_pipe[1]) begin par_start<=1;table_write_bank<=~table_read_bank;end
   if(par_done) table_pending<=1;
   if(table_promote)begin
     table_read_bank<=table_write_bank;table_pending<=0;parsed<=1;
     filter_ready<=0;fst<=F_IDLE;
   end
   if(draw_done)begin ready_y<=draw_y;ready_valid<=1;end
   if(launch_pending&&!draw_busy)begin draw_start<=1;launch_pending<=0;end
   // Build one line ahead of the next display slot. Registered 1024-word
   // source table is read once per cycle. Append only sprites crossing
   // that line, preserving increasing MAME RAM index/last-first draw order.
   case(fst)
    F_IDLE:if(line_start && parsed && !table_promote)begin
      // Consume the previous ready list at this line boundary and
      // immediately start scanning the following line.  Checking
      // !filter_ready here dropped every other line.
      filter_y<=two_ahead;filter_scan<=0;filter_addr<=0;
      filter_count<=0;
      active_build_bank<=~(filter_ready&&filter_ready_y==next_y && !draw_busy&&!launch_pending ? ready_bank : active_read_bank);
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
   if(table_promote)begin filter_ready<=0;fst<=F_IDLE;end
   if(line_start)begin
     if(ready_valid&&ready_y==current_y)begin
       front_bank<=draw_bank;draw_bank<=front_bank;ready_valid<=0;front_valid<=1;
     end else begin front_valid<=0; if(ready_valid)ready_valid<=0; end
     if(next_y<=clip_y1&&next_y>=clip_y0&&parsed)begin
       if(filter_ready&&filter_ready_y==next_y)begin
         filter_ready<=0;
         if(!draw_busy&&!launch_pending)begin
           draw_y<=next_y;launch_pending<=1;
           active_read_bank<=ready_bank;active_count<=ready_count;
         end else begin
`ifdef BW_SIM_DIAGNOSTICS
 overrun<=overrun+1'b1;
`endif
 end
       end else begin
`ifdef BW_SIM_DIAGNOSTICS
 overrun<=overrun+1'b1;
`endif
 end
     end
   end
 end
end
endmodule
`default_nettype wire
