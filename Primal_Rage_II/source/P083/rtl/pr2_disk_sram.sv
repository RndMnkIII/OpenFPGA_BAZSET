// SPDX-License-Identifier: MIT
// Read-only APF storage window backed by the Pocket's 256 KB asynchronous SRAM.
// Same block protocol as pr2_multislot_window #(READ_ONLY=1), plus SRAM pins.
//  * four 64 KB lines; a sector is served as soon as its words are in SRAM
//  * misses fetch up to 128 sectors (sequential/pack) or 64 (random disk)
//  * sequential disk readers and pack readers get the next line fetched ahead
//  * "fast load" pack: slot 2 holds fixed.bin, a 2048-entry map and copies of
//    the disk extents read when a fight loads, stored in load order. A disk
//    sector found in the map is read from the pack. Not found: normal disk.
`default_nettype none
module pr2_multislot_window #(
  parameter [31:0] BIOS_SECTORS=1024,FIXED_SECTORS=4096,
                   DISK_SECTORS=2112768,META_SECTORS=5,
                   MAP_SECTORS=32,PACK_SECTORS=28442,
  parameter [31:0] BASE=32'h24000000,
  parameter bit READ_ONLY=1
)(
 input wire clk, reset, guest_cancel, media_change,
 input wire [3:0] mounted,
 input wire [31:0] req_encoded,
 input wire media_writable,
 input wire req_valid, req_write,
 output wire req_ready,
 input wire payload_valid,payload_last,
 input wire [31:0] payload_data,
 output wire payload_ready,
 output wire rsp_valid,rsp_last,rsp_error,
 output wire [31:0] rsp_data,
 input wire rsp_ready,
 output wire target_valid,target_write,
 input wire target_ready,target_done,
 input wire [2:0] target_error,
 output wire [15:0] target_id,
 output reg [31:0] target_offset,target_length,
 output wire [31:0] target_bridge,
 input wire bridge_wr,bridge_rd,
 input wire [31:0] bridge_addr,bridge_wdata,
 output wire [31:0] bridge_rdata,
 output wire busy,
 // P081 PSRAM cache behind this window
 input wire l2_hit,l2_hold,l2_wait,input wire [9:0] l2_slot,output wire [13:0] l2_line,output wire l2_lineok,output reg l2_use,
 output reg f_l2,output reg [9:0] f_l2slot,output wire l2_quiet,l2_room,l2_ev,output wire [22:0] l2_evlba,
 output reg [16:0] sram_a, output reg [15:0] sram_q, output reg sram_oe, // sram_oe: FPGA drives dq
 input wire [15:0] sram_d, output reg sram_oe_n, sram_we_n
);
 localparam [22:0] LIM2=FIXED_SECTORS[22:0]+MAP_SECTORS[22:0]+PACK_SECTORS[22:0];
 localparam [22:0] PACK0=FIXED_SECTORS[22:0]+MAP_SECTORS[22:0];
 localparam [3:0] R_IDLE=0,R_SA=1,R_SC=2,R_SD=3,R_LOOK=4,R_CMP=5,R_MISS=6,R_FILL=7,R_SEND=8,R_FAIL=9,R_WAITF=10,R_MAP=11,R_PF=12,R_PF1=13,R_L2=14,R_WAITT=15;
 localparam [1:0] F_IDLE=0,F_CMD=1,F_DATA=2,F_DRAIN=3;
 reg [3:0] rs; reg [1:0] fs;
 wire abort_guest=guest_cancel||media_change;
 function automatic [22:0] limit_of(input [1:0] s);
  case(s) 2'd0:limit_of=BIOS_SECTORS[22:0]; 2'd1:limit_of=DISK_SECTORS[22:0];
          2'd2:limit_of=LIM2; default:limit_of=META_SECTORS[22:0]; endcase
 endfunction

 // ------------------------------------------------ fast-load map
 (* ramstyle="M10K, no_rw_check" *) reg [20:0] map_a[0:2047];
 (* ramstyle="M10K, no_rw_check" *) reg [22:0] map_b[0:2047]; // {len[7:0],pack sector[14:0]}
 reg [20:0] map_aq; reg [22:0] map_bq; reg [10:0] probe,found; reg [3:0] bitn;
 reg map_ok,map_tried;
 always @(posedge clk) begin map_aq<=map_a[probe]; map_bq<=map_b[probe]; end

 // ------------------------------------------------ guest request
 reg [1:0] r_slot; reg [22:0] r_lba; reg r_bad;
 reg [22:0] prev_lba; reg seq; reg [22:0] room;
 reg [1:0] r_line; reg [6:0] r_off; reg r_known;
 wire pack=r_slot==2'd2&&r_lba>=PACK0;
 reg streaming;                                  // last served sector: read ahead from its line
 // ------------------------------------------------ lines
 // Tags {length,slot,start} live in one RAM block and are compared one line at a time.
 reg [3:0] lv; (* ramstyle="M10K, no_rw_check" *) reg [32:0] tags[0:3]; reg [32:0] tagq;
 reg tag_we; reg [1:0] tag_wa; reg [32:0] tag_wd;
 reg [1:0] li; reg [23:0] off; reg same,vq; reg [7:0] lenq; reg pfm;
 wire [7:0] t_len=tagq[32:25]; wire [1:0] t_slot=tagq[24:23]; wire [22:0] t_start=tagq[22:0];
 always @(posedge clk) begin
  if(tag_we) tags[tag_wa]<=tag_wd;
  tagq<=tags[rs==R_PF?r_line:li];
 end
 wire hit=same&&vq&&off[23:7]==0&&{1'b0,off[6:0]}<lenq;
 reg [1:0] victim;
 // ------------------------------------------------ host fetch
 reg [1:0] f_line,f_slot; reg f_map,f_drop,f_pre,f_bad,done_low,prev_wr;
 reg [14:0] rx,got,want;                         // words, 0..16384: received / stored in SRAM
 reg pf_done; reg [1:0] pf_age;

 wire in_window=bridge_addr[31:16]==BASE[31:16];
 wire accept_cmd=fs==F_CMD&&target_ready;
 wire f_active=fs==F_DATA||accept_cmd;
 wire strobe=f_active&&bridge_wr&&!prev_wr&&in_window;
 wire ordered=strobe&&bridge_addr[15:0]=={rx[13:0],2'b00}&&rx<want;

 // ------------------------------------------------ receive FIFO
 (* ramstyle="M10K, no_rw_check" *) reg [31:0] fifo[0:511];
 reg [31:0] fq; reg [9:0] fw,fr; wire [9:0] fcount=fw-fr; wire ffull=fcount[9];
 wire push=ordered&&!f_map&&!ffull;
 always @(posedge clk) begin
  if(push) fifo[fw[8:0]]<=bridge_wdata;
  fq<=fifo[fr[8:0]];
  if(ordered&&f_map) begin
   if(!rx[0]) map_a[rx[11:1]]<=bridge_wdata[20:0]; else map_b[rx[11:1]]<=bridge_wdata[22:0];
  end
 end

 // ------------------------------------------------ SRAM: 55 ns part, 6 clocks (80.8 ns) per halfword
 // P083: address and data registers have no reset, so they fit in the pin cells (SRAM is off in reset)
 localparam [1:0] M_IDLE=0,M_WR=1,M_RD=2,M_TURN=3;
 reg [1:0] ms; reg [2:0] mt; reg half; reg [15:0] sram_dr,lo; reg fq_ok;
 reg [6:0] rp; reg [7:0] issued; reg [31:0] o0,o1; reg [1:0] ocnt; reg cap,cap_half,rd_live;
 wire can_read=rs==R_SEND&&!issued[7]&&(ocnt+{1'b0,rd_live})<2'd2;
 wire pop=rs==R_SEND&&ocnt!=0&&rsp_ready;
 reg [6:0] sent;

 assign req_ready=rs==R_IDLE&&!abort_guest&&!reset;
 assign payload_ready=1'b0;
 assign rsp_valid=((rs==R_SEND&&ocnt!=0)||rs==R_FAIL)&&!abort_guest&&!reset;
 assign rsp_last=rs==R_FAIL||sent==7'd127;
 assign rsp_error=rs==R_FAIL;
 assign rsp_data=rs==R_SEND?o0:32'b0;
 assign target_valid=fs==F_CMD&&!reset;
 assign target_write=1'b0;
 assign target_id={14'b0,f_slot};
 assign target_bridge=BASE;
 assign bridge_rdata=32'b0;
 assign busy=rs!=R_IDLE&&!pfm;

 wire sector_here=(fs==F_IDLE||f_map||f_line!=r_line)||(got[14:7]>{1'b0,r_off});

 // P081: a line held in the PSRAM cache is read from there, up to its end
 // P083: the cache covers the disk and the fast-load pack. One 14-bit line number for both:
 // disk lines 0..15871, pack file lines at 15872 and up.
 wire use_l2=l2_hit&&(r_slot==2'd1||pack);
 assign l2_line=pack?{5'b11111,r_lba[14:6]}:r_lba[19:6];
 assign l2_lineok=pack?r_lba[14:9]!=6'h3f||r_lba[8:6]<3'd4:r_slot==2'd1&&r_lba[22:20]==0&&r_lba[19:15]!=5'h1f;
 assign l2_quiet=rs==R_IDLE&&fs==F_IDLE&&ms==M_IDLE&&!pfm;
 assign l2_room=!fcount[8]&&!ffull;
 assign l2_ev=rs==R_IDLE&&req_valid&&req_ready&&req_encoded[31:30]==2'd1;
 assign l2_evlba=req_encoded[22:0];
 task automatic start_fetch(input [1:0] ln,input [1:0] slot,input [22:0] lba,input [22:0] left,input big,input pre);
  reg [7:0] n;
  begin
   n=big?8'd128:8'd64;
   if(use_l2) n=8'd64-{2'b00,lba[5:0]};
   if(left<{15'b0,n}) n=left[7:0];
   f_l2<=use_l2;f_l2slot<=l2_slot;
   f_line<=ln;f_slot<=slot;f_pre<=pre;f_map<=0;f_drop<=0;f_bad<=0;done_low<=0;rx<=0;got<=0;
   target_offset<={lba,9'b0};target_length<={15'b0,n,9'b0};want<={n,7'b0};
   lv[ln]<=1;tag_we<=1;tag_wa<=ln;tag_wd<={n,slot,lba};
   victim<=ln+2'd1;fs<=F_CMD;
  end
 endtask
 wire [1:0] vict=victim==r_line?victim+2'd1:victim;
 wire [10:0] probe_try=found|(11'd1<<bitn);

 always @(posedge clk) begin
  if(reset) begin
   rs<=R_IDLE;fs<=F_IDLE;lv<=0;prev_wr<=0;l2_use<=0;f_l2<=0;f_l2slot<=0;f_drop<=0;f_pre<=0;f_bad<=0;f_map<=0;
   done_low<=0;rx<=0;got<=0;want<=0;f_line<=0;f_slot<=0;prev_lba<=23'h7fffff;seq<=0;streaming<=0;
   r_slot<=0;r_lba<=0;r_bad<=0;r_line<=0;r_off<=0;r_known<=0;target_offset<=0;target_length<=0;room<=0;
   victim<=0;li<=0;pfm<=0;tag_we<=0;tag_wa<=0;tag_wd<=0;map_ok<=0;map_tried<=0;probe<=0;found<=0;bitn<=0;pf_done<=1;pf_age<=0;
   off<=0;same<=0;vq<=0;lenq<=0;
   fw<=0;fr<=0;ms<=M_IDLE;mt<=0;half<=0;fq_ok<=0;issued<=0;ocnt<=0;cap<=0;cap_half<=0;rd_live<=0;sent<=0;rp<=0;
   sram_oe<=0;sram_oe_n<=1;sram_we_n<=1;sram_dr<=0;lo<=0;o0<=0;o1<=0;
  end else begin
   l2_use<=0;tag_we<=0;prev_wr<=bridge_wr;

   // ---------------------------------------------------------- host side
   if(strobe) begin
    if(ordered&&(f_map||!ffull)) rx<=rx+1'b1; else f_bad<=1;
   end
   if(push) fw<=fw+1'b1;
   case(fs)
    F_CMD: if(target_ready) begin done_low<=!target_done;fs<=F_DATA;end
    F_DATA: begin
     if(!target_done) done_low<=1;
     if(done_low&&target_done) begin
      if(target_error!=0||(strobe&&!ordered)) f_bad<=1;
      fs<=F_DRAIN;
     end
    end
    // every accepted word is in SRAM before the line is judged or reused
    F_DRAIN: if(fw==fr) begin
      fs<=F_IDLE;
      if(f_map) begin map_ok<=!f_bad&&!f_drop&&rx==want;map_tried<=!f_drop;end
      else if(f_drop) lv[f_line]<=0;
      else if(f_bad||rx!=want) lv[f_line]<=0;
     end
    default: ;
   endcase

   // ---------------------------------------------------------- SRAM engine
   fq_ok<=fw!=fr&&!(ms==M_WR&&half&&mt==3'd5); // fq valid one clock after fr/fw settle
   cap<=0;
   sram_dr<=sram_d;
   if(cap) begin
    if(!cap_half) lo<=sram_dr;
    else begin
     rd_live<=0;
     if(rs==R_SEND) begin if(ocnt-{1'b0,pop}==2'd0) o0<={sram_dr,lo}; else o1<={sram_dr,lo}; end
    end
   end
   if(pop) begin sent<=sent+1'b1; if(ocnt==2'd2) o0<=o1; end
   ocnt<=ocnt-{1'b0,pop}+{1'b0,cap&&cap_half&&rs==R_SEND};
   case(ms)
    M_IDLE: begin
     sram_we_n<=1;sram_oe<=0;sram_oe_n<=1;mt<=0;half<=0;
     if(fq_ok) begin
      ms<=M_WR;
      sram_a<={f_line,got[13:0],1'b0};sram_q<=fq[15:0];sram_oe<=1;
     end else if(can_read) begin
      ms<=M_RD;rd_live<=1;issued<=issued+1'b1;rp<=rp+1'b1;
      sram_a<={r_line,r_off,rp,1'b0};sram_oe_n<=0;
     end
    end
    M_WR: begin
     mt<=mt+1'b1;
     sram_we_n<=!(mt<3'd4);
     if(mt==3'd5) begin
      mt<=0;half<=1;
      if(!half) begin sram_a[0]<=1;sram_q<=fq[31:16];end
      else begin got<=got+1'b1;fr<=fr+1'b1;half<=0;ms<=M_IDLE;end
     end
    end
    M_RD: begin
     mt<=mt+1'b1;
     if(mt==3'd5) begin
      cap<=1;cap_half<=half;mt<=0;half<=1;
      if(!half) sram_a[0]<=1;
      else begin half<=0;ms<=M_TURN;sram_oe_n<=1;end
     end
    end
    M_TURN: begin mt<=mt+1'b1;if(mt==3'd1) ms<=M_IDLE;end
   endcase

   // ---------------------------------------------------------- guest side
   pf_age<=(rs==R_IDLE&&!req_valid)?((pf_age==2'd3) ? 2'd3 : pf_age+1'b1):2'd0;
   if(fs!=F_IDLE&&!f_pre) pf_done<=0;
   case(rs)
    R_IDLE: if(req_valid&&req_ready) begin
      r_slot<=req_encoded[31:30];r_lba<=req_encoded[22:0];
      r_bad<=req_write||!mounted[req_encoded[31:30]]||(|req_encoded[29:23])||
             req_encoded[22:0]>=limit_of(req_encoded[31:30]);
      seq<=req_encoded[31:30]!=2'd1||req_encoded[22:0]==prev_lba+23'd1;
      if(req_encoded[31:30]==2'd1) prev_lba<=req_encoded[22:0];
      found<=0;bitn<=4'd10;probe<=11'd1024;
      rs<=req_encoded[31:30]!=2'd1 ? R_LOOK : (map_tried ? R_SA : R_MAP);li<=0;
     end else if(streaming&&!pf_done&&pf_age==2'd3&&fs==F_IDLE&&!abort_guest&&!l2_hold) begin
      pfm<=1;rs<=R_PF;
     end
    // read-ahead candidate: the sector after the line being read
    R_PF: rs<=R_PF1;
    R_PF1: begin
      li<=0;r_lba<=t_start+{15'b0,t_len};r_slot<=t_slot;r_bad<=0;
      if(!lv[r_line]||t_len[5:0]!=0) begin pf_done<=1;pfm<=0;rs<=R_IDLE;end else rs<=R_LOOK;
     end
    // read the map once, before the first disk sector
    R_MAP: if(fs==F_IDLE) begin
      if(map_tried) rs<=R_SA;
      else begin
       f_map<=1;f_l2<=0;f_slot<=2'd2;f_pre<=0;f_drop<=0;f_bad<=0;done_low<=0;rx<=0;got<=0;
       target_offset<={FIXED_SECTORS[22:0],9'b0};target_length<={MAP_SECTORS[22:0],9'b0};
       want<={MAP_SECTORS[7:0],7'b0};fs<=F_CMD;
      end
     end
    // binary search: greatest entry whose start is <= r_lba
    R_SA: rs<=r_bad ? R_FAIL:R_SC;
    R_SC: begin
      if({2'b0,map_aq}<=r_lba) found<=probe;
      if(bitn==0) begin rs<=R_SD;probe<=({2'b0,map_aq}<=r_lba)?probe:found;bitn<=4'd15;end
      else begin probe<=(({2'b0,map_aq}<=r_lba)?probe:found)|(11'd1<<(bitn-4'd1));bitn<=bitn-1'b1;rs<=R_SA;end
     end
    R_SD: if(bitn==4'd15) bitn<=4'd14;           // map_aq/map_bq now belong to the final entry
      else if(bitn==4'd14) begin off<={1'b0,r_lba}-{3'b0,map_aq};lenq<=map_bq[22:15];bitn<=4'd13;end
      else if(!l2_hold) begin
       if(map_ok&&!l2_hit&&!l2_wait&&off[23:8]==0&&off[7:0]<lenq) begin
        r_slot<=2'd2;r_lba<=PACK0+{8'b0,map_bq[14:0]}+{15'b0,off[7:0]};
       end
       rs<=R_LOOK;
      end
    R_LOOK: rs<=r_bad ? R_FAIL : R_L2;           // tag read
    R_L2: begin
      off<={1'b0,r_lba}-{1'b0,t_start};same<=t_slot==r_slot;vq<=lv[li];lenq<=t_len;
      room<=limit_of(r_slot)-r_lba;rs<=R_CMP;
     end
    R_CMP: if(hit&&pfm) begin pf_done<=1;pfm<=0;rs<=R_IDLE;end
      else if(hit) begin
       r_line<=li;r_off<=off[6:0];rs<=R_FILL;l2_use<=1;
       streaming<=(r_slot==2'd1&&seq)||pack;
       if(li!=r_line) pf_done<=0;
      end else if(li!=2'd3) begin li<=li+1'b1;rs<=R_LOOK;end
      else rs<=R_MISS;
    // P083: a line on its way from the card is waited for, but read-ahead never blocks the game
    R_MISS: if(l2_hold||l2_wait) begin if(pfm) begin pfm<=0;rs<=R_IDLE;end end
      else if(pfm) begin
       if(fs==F_IDLE&&room!=0) start_fetch(vict,r_slot,r_lba,room,1'b1,1'b1);
       pf_done<=1;pfm<=0;rs<=R_IDLE;
      end else if(fs==F_IDLE&&!tag_we) begin
       start_fetch(vict,r_slot,r_lba,room,seq||pack,1'b0);li<=vict;rs<=R_WAITT;pf_done<=0;
      end else rs<=R_WAITF;
    R_WAITT: rs<=R_LOOK;                          // tag write lands
    R_WAITF: if(fs==F_IDLE) begin li<=0;rs<=R_LOOK;end
    // P083: a short or failed card fetch is asked for again. The game ignores disk errors and
    // draws whatever was in memory, so an error is only reported for a request that can never work
    R_FILL: if(!lv[r_line]) begin li<=0;rs<=R_LOOK;end
      else if(sector_here&&ms!=M_RD&&!cap&&!rd_live) begin rs<=R_SEND;issued<=0;rp<=0;sent<=0;ocnt<=0;end
    R_SEND: if(pop&&sent==7'd127) rs<=R_IDLE;
    R_FAIL: if(rsp_ready) rs<=R_IDLE;
    default: rs<=R_IDLE;
   endcase

   if(abort_guest) begin
    rs<=R_IDLE;pfm<=0;lv<=0;prev_lba<=23'h7fffff;streaming<=0;ocnt<=0;
    if(fs==F_CMD&&!target_ready) fs<=F_IDLE; else if(fs!=F_IDLE) f_drop<=1;
   end
  end
 end
endmodule
`default_nettype wire
