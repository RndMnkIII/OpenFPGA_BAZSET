`timescale 1ns/1ps
// P031 hardware boot recovery: single external tri-state; config and array
// protocol are independent of WAIT. Every die must pass distinct data patterns.
module p391_psram_engine #(
 parameter integer INIT_CYCLES=12000, ACCESS_CYCLES=9, RECOVERY_CYCLES=3
)(input logic clk,rst,req,wr,input wire package_select,input logic [26:0] byte_addr,input logic [4:0] nbytes,
 input logic [127:0] din,input logic [15:0] dsn,output wire ready,done,error,output logic fault,output logic [3:0] fault_detail,
 output wire [127:0] dout,output wire [21:16] cram_a,input wire [15:0] dq_in,output wire [15:0] dq_out,output wire dq_oe,input logic cram_wait,
 output wire cram_clk,cram_cre,cram_adv_n,cram_ce0_n,cram_ce1_n,cram_oe_n,cram_we_n,cram_ub_n,cram_lb_n);
 localparam logic [15:0] BCR=16'h9d1f;
 localparam logic [127:0] PAT0=128'h96a53c69_5aa5c33c_1234fedc_55aa33cc;
 localparam logic [127:0] PAT1=~PAT0;
 typedef enum logic [4:0]{PWR,WPRE,WSET,WRITE,WLATCH,WGAP,APRE,AADDR,AHOLD,ATURN,AREAD,AGAP,
  RPRE,RADDR,RWAIT,RGAP,SELF_START,SELF_WR,SELF_WGAP,SELF_RD,SELF_RGAP,READY,FAIL} state_t;
 state_t st;
 logic [15:0] t;logic die,config_read,config_done,self_index,attempted_config;
 logic [5:0] ca;
 logic cre,adv,ce0,ce1,oe,we,ub,lb,drive;
 logic [15:0] data;
 wire [5:0] aa;
 wire acl,acr,aadv,ace0,ace1,aoe,awe,aub,alb,ar,ad,ae,adoe;
 wire [15:0] adata;
 wire [127:0] result;
 wire self_req=(st==SELF_WR||st==SELF_RD);
 wire self_write=(st==SELF_WR);
 wire [26:0] self_addr=self_index?27'h800100:27'h000100;
 wire [127:0] self_data=self_index?PAT1:PAT0;
 p031_async_array_split #(.INIT_CYCLES(0),.ACCESS_CYCLES(ACCESS_CYCLES),.RECOVERY_CYCLES(RECOVERY_CYCLES)) array_u(
  .clk,.rst(rst||!config_done||fault),.package_select,.req((st==READY)?req:self_req),.wr((st==READY)?wr:self_write),
  .byte_addr((st==READY)?byte_addr:self_addr),.nbytes((st==READY)?nbytes:5'd16),
  .din((st==READY)?din:self_data),.dsn((st==READY)?dsn:16'h0000),
  .ready(ar),.done(ad),.error(ae),.dout(result),.cram_a(aa),.dq_in(dq_in),.dq_oe(adoe),.dq_out(adata),.cram_wait,
  .cram_clk(acl),.cram_cre(acr),.cram_adv_n(aadv),.cram_ce0_n(ace0),.cram_ce1_n(ace1),
  .cram_oe_n(aoe),.cram_we_n(awe),.cram_ub_n(aub),.cram_lb_n(alb));
 assign ready=(st==READY)&&ar&&!fault;
 assign done=(st==READY)&&ad;assign error=(st==READY)&&ae;
 assign dout=result;assign cram_clk=1'b0;
 // Registered physical phase decode: avoid LUT transition hazards and keep
 // DQ/enable/address/control mutually aligned. Physical phase is delayed one
 // memory edge. ACCESS_CYCLES=9 still gives >=8 edges of OE assertion
 // before the array controller captures the read, with OE held another edge.
 logic [13:0] pin_phase;
 logic pin_drive;
 logic [15:0] pin_data;
 always_ff @(posedge clk) begin
  if(rst)begin pin_phase<={1'b0,1'b1,1'b1,1'b1,1'b1,1'b1,1'b1,1'b1,6'b0};pin_drive<=0;pin_data<=0;end
  else begin
   pin_phase<=config_done&&!fault?{acr,aadv,ace0,ace1,aoe,awe,aub,alb,aa}:{cre,adv,ce0,ce1,oe,we,ub,lb,ca};
   pin_drive<=config_done&&!fault?adoe:drive;
   pin_data<=config_done&&!fault?adata:data;
  end
 end
 assign {cram_cre,cram_adv_n,cram_ce0_n,cram_ce1_n,cram_oe_n,cram_we_n,cram_ub_n,cram_lb_n,cram_a}=pin_phase;
 assign dq_out=pin_data;assign dq_oe=pin_drive;
 always_comb begin
  ca=0;cre=0;adv=1;ce0=1;ce1=1;oe=1;we=1;ub=1;lb=1;drive=0;data=0;
  case(st)
   WPRE,WSET,WRITE,WLATCH:begin
    cre=1;ca=6'b001000;drive=1;data=BCR;
    if(st!=WPRE)begin ce0=die;ce1=!die;end
    adv=(st==WPRE||st==WLATCH);we=(st!=WRITE);
   end
   RPRE,RADDR,RWAIT:begin
    cre=1;ca=6'b001000;
    if(st!=RPRE)begin ce0=die;ce1=!die;end
    adv=(st!=RADDR);oe=(st!=RWAIT);ub=0;lb=0;
   end
   APRE,AADDR,AHOLD,ATURN,AREAD:begin
    if(st!=APRE)begin ce0=die;ce1=!die;end
    adv=(st!=AADDR);drive=(st==APRE||st==AADDR||st==AHOLD);oe=(st!=AREAD);ub=0;lb=0;
   end
   default:;
  endcase
 end
 always_ff @(posedge clk)begin
  if(rst)begin st<=PWR;t<=0;die<=0;config_read<=0;config_done<=0;fault<=0;self_index<=0;attempted_config<=0;fault_detail<=0;end
  else begin
   t<=t+1'b1;
   case(st)
    PWR:if(t==INIT_CYCLES-1)begin config_done<=1;self_index<=0;st<=SELF_START;t<=0;end
    WPRE:if(t==2)begin st<=WSET;t<=0;end
    WSET:if(t==2)begin st<=WRITE;t<=0;end
    WRITE:if(t==8)begin st<=WLATCH;t<=0;end
    WLATCH:if(t==2)begin st<=WGAP;t<=0;end
    WGAP:if(t==3)begin st<=APRE;t<=0;end
    APRE:if(t==2)begin st<=AADDR;t<=0;end
    AADDR:if(t==2)begin st<=AHOLD;t<=0;end
    AHOLD:begin st<=ATURN;t<=0;end
    ATURN:begin st<=AREAD;t<=0;end
    AREAD:if(t==8)begin st<=AGAP;t<=0;end
    AGAP:if(t==3)begin
      t<=0;
      if(!config_read)st<=RPRE;
      else if(!die)begin die<=1;config_read<=0;st<=WPRE;end
      else begin config_done<=1;self_index<=0;st<=SELF_START;end
    end
    RPRE:if(t==2)begin st<=RADDR;t<=0;end
    RADDR:if(t==2)begin st<=RWAIT;t<=0;end
    RWAIT:if(t==8)begin t<=0;
      if(dq_in!==BCR)begin st<=FAIL;fault<=1;fault_detail<=die?4'h2:4'h1;end
      else begin config_read<=1;st<=RGAP;end
    end
    RGAP:if(t==3)begin st<=APRE;t<=0;end
    SELF_START:if(ar)begin st<=SELF_WR;t<=0;end
    SELF_WR:if(ad)begin
      t<=0;if(ae)begin fault<=1;st<=FAIL;fault_detail<=self_index?4'h6:4'h5;end else st<=SELF_WGAP;
    end
    SELF_WGAP:if(ar&&t>=2)begin
      t<=0;if(self_index)begin self_index<=0;st<=SELF_RD;end
      else begin self_index<=1;st<=SELF_WR;end
    end
    SELF_RD:if(ad)begin
      t<=0;
      if(ae||result!==self_data)begin
       if(!attempted_config)begin
        attempted_config<=1;config_done<=0;config_read<=0;die<=0;self_index<=0;st<=WPRE;
       end else begin fault<=1;st<=FAIL;fault_detail<=self_index?4'h4:4'h3;end
      end else st<=SELF_RGAP;
    end
    SELF_RGAP:if(ar&&t>=2)begin
      t<=0;if(self_index)st<=READY;else begin self_index<=1;st<=SELF_RD;end
    end
    READY:t<=0;
    FAIL:begin t<=0;fault<=1;end
    default:begin st<=FAIL;fault<=1;fault_detail<=4'hf;end
   endcase
   if((st==SELF_START||st==SELF_WR||st==SELF_RD||st==SELF_WGAP||st==SELF_RGAP)&&t==16'd1023)begin fault<=1;st<=FAIL;fault_detail<=self_index?4'h8:4'h7;end
  end
 end
endmodule

