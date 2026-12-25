module p391_psram_shared(input logic clk,rst,input logic [1:0] req,input logic wr,
 input logic side_req,input logic [23:0] side_addr,output wire side_ready,side_done,side_error,output wire [127:0] side_data,
 input logic [23:0] byte_addr,input logic [127:0] din,input logic [15:0] dsn,
 output wire [1:0] ready,done,error,output wire [127:0] dout,output logic [7:0] fault_detail,
 output wire [1:0][5:0] a, inout wire [15:0] dq0,dq1,input wire [1:0] wait_pin,
 output wire [1:0] cp,cre,adv,ce0,ce1,oe,we,ub,lb);
 typedef enum logic [1:0]{BOOT0,BOOT_RESET,BOOT1,RUN} phase_t;
 phase_t phase;
 logic sel,busy,terminal;
 wire er,ed,ee,ef,drive;
 wire [3:0] engine_fault;
 wire [15:0] dq_in=sel?dq1:dq0,dq_out;
 wire [5:0] ea;wire ecp,ecre,eadv,ece0,ece1,eoe,ewe,eub,elb;
 wire engine_rst=rst||phase==BOOT_RESET;
 wire run=phase==RUN;
 wire launch=busy&&req[sel]&&!terminal;
 assign ready={2{run&&!busy&&er&&!terminal&&!ef}};
 assign done=run&&busy&&ed&&!terminal?(sel?2'b10:2'b01):2'b00;
 assign error=terminal?2'b11:((ef||ee)?(sel?2'b10:2'b01):2'b00);
 p391_psram_engine #(.INIT_CYCLES(16000),.ACCESS_CYCLES(12),.RECOVERY_CYCLES(4)) engine(.clk,.rst(engine_rst),.package_select(sel),.req(launch),.wr,.byte_addr({3'b0,byte_addr}),.nbytes(5'd16),.din,.dsn,
  .ready(er),.done(ed),.error(ee),.fault(ef),.fault_detail(engine_fault),.dout,.cram_a(ea),.dq_in,.dq_out,.dq_oe(drive),.cram_wait(wait_pin[sel]),
  .cram_clk(ecp),.cram_cre(ecre),.cram_adv_n(eadv),.cram_ce0_n(ece0),.cram_ce1_n(ece1),.cram_oe_n(eoe),.cram_we_n(ewe),.cram_ub_n(eub),.cram_lb_n(elb));

 wire sa_ready,sa_done,sa_error,sa_drive;
 wire [5:0] sa_a; wire [15:0] sa_dq;
 wire sa_adv,sa_ce0,sa_ce1,sa_oe,sa_we,sa_ub,sa_lb,sa_cp,sa_cre;
 (* preserve *) logic side_legal;
 always_ff @(posedge clk) if(rst)side_legal<=1'b1;else side_legal<=!(&side_addr[22:4]) && side_addr[3:0]==0;
 assign side_ready=run&&!terminal&&!ef&&sa_ready&&!(busy&&!sel)&&!req[0];
 assign side_done=sa_done;
 assign side_error=sa_error || (side_req&&(!run||terminal||!side_legal||req[0]||(busy&&!sel)));

 p480_aligned_read16 side_array(
  .clk,.rst(rst||!run||terminal),.req(side_req&&side_legal),.byte_addr(side_addr),
  .ready(sa_ready),.done(sa_done),.error(sa_error),.dout(side_data),.cram_a(sa_a),
  .dq_in(dq0),.dq_out(sa_dq),.dq_oe(sa_drive),
  .cram_clk(sa_cp),.cram_cre(sa_cre),.cram_adv_n(sa_adv),.cram_ce0_n(sa_ce0),.cram_ce1_n(sa_ce1),
  .cram_oe_n(sa_oe),.cram_we_n(sa_we),.cram_ub_n(sa_ub),.cram_lb_n(sa_lb));
 logic [12:0] side_phase;
 logic [15:0] side_dq_hold;
 logic side_drive_hold;
 always_ff @(posedge clk) begin
  if(rst||!run)begin side_phase<={7'h7f,6'b0};side_dq_hold<=0;side_drive_hold<=0;end
  else begin side_phase<={sa_adv,sa_ce0,sa_ce1,sa_oe,sa_we,sa_ub,sa_lb,sa_a};side_dq_hold<=sa_dq;side_drive_hold<=sa_drive;end
 end
 assign dq0=side_req?(side_drive_hold?side_dq_hold:16'hzzzz):((!sel&&drive)?dq_out:16'hzzzz);

 assign dq1=(sel&&drive)?dq_out:16'hzzzz;
 assign a[0]=side_req?side_phase[5:0]:(!sel?ea:6'b0);
 assign cp[0]=side_req?1'b0:(!sel?ecp:1'b0);assign cre[0]=side_req?1'b0:(!sel?ecre:1'b0);
 assign {adv[0],ce0[0],ce1[0],oe[0],we[0],ub[0],lb[0]}=side_req?side_phase[12:6]:(!sel?{eadv,ece0,ece1,eoe,ewe,eub,elb}:7'h7f);
 assign a[1]=sel?ea:6'b0;
 assign cp[1]=sel?ecp:1'b0;assign cre[1]=sel?ecre:1'b0;
 assign {adv[1],ce0[1],ce1[1],oe[1],we[1],ub[1],lb[1]}=sel?{eadv,ece0,ece1,eoe,ewe,eub,elb}:7'h7f;
 always_ff @(posedge clk)begin
  if(rst)begin phase<=BOOT0;sel<=0;busy<=0;terminal<=0;fault_detail<=0;end
  else if(!terminal)begin
   if(ef||ee)begin terminal<=1;fault_detail[sel*4+:4]<=ef?engine_fault:4'hf;end
   else if(req==2'b11 || (!run && req!=0) || (busy && req[!sel]))begin terminal<=1;fault_detail<=8'hff;end
   else case(phase)
    BOOT0:if(er)begin phase<=BOOT_RESET;sel<=1;end
    BOOT_RESET:phase<=BOOT1;
    BOOT1:if(er)phase<=RUN;
    RUN:if(!busy&&er&&req!=0)begin sel<=req[1];busy<=1;end
        else if(busy&&req==0&&er)busy<=0;
    default:begin terminal<=1;fault_detail<=8'hff;end
   endcase
  end
 end
endmodule

// Aligned immutable 16-byte PSRAM read. Same async pin durations and output
// registration as qualified P478; only data format and control are specialized.
// Data is never consumed before all eight words complete the token handshake.
module p480_aligned_read16(input logic clk,rst,req,input logic [23:0] byte_addr,
 output wire ready,output logic done,output wire error,output logic [127:0] dout,
 output wire [5:0] cram_a,input wire [15:0] dq_in,output wire [15:0] dq_out,output wire dq_oe,
 output wire cram_clk,cram_cre,cram_adv_n,cram_ce0_n,cram_ce1_n,cram_oe_n,cram_we_n,cram_ub_n,cram_lb_n);
 typedef enum logic [3:0]{IDLE,START,ADDR0,ADDR1,HOLD_A,TURN,TURN_EXTRA,ACCESS,RECOVERY,COMPLETE,DROP} state_t;
 state_t state;
 (* preserve *) logic [19:0] line_l;
 logic [2:0] beat;
 logic [3:0] timer;
 wire [22:0] word_now={line_l,beat};
 wire selected=state==ADDR0||state==ADDR1||state==HOLD_A||state==TURN||state==TURN_EXTRA||state==ACCESS;
 assign ready=state==IDLE;
 assign error=1'b0;
 assign cram_a=word_now[21:16];
 assign dq_oe=state==ADDR0||state==ADDR1||state==HOLD_A;
 assign dq_out=word_now[15:0];
 assign cram_adv_n=!(state==ADDR0||state==ADDR1);
 assign cram_ce0_n=!selected||word_now[22];
 assign cram_ce1_n=!selected||!word_now[22];
 assign cram_oe_n=state!=ACCESS;
 assign cram_ub_n=!selected;assign cram_lb_n=!selected;
 assign cram_we_n=1'b1;assign cram_clk=1'b0;assign cram_cre=1'b0;
 always_ff @(posedge clk)begin
  if(rst)begin state<=IDLE;line_l<=0;beat<=0;timer<=0;done<=0;end
  else begin
   done<=0;
   case(state)
    IDLE:if(req)begin line_l<=byte_addr[23:4];beat<=0;state<=START;end
    START:state<=ADDR0;
    ADDR0:state<=ADDR1;
    ADDR1:state<=HOLD_A;
    HOLD_A:state<=TURN;
    TURN:state<=TURN_EXTRA;
    TURN_EXTRA:begin timer<=9;state<=ACCESS;end
    ACCESS:if(timer==0)begin timer<=2;state<=RECOVERY;end else timer<=timer-1'b1;
    RECOVERY:if(timer==0)begin if(beat==7)state<=COMPLETE;else begin beat<=beat+1'b1;state<=START;end end else timer<=timer-1'b1;
    COMPLETE:begin done<=1;state<=DROP;end
    DROP:if(!req)state<=IDLE;
    default:state<=IDLE;
   endcase
  end
 end
 // No reset/clear mux on payload. All eight words are replaced before ACK.
 always_ff @(posedge clk)if(!rst&&state==ACCESS&&timer==0)dout[16*beat+:16]<=dq_in;
endmodule
