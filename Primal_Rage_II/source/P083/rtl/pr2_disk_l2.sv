// P081: 30 MB read cache for the hard disk in the unused part of the Pocket's
// two PSRAMs (graphics memory uses the first 2 MB). It sits between the
// 256 KB SRAM window (pr2_multislot_window) and the APF target port.
//
//   slots 0..255    fighter A   first 8 MB of the picked fighter's file
//   slots 256..511  fighter B
//   slots 512..959  arena, fight effects and music, first in first out
//
// A slot is one 32 KB disk line (64 sectors). A fighter is named by a read in
// its own file or in its part of the select-screen file, so it loads while
// the select and VS screens run. All data are copies of whole disk lines, so
// a wrong guess costs time only, never wrong data.
//
// P083: a miss of the window is fetched as four whole lines. Its own sectors go
// straight on to the window while all four lines are kept in the ring, each
// usable as soon as it is complete. Two readers are followed and the next four
// lines are fetched before they get there. Fighters and other guesses only load
// when the game has not missed for 0.1 s. The fast-load pack is cached too.
//
// clk is the APF bridge clock, clk2 the memory clock; both sides only share
// dual-clock FIFOs, toggles and values that are held while they are read.
`default_nettype none
module pr2_disk_l2 #(parameter [31:0] BASE=32'h24000000, parameter integer LINES_PER_CMD=4,RING=448,PART=256,IDLEB=23)(
 input wire clk,reset,mem_ready,                    // mem_ready: PSRAM initialised (clk synchronous)
 // window side
 input wire w_valid,w_l2,input wire [9:0] w_slot,output wire w_ready,w_done,output wire [2:0] w_error,
 input wire [15:0] w_id,input wire [31:0] w_offset,w_length,input wire w_quiet,w_room,
 output reg inflt,                                  // the queried line is on its way
 output wire hold,                                  // window must not sample q_hit nor start
 input wire [13:0] q_line,input wire q_ok,q_use,output reg q_hit,output reg [9:0] q_slot,
 input wire ev_valid,input wire [22:0] ev_lba,      // one clock per guest disk sector request
 output wire wb_wr,output wire [31:0] wb_addr,wb_data,
 // APF target
 output wire t_valid,input wire t_ready,t_done,input wire [2:0] t_error,
 output wire [15:0] t_id,output wire [31:0] t_offset,t_length,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_wdata,
 // PSRAM auxiliary port
 input wire clk2,reset2,
 output reg aux_req,aux_we,output reg [22:0] aux_addr,output reg [31:0] aux_din,
 input wire aux_done,input wire [31:0] aux_dout
);
 // The cache is only used after the power-on test of its memory has passed.
 reg mem_ok; (* async_reg="true" *) reg ok_m,ok_s; reg enable;
 always @(posedge clk) begin ok_m<=mem_ok;ok_s<=ok_m;enable<=mem_ready&&ok_s&&!reset;end
 // ---------------------------------------------------------------- file map
 // {start sector, end sector, kind, id}: kind 0 fighter (file or its select
 // pictures), 1 arena, 2 fight effects, 3 music/voices.
 localparam integer NR=26;
 reg [45:0] rom[0:31]; reg [45:0] romq; reg [4:0] ri;
 function automatic [45:0] ent(input [20:0] s,input [20:0] e,input [1:0] k,input [1:0] j); ent={s,e,k,j}; endfunction
 integer ii;
 initial begin
  for(ii=0;ii<32;ii=ii+1) rom[ii]=0;
  // the eight fighters: entry index = fighter id
  rom[0]=ent(214318,232394,0,0); rom[1]=ent(363263,388897,0,0); rom[2]=ent(251203,293695,0,0); rom[3]=ent(293695,317337,0,0);
  rom[4]=ent(104832,123251,0,0); rom[5]=ent(317337,341789,0,0); rom[6]=ent(341789,363263,0,0); rom[7]=ent(202068,214318,0,0);
  // the same fighters in the select-screen file (index-8 = id)
  rom[8]=ent(515105,518968,0,0); rom[9]=ent(507090,508852,0,0); rom[10]=ent(508952,510440,0,0); rom[11]=ent(510571,512617,0,0);
  rom[12]=ent(512718,515069,0,0); rom[13]=ent(505164,506984,0,0); rom[14]=ent(522434,524206,0,0); rom[15]=ent(526160,527769,0,0);
  rom[16]=ent(406370,421046,1,0); rom[17]=ent(421046,435398,1,0); rom[18]=ent(435398,448237,1,0); rom[19]=ent(448237,461511,1,0);
  rom[20]=ent(462187,479056,1,0); rom[21]=ent(479056,494654,1,0); rom[22]=ent(496989,504405,2,0); rom[23]=ent(695827,948431,3,0);
 end
 always @(posedge clk) romq<=rom[ri];
 wire [20:0] rs=romq[45:25],re=romq[24:4]; wire [1:0] rk=romq[3:2];

 // --------------------------------------------------------------- directory
 // Which ring slot holds a line: 16384 entries {valid, slot}. Port a: manager, port b: window query.
 wire [9:0] dq_q,dq_m; reg dwe; reg [13:0] dwa; reg [9:0] dwd; reg [13:0] dra;
 pr2_l2_dir dirram(.clk(clk),.we(dwe),.aa(dwe?dwa:dra),.d(dwd),.qa(dq_m),.ab(q_line),.qb(dq_q));
 (* ramstyle="M10K, no_rw_check" *) reg [14:0] rev[0:511];      // {used, line}
 reg [14:0] rvq; reg rwe; reg [8:0] rwa; reg [14:0] rwd; reg [8:0] rra;
 // fighters
 reg pv[0:1]; reg [2:0] pid[0:1]; reg [13:0] pbase[0:1]; reg [8:0] pcnt[0:1],ptot[0:1]; reg mru;

 // query, three clocks after q_line settles
 wire [13:0] ql=q_line; reg [14:0] o0,o1; reg qb;
 always @(posedge clk) begin
  qb<=!q_ok;
  o0<={1'b0,ql}-{1'b0,pbase[0]}; o1<={1'b0,ql}-{1'b0,pbase[1]};
  if(pv[0]&&o0<{6'b0,pcnt[0]}) begin q_hit<=enable;q_slot<={2'b00,o0[7:0]};end
  else if(pv[1]&&o1<{6'b0,pcnt[1]}) begin q_hit<=enable;q_slot<={2'b01,o1[7:0]};end
  else begin q_hit<=enable&&dq_q[9];q_slot<=10'd512+{1'b0,dq_q[8:0]};end
  if(reset||!clr[14]||qb) q_hit<=0;
  rvq<=rev[rra]; if(rwe) rev[rwa]<=rwd;
 end

 // -------------------------------------------------------- event classifier
 reg ev_p; reg [22:0] ev_q; reg [2:0] es; reg [13:0] el;
 reg rep_req; reg [2:0] rep_id; reg [13:0] rep_base; reg [8:0] rep_tot;
 reg [13:0] jc[0:3],je[0:3]; reg jv[0:3]; reg mus;
 reg job_req; reg [1:0] job_s; reg [13:0] job_e;
 localparam [2:0] E_IDLE=0,E_RD=1,E_CMP=2,E_FIL=3,E_DIR=4,E_DIR2=5,E_JOB=6,E_RD2=7;
 reg [2:0] fid;
 wire inr={1'b0,ev_q[19:0]}>=rs&&{1'b0,ev_q[19:0]}<re&&ev_q[22:20]==0;
 wire [13:0] fspan=re[19:6]+{13'b0,|re[5:0]}-rs[19:6];
 wire [3:0] inj; genvar gj; generate for(gj=0;gj<4;gj=gj+1) begin:cov assign inj[gj]=jv[gj]&&el>=jc[gj]&&el<je[gj]; end endgenerate
 // --------------------------------------------------------------- APF engine
 localparam [3:0] A_CLR=0,A_IDLE=1,A_PASS=2,A_PDATA=3,A_REP=4,A_BPICK=5,A_BLOOK=6,A_BL2=7,A_EV=8,A_EV2=9,A_EV3=10,A_BCMD=11,A_BDATA=12,A_BDRN=13,A_HOLD=15;
 reg [3:0] as; reg [14:0] clr; reg low; reg bfight; reg bp; reg [1:0] bj; reg [13:0] bl; reg [2:0] bn,bi;
 reg [8:0] rp,rp0; reg bad; reg [15:0] rx; wire [15:0] want={bn,13'b0}; reg prev_wr; reg [5:0] quiet; reg [15:0] back;
 reg [9:0] pslot;
 // demand: the window's own miss rides on a four line fetch
 reg dem,wdead,wact; reg [5:0] whead; reg [7:0] wsec; reg [2:0] vn,vd1,vd2,vd3; reg [13:0] cdif; reg cact; reg [2:0] hd;
 reg fw_wr; reg [13:0] fw_a; reg [31:0] fw_d;
 reg [13:0] se[0:1]; reg [1:0] sv; reg sw; reg sreq; reg [13:0] sl; reg bstr; reg [IDLEB:0] idle;
 wire [13:0] w_line=w_id[1]?{5'b11111,w_offset[23:15]}:w_offset[28:15];
 wire w_can=enable&&clr[14]&&back==0&&wp==rpb&&(w_id[1:0]==2'd1&&w_offset[31:29]==0&&w_offset[28:17]<12'd3967||w_id[1:0]==2'd2&&w_offset[31:24]==0&&w_offset[23:15]<9'd505);
 wire busyl=as==A_BCMD||as==A_BDATA||as==A_BDRN;
 // the window waits for a line that is on its way (its state is checked long after q_line settles)
 always @(posedge clk) begin
  cdif<=ql-bl;cact<=busyl&&!bp;vd1<=vn;vd2<=vd1;vd3<=vd2;
  hd<={hd[1:0],as>=A_BPICK&&as<=A_EV3};
  inflt<=cact&&q_ok&&cdif[13:2]==0&&{1'b0,cdif[1:0]}<bn&&{1'b0,cdif[1:0]}>=vd3;
 end
 assign hold=as==A_CLR||as==A_HOLD||as==A_REP||(as>=A_BPICK&&as<=A_EV3)||hd!=0;
 assign t_valid=!reset&&((as==A_PASS&&w_valid&&!w_l2)||as==A_BCMD);
 wire bpk=bl[13:9]==5'h1f;
 assign t_id=as==A_BCMD?(bpk?16'd2:16'd1):w_id;
 assign t_offset=as==A_BCMD?(bpk?{8'b0,bl[8:0],15'b0}:{3'b0,bl,15'b0}):w_offset;
 assign t_length=as==A_BCMD?{14'b0,bn,15'b0}:w_length;
 // read engine
 localparam [1:0] Q_IDLE=0,Q_RUN=1,Q_END=2,Q_END2=3;
 reg [1:0] qs; reg [14:0] qn,qw; reg qwr; reg [31:0] qa,qd; reg rtog; reg [22:0] raddr; reg [14:0] rwords;
 wire rd_empty; wire [31:0] rd_word; reg rpop_d; wire rdidle;
 assign w_ready=as==A_PASS&&!w_l2 ? t_ready : as==A_BCMD&&dem&&!wdead&&!w_l2 ? t_ready : (qs==Q_IDLE&&w_valid&&w_l2&&!reset&&enable&&rdidle);
 assign w_done=qs==Q_IDLE||qs==Q_END2 ? (as==A_PDATA||as==A_PASS?t_done:!(as==A_BCMD&&dem||wact)) : 1'b0;
 assign w_error=as==A_PDATA?t_error:3'd0;
 assign wb_wr=as==A_PDATA||as==A_PASS?bridge_wr:qwr||fw_wr;
 assign wb_addr=as==A_PDATA||as==A_PASS?bridge_addr:fw_wr?{BASE[31:16],fw_a,2'b00}:qa;
 assign wb_data=as==A_PDATA||as==A_PASS?bridge_wdata:fw_wr?fw_d:qd;

 // write FIFO: {address, word}
 (* ramstyle="M10K, no_rw_check" *) reg [54:0] wf[0:511]; reg [9:0] wp,wpg; reg [54:0] wq;
 reg [9:0] rpt2,rpg2; (* async_reg="true" *) reg [9:0] rpg_m,rpg_s,wpg_m,wpg_s;
 function automatic [9:0] g2b(input [9:0] g); integer k; begin g2b[9]=g[9]; for(k=8;k>=0;k=k-1) g2b[k]=g2b[k+1]^g[k]; end endfunction
 reg [9:0] rpb; wire [9:0] wfill=wp-rpb;
 wire bstrobe=as==A_BDATA&&bridge_wr&&!prev_wr&&bridge_addr[31:17]==BASE[31:17];
 wire bgood=bstrobe&&bridge_addr[16:0]=={rx[14:0],2'b00}&&rx<want&&!wfill[9]&&enable;
 always @(posedge clk) if(bgood) wf[wp[8:0]]<={(bp ? {2'b0,1'b0,pslot[8:0]}+10'd64+{8'b0,rx[14:13]} : {1'b0,rp0}+10'd576+{8'b0,rx[14:13]}),rx[12:0],bridge_wdata};

 // words of this fetch that are really in PSRAM; a line may be used once all of its words are
 wire [15:0] inmem=rx-{6'b0,wfill}; reg [2:0] lok; wire [8:0] wrel=rx[15:7]-{3'b0,whead};
 reg en_d;
 always @(posedge clk) begin
  dwe<=0;rwe<=0;prev_wr<=bridge_wr;
  rpg_m<=rpg2;rpg_s<=rpg_m;rpb<=g2b(rpg_s);wpg<=wp^(wp>>1);
  quiet<=w_quiet&&!w_valid&&!ev_p&&es==E_IDLE&&qs==Q_IDLE ? (quiet[4]?quiet:quiet+1'b1) : 6'd0;
  if(back!=0) back<=back-1'b1;
  if(!idle[IDLEB]) idle<=idle+1'b1;
  // forward the window's part
  fw_wr<=bgood&&dem&&wact&&!wrel[8]&&wrel[7:0]<wsec;fw_a<={wrel[6:0],rx[6:0]};fw_d<=bridge_wdata;
  if(fw_wr&&fw_a[6:0]==7'h7f&&fw_a[13:7]+7'd1==wsec[6:0]) wact<=0;
  if(!w_valid&&as>=A_EV2&&as<=A_BCMD) wdead<=1;
  // followed readers
  if(q_use&&q_ok) begin
   if(sv[0]&&(q_line+14'd1==se[0]||q_line+14'd2==se[0])) begin sreq<=1;sl<=se[0];se[0]<=se[0]+14'd4;end
   else if(sv[1]&&(q_line+14'd1==se[1]||q_line+14'd2==se[1])) begin sreq<=1;sl<=se[1];se[1]<=se[1]+14'd4;end
  end
  // finished lines become usable one by one
  lok<=inmem[15:13];
  if((as==A_BDATA||as==A_BDRN)&&vn<lok&&vn<bn&&!dwe&&!bad&&enable) begin
   vn<=vn+1'b1;
   if(bp) pcnt[bfight]<=pcnt[bfight]+1'b1;
   else begin dwe<=1;dwa<=bl+{12'b0,vn[1:0]};dwd<={1'b1,rp0+{7'b0,vn[1:0]}};rwe<=1;rwa<=rp0+{7'b0,vn[1:0]};rwd<={1'b1,bl+{12'b0,vn[1:0]}};end
  end
  // events
  if(ev_valid) begin ev_p<=1;ev_q<=ev_lba;end
  case(es)
   E_IDLE: if(ev_p&&enable&&!hold&&!ev_valid&&!job_req) begin ev_p<=0;ri<=0;es<=E_RD2;el<=ev_q[19:6];end
   E_RD2: es<=E_RD;
   E_RD: es<=E_CMP;
   E_CMP: if(ev_p) es<=E_IDLE;                        // a newer request: classify that one
     else if(inr) begin
      if(rk==0) begin ri<={2'b0,ri[2:0]};fid<=ri[2:0];es<=E_FIL;end
      else begin dra<=el;es<=E_DIR;end
     end else if(ri==NR-3) es<=E_IDLE; else begin ri<=ri+1'b1;es<=E_RD2;end
   E_FIL: begin
     if(pv[0]&&pid[0]==fid) begin mru<=0;es<=E_IDLE;end
     else if(pv[1]&&pid[1]==fid) begin mru<=1;es<=E_IDLE;end
     else es<=E_JOB;                                   // romq now holds the fighter's file
    end
   E_DIR: if(!dwe) es<=E_DIR2;                       // the port is free this clock
   E_DIR2: es<=dq_m[9]?E_IDLE:E_JOB;
   E_JOB: begin
     es<=E_IDLE;
     if(rk==0) begin rep_req<=1;rep_id<=fid;rep_base<=rs[19:6];rep_tot<=fspan>PART ? PART[8:0]:fspan[8:0];end
     else begin
      job_e<=rk==3?el+14'd32:re[19:6]+14'd1;
      job_s<=rk==1?2'd0:rk==2?2'd1:{1'b1,mus};
      if(rk==1) job_req<=!inj[0];
      else if(rk==2) job_req<=!inj[1];
      else if(!inj[2]&&!inj[3]) begin job_req<=1;mus<=!mus;end
     end
    end
   default: es<=E_IDLE;
  endcase
  if(job_req) begin jv[job_s]<=1;jc[job_s]<=el;je[job_s]<=job_e;job_req<=0;end

  case(as)
   A_CLR: begin                                       // forget everything
     dwe<=1;dwa<=clr[13:0];dwd<=0;rwe<=1;rwa<=clr[8:0];rwd<=0;clr<=clr+1'b1;
     pv[0]<=0;pv[1]<=0;pcnt[0]<=0;pcnt[1]<=0;jv[0]<=0;jv[1]<=0;jv[2]<=0;jv[3]<=0;rp<=0;rep_req<=0;job_req<=0;sv<=0;sreq<=0;wact<=0;dem<=0;
     if(w_valid) begin as<=A_PASS;low<=0;end else if(clr[14]) as<=A_IDLE;
    end
   A_IDLE: begin
     low<=0;bi<=0;vn<=0;rx<=0;bad<=0;dem<=0;wdead<=0;bp<=0;bstr<=0;wact<=0;
     if(w_valid&&!w_l2) begin
      if(w_can) begin                                 // the waiting window command is a miss, so no cached line is in use here
       dem<=1;bl<=w_line;bn<=LINES_PER_CMD[2:0];whead<=w_offset[14:9];wsec<=w_length[16:9];
       rp0<=rp;rra<=rp;as<=A_EV2;idle<=0;
       sw<=!sw;se[sw]<=w_line+14'd4;sv[sw]<=1;
      end else as<=A_PASS;
     end
     else if(!clr[14]) as<=A_CLR;
     else if(quiet[4]&&w_quiet&&!w_valid&&back==0&&(sreq||idle[IDLEB]&&(rep_req||jv[0]||jv[1]||jv[2]||jv[3]||pcnt[0]!=ptot[0]||pcnt[1]!=ptot[1]))&&wp==rpb&&enable&&es==E_IDLE&&!ev_p) as<=A_HOLD;
    end
   A_HOLD: if(!w_quiet||w_valid) as<=A_IDLE; else as<=rep_req&&!sreq?A_REP:A_BPICK;
   A_REP: begin                                       // new fighter: replace the older one
     rep_req<=0;pv[!mru]<=1;pid[!mru]<=rep_id;pbase[!mru]<=rep_base;pcnt[!mru]<=0;ptot[!mru]<=rep_tot;mru<=!mru;as<=A_IDLE;
    end
   A_BPICK: begin
     bn<=LINES_PER_CMD[2:0];
     if(sreq) begin bstr<=1;sreq<=0;bl<=sl;dra<=sl;as<=sl[13:2]>=12'd3967&&(sl[13:9]!=5'h1f)||sl>14'd16376 ? A_IDLE:A_BLOOK;end
     else if(pv[mru]&&pcnt[mru]!=ptot[mru]) begin bp<=1;bfight<=mru;as<=A_BL2;end
     else if(pv[!mru]&&pcnt[!mru]!=ptot[!mru]) begin bp<=1;bfight<=!mru;as<=A_BL2;end
     else begin
      bj<=jv[2]?2'd2:jv[3]?2'd3:jv[0]?2'd0:2'd1;
      as<=(jv[0]||jv[1]||jv[2]||jv[3])?A_BL2:A_IDLE;
     end
    end
   A_BL2: if(bp) begin
      bl<=pbase[bfight]+{5'b0,pcnt[bfight]};pslot<={1'b0,bfight,pcnt[bfight][7:0]};
      if((ptot[bfight]-pcnt[bfight])<9'd4) bn<={1'b0,ptot[bfight][1:0]-pcnt[bfight][1:0]};
      as<=A_BCMD;
     end else begin
      bl<=jc[bj];dra<=jc[bj];
      if(jc[bj]>=je[bj]) begin jv[bj]<=0;as<=A_IDLE;end else as<=A_BLOOK;
     end
   A_BLOOK: if(!dwe) as<=A_EV;                         // directory read of dra
   A_EV: if(dq_m[9]) begin                             // already here
      if(bstr) as<=A_IDLE; else begin jc[bj]<=bl+1'b1;as<=A_BL2;end
     end else begin rp0<=rp;rra<=rp;as<=A_EV2;if(!bstr) jc[bj]<=bl+14'd4;end
   A_EV2: as<=A_EV3;
   A_EV3: begin                                       // empty the oldest four ring slots
     if(rvq[14]) begin dwe<=1;dwa<=rvq[13:0];dwd<=0;end
     rwe<=1;rwa<=rra;rwd<=0;rra<=rra+1'b1;bi<=bi+1'b1;
     if(bi==3'd3) begin rp<=rp>=RING-4 ? 9'd0:rp+9'd4;as<=A_BCMD;end else as<=A_EV2;
    end
   A_BCMD: begin if(t_ready) begin low<=!t_done;as<=A_BDATA;wact<=dem&&!wdead&&w_valid;end end
   A_BDATA: begin
     if(bstrobe) begin if(bgood) begin wp<=wp+1'b1;rx<=rx+1'b1;end else bad<=1;end
     if(!t_done) low<=1;
     if(low&&t_done) begin if(t_error!=0) bad<=1;as<=A_BDRN;end
    end
   A_BDRN: if(wp==rpb&&!fw_wr) begin
      wact<=0;                                         // a short fetch: the window sees too few words and retries
      if(bad||!enable||rx!=want) begin back<=16'hffff;as<=A_IDLE;end
      else if(vd3==bn) as<=A_IDLE;
     end
   A_PASS: if(!w_valid) as<=clr[14]?A_IDLE:A_CLR; else if(t_ready) begin low<=!t_done;as<=A_PDATA;idle<=0;end
   A_PDATA: begin if(!t_done) low<=1;if(low&&t_done) as<=clr[14]?A_IDLE:A_CLR;end
   default: as<=A_IDLE;
  endcase
  en_d<=enable;
  if(reset||(en_d&&!enable)) begin clr<=0; if(as!=A_PASS&&as!=A_PDATA&&as!=A_BDATA) as<=A_CLR; else if(as==A_BDATA) bad<=1; es<=E_IDLE;ev_p<=0;rep_req<=0;job_req<=0;end
  if(!enable) begin wp<=0;wpg<=0;end
  if(reset) begin
   as<=A_CLR;wp<=0;wpg<=0;rx<=0;low<=0;quiet<=0;back<=0;bad<=0;mru<=0;idle<=0;dem<=0;wdead<=0;wact<=0;fw_wr<=0;sv<=0;sw<=0;sreq<=0;vn<=0;bstr<=0;rp0<=0;lok<=0;mus<=0;ri<=0;bn<=0;bi<=0;bp<=0;bj<=0;
   ptot[0]<=0;ptot[1]<=0;rep_req<=0;job_req<=0;prev_wr<=0;
  end
 end

 // cached line -> window, paced like bridge writes
 (* async_reg="true" *) reg rdn_m,rdn_s; reg rdntog; assign rdidle=rdn_s==rtog;
 always @(posedge clk) begin
  qwr<=0;rdn_m<=rdntog;rdn_s<=rdn_m;rpop_d<=0;
  case(qs)
   Q_IDLE: if(w_ready&&w_valid&&w_l2) begin
      qs<=Q_RUN;qn<=w_length[16:2];qw<=0;rtog<=!rtog;
      raddr<={w_slot+10'd64,w_offset[14:2]};rwords<=w_length[16:2];
     end
   Q_RUN: if(qw==qn) qs<=Q_END;
     else if(!rd_empty&&w_room&&!qwr&&!rpop_d) begin rpop_d<=1;qwr<=1;qa<={BASE[31:16],qw[13:0],2'b00};qd<=rd_word;qw<=qw+1'b1;end
   Q_END: if(rdidle) qs<=Q_END2;
   Q_END2: qs<=Q_IDLE;
  endcase
  if(!enable) begin rtog<=0;rpop_d<=0;if(qs!=Q_IDLE) qs<=qs==Q_END2?Q_IDLE:Q_END2;end   // memory lost: end the transfer short, the window drops it
  if(reset) begin qs<=Q_IDLE;rtog<=0;qwr<=0;rpop_d<=0;qn<=0;qw<=0;end
 end
 // read FIFO (clk2 -> clk), show-ahead
 (* ramstyle="M10K, no_rw_check" *) reg [31:0] rf[0:255]; reg [8:0] fw2,fwg2,fr1,frg1; (* async_reg="true" *) reg [8:0] fwm,fws,frm,frs;
 function automatic [8:0] g2b9(input [8:0] g); integer k; begin g2b9[8]=g[8]; for(k=7;k>=0;k=k-1) g2b9[k]=g2b9[k+1]^g[k]; end endfunction
 reg [31:0] rfq; reg [1:0] rfok; wire [8:0] fr1n=fr1+{8'b0,rpop_d};
 assign rd_word=rfq; assign rd_empty=rfok!=2'd2;
 always @(posedge clk) begin
  fwm<=fwg2;fws<=fwm;rfq<=rf[fr1[7:0]];
  if(rpop_d) begin fr1<=fr1+1'b1;rfok<=0;end
  else if(g2b9(fws)!=fr1) begin if(rfok!=2'd2) rfok<=rfok+1'b1;end else rfok<=0;
  frg1<=fr1^(fr1>>1);
  if(reset||!enable) begin fr1<=0;frg1<=0;rfok<=0;end
 end

 // ------------------------------------------------------------ memory side
 (* async_reg="true" *) reg rt_m,rt_s; reg ract; reg [22:0] ra2; reg [14:0] rl2; reg [2:0] m2; reg turn;
 reg [8:0] frb2; reg [9:0] wpb2; reg [1:0] wqv; reg [9:0] wfp; reg [54:0] nx; reg nxv;
 localparam [2:0] M2_I=0,M2_W=1,M2_R=2,M2_TW=3,M2_TR=4,M2_BAD=5,M2_TC=6,M2_TD=7;
 // test: one word in every 4 KB, written over the whole area, then read back
 reg [12:0] tc; reg tgo,tph,tlast; reg [31:0] aq,tq; reg [3:0] tne; wire [31:0] tpat={tc,3'b101,~tc,3'b010}; wire [22:0] tadr={tc,tc[9:0]^10'h2a5};
 wire [8:0] rfill=fw2-frb2;
 always @(posedge clk2) begin
  aq<=aux_dout;tq<=tpat;tne<={aq[31:24]!=tq[31:24],aq[23:16]!=tq[23:16],aq[15:8]!=tq[15:8],aq[7:0]!=tq[7:0]};
  wpg_m<=wpg;wpg_s<=wpg_m;wpb2<=g2b(wpg_s);frm<=frg1;frs<=frm;frb2<=g2b9(frs);
  rt_m<=rtog;rt_s<=rt_m;wq<=wf[wfp[8:0]];rpg2<=rpt2^(rpt2>>1);fwg2<=fw2^(fw2>>1);
  // one word waits in nx, so a write follows the last one without a gap
  if(!nxv) begin
   if(wqv==2'd2) begin nx<=wq;nxv<=1;wfp<=wfp+1'b1;wqv<=0;end
   else wqv<=wpb2!=wfp?wqv+1'b1:2'd0;
  end
  if(!ract&&rt_s!=rdntog&&m2==M2_I) begin ract<=1;ra2<=raddr;rl2<=rwords;end
  case(m2)
   M2_I: if(ract&&rl2==0) begin ract<=0;rdntog<=rt_s;end
     // P083: reads now run while the card delivers. A waiting card word always goes first, or its FIFO overflows
     else if(ract&&!nxv&&rfill<9'd250) begin m2<=M2_R;aux_req<=1;aux_we<=0;aux_addr<=ra2;end
     else if(nxv) begin m2<=M2_W;aux_req<=1;aux_we<=1;aux_addr<=nx[54:32];aux_din<=nx[31:0];nxv<=0;end
   M2_W: if(aux_done) begin
      rpt2<=rpt2+1'b1;
      if(nxv&&!ract) begin aux_addr<=nx[54:32];aux_din<=nx[31:0];nxv<=0;end else begin aux_req<=0;m2<=M2_I;end
     end
   M2_R: if(aux_done) begin
      rf[fw2[7:0]]<=aux_dout;fw2<=fw2+1'b1;ra2<=ra2+1'b1;rl2<=rl2-1'b1;
      if(rl2!=15'd1&&!nxv&&rfill<9'd250) aux_addr<=ra2+1'b1; else begin aux_req<=0;m2<=M2_I;end
     end
   M2_TW: if(!tgo) begin aux_req<=1;aux_we<=1;aux_addr<=tadr;aux_din<=tpat;tgo<=1;end
     else if(aux_done) begin aux_req<=0;tgo<=0;tc<=tc+1'b1;if(&tc) begin tc<=13'd512;m2<=M2_TR;end end
   M2_TR: if(!tgo) begin aux_req<=1;aux_we<=0;aux_addr<=tadr;tgo<=1;end
     else if(aux_done) begin aux_req<=0;tgo<=0;tph<=0;m2<=M2_TC;end
   M2_TC: begin tph<=1;tlast<=&tc;if(tph) begin tph<=0;m2<=M2_TD;end end      // aq/tq settle, compare in four parts
   M2_TD: begin tph<=1;if(tph) begin tc<=tc+1'b1;if(tne!=0) m2<=M2_BAD;else if(tlast) begin mem_ok<=1;m2<=M2_I;end else m2<=M2_TR;end end
   M2_BAD: mem_ok<=0;
   default: m2<=M2_I;
  endcase
  if(reset2) begin
   m2<=M2_TW;tc<=13'd512;tgo<=0;mem_ok<=0;aux_req<=0;aux_we<=0;ract<=0;rdntog<=0;rpt2<=0;rpg2<=0;fw2<=0;fwg2<=0;wqv<=0;wfp<=0;nxv<=0;
  end
 end
endmodule
`default_nettype wire

// 16384 x 10, port a read/write, port b read
`default_nettype none
module pr2_l2_dir(input wire clk,we,input wire [13:0] aa,ab,input wire [9:0] d,output wire [9:0] qa,qb);
`ifdef VERILATOR
 reg [9:0] m[0:16383]; reg [9:0] a,b; assign qa=a; assign qb=b;
 always @(posedge clk) begin a<=m[aa];b<=(we&&aa==ab)?10'h2aa:m[ab];if(we) m[aa]<=d;end
`else
 altsyncram #(.operation_mode("BIDIR_DUAL_PORT"),.width_a(10),.widthad_a(14),.numwords_a(16384),.width_b(10),.widthad_b(14),.numwords_b(16384),
  .lpm_type("altsyncram"),.intended_device_family("Cyclone V"),.ram_block_type("M10K"),.outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),
  .address_reg_b("CLOCK0"),.indata_reg_b("CLOCK0"),.wrcontrol_wraddress_reg_b("CLOCK0"),.width_byteena_a(1),.width_byteena_b(1),
  .read_during_write_mode_mixed_ports("DONT_CARE"),.power_up_uninitialized("FALSE"))
 ram(.clock0(clk),.address_a(aa),.data_a(d),.wren_a(we),.q_a(qa),.address_b(ab),.data_b(10'b0),.wren_b(1'b0),.q_b(qb),
  .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),.byteena_a(1'b1),.byteena_b(1'b1),.clock1(1'b1),.clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),.eccstatus(),.rden_a(1'b1),.rden_b(1'b1));
`endif
endmodule
`default_nettype wire
