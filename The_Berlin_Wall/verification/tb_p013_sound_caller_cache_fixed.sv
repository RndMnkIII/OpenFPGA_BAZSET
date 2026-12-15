// Uses exact original sound subroutine bytes loaded from private game ROM.
// Synthetic caller and autovector ISR exist only in this simulation.
module tb;
reg clk=0;always #10 clk=~clk;
reg rst=1;wire[23:1] wa;wire odd,err,as_n,uds,lds,rw,p1,p2;
wire[2:0] fc;wire[15:0] wd;wire[23:0] a={wa,1'b0};
wire active=!as_n&&(!uds||!lds),iack=!as_n&&fc==7;
wire selected,ready,init;wire[15:0] wrd;
wire[16:0]sa;wire[15:0]sdout;wire dqoe,oe,we,ub,lb;
reg[15:0] mem[0:32767];reg[31:0] rom[0:1605631];
wire[15:0]sdin=(!oe&&we)?mem[sa]:16'h0;
always @(posedge we)if(dqoe)begin if(!ub)mem[sa][15:8]=sdout[15:8];if(!lb)mem[sa][7:0]=sdout[7:0];end
bw_pocket_wram wram(clk,rst,a,as_n,uds,lds,rw,wd,selected,ready,wrd,init,sa,sdin,sdout,dqoe,oe,we,ub,lb);
reg [15:0] fetch;
integer calls=0,returns=0,irqs=0,reads=0,cycles=0,seed=2053,bsr_entries=0,correct_hi=0,correct_lo=0;
reg [2:0] level=0;reg seen=0,ackseen=0;
function automatic [15:0] fixture(input [23:0] a);begin
 fixture=a[1]?rom[a[20:2]][15:0]:rom[a[20:2]][31:16];
 case(a)
  0:fixture=16'h0020;2:fixture=16'hdfa4;4:fixture=0;6:fixture=16'h0080;
  24'h70:fixture=0;24'h72:fixture=16'h1000;24'h74:fixture=0;24'h76:fixture=16'h1000;
  24'h80:fixture=16'h46fc;
  24'h82:fixture=16'h2000;
  24'h84:fixture=16'h207c;
  24'h86:fixture=16'h0020;
  24'h88:fixture=16'h3500;
  24'h8a:fixture=16'h227c;
  24'h8c:fixture=16'h0020;
  24'h8e:fixture=16'h3510;
  24'h90:fixture=16'h20bc;
  24'h92:fixture=16'h0020;
  24'h94:fixture=16'h3520;
  24'h96:fixture=16'h12bc;
  24'h98:fixture=16'h0001;
  24'h9a:fixture=16'h33fc;
  24'h9c:fixture=16'hd303;
  24'h9e:fixture=16'h0020;
  24'ha0:fixture=16'h3520;
  24'ha2:fixture=16'h3e3c;
  24'ha4:fixture=16'h0009;
  24'ha6:fixture=16'h263c;
  24'ha8:fixture=16'h341f;
  24'haa:fixture=16'h0000;
  24'hac:fixture=16'h223c;
  24'hae:fixture=16'h7d1f;
  24'hb0:fixture=16'h0000;
  24'hb2:fixture=16'h4eb9;
  24'hb4:fixture=16'h0002;
  24'hb6:fixture=16'h8a38;
  24'hb8:fixture=16'h60ca;
  24'h1000:fixture=16'h48e7;24'h1002:fixture=16'hfffe;
  24'h1004:fixture=16'h4cdf;24'h1006:fixture=16'h7fff;
  24'h1008:fixture=16'h4e73;
  24'h800400:fixture=(reads%3==1)?16'h00f1:16'h00f9;
  default:;
 endcase
end endfunction

always @* fetch=fixture(a);
wire [15:0] rd=selected?wrd:(romsel?romword:fetch);
wire romsel=a<24'h040000;
wire romready,romreq;
wire [15:0] romword; wire [25:1] romaddr;
reg [63:0] romline=0; reg romack=0; reg [25:1] pending;
reg [1:0] rstate=0;reg [5:0] delay_count=0;
integer waitseed=7651,waits=0;
berlinwall_68000_rom0_cache #(.SDR_AW(25)) cache(.clk_sys(clk),.reset(rst),.cpu_req(romsel&&active&&rw),.cpu_rom_byte_addr(a[17:0]),.cpu_ready(romready),.cpu_word(romword),.sdr_req(romreq),.sdr_addr(romaddr),.sdr_ack(romack),.sdr_dout(romline));
always @(posedge clk)begin
 romack<=0;
 if(rst)rstate<=0;
 else case(rstate)
  0:if(romreq)begin pending<=romaddr;delay_count<=6+($urandom(waitseed)%29);rstate<=1;end
  1:if(delay_count!=0)delay_count<=delay_count-1'b1;
    else begin
     for(int j=0;j<4;j++)begin
      begin reg [15:0] tmp;tmp=fixture({pending[23:1],1'b0}+2*j);romline[j*16+:16]<={tmp[7:0],tmp[15:8]};end
     end
     waits++;romack<=1;rstate<=2;
    end
  2:if(!romreq)rstate<=0;
 endcase
end
wire dtack=!(active&&!iack&&(selected?ready:(romsel?romready:1'b1)));
berlinwall_m68k_socket #(.CLK_SYS_HZ(49218750)) cpu(.clk_sys(clk),.reset(rst||!init),.pause(1'b0),.read_data(rd),.dtack_n(dtack),.ipl_n(~level),.vpa_n(!iack),.word_address(wa),.write_data(wd),.as_n(as_n),.uds_n(uds),.lds_n(lds),.read_n(rw),.function_code(fc),.cpu_phi1(p1),.cpu_phi2(p2),.diag_addr_error(err),.diag_addr_lsb(odd));
reg cache_hold_seen=0;reg [23:0] cache_hold_addr;reg [15:0] cache_hold_word;
integer held_reads=0;
always @(posedge clk)begin
 if(rst||!active||!rw||!romsel)cache_hold_seen<=0;
 else if(!cache_hold_seen&&romready)begin cache_hold_seen<=1;cache_hold_addr<=a;cache_hold_word<=romword;held_reads++;end
 else if(cache_hold_seen&&a==cache_hold_addr&&(!romready||romword!==cache_hold_word))
   $fatal(1,"ROM ACK DATA LOST addr=%h old=%h ready=%b new=%h",a,cache_hold_word,romready,romword);
end
reg [63:0] hist[0:1023];integer count=0;reg [23:0] lastpc;
always @(posedge clk)begin
 if(!rst&&init)begin
  cycles++;
  if(!iack)ackseen<=0;
  if(iack&&!ackseen)begin ackseen<=1;level<=0;irqs++;end
  else if(level==0&&cycles%16001==0&&calls>1)level<=($urandom(seed)&1)?4:5;
  if(!active||dtack)seen<=0;
  else if(!seen)begin
   seen<=1;hist[count%1024]={a,fc,rw,uds,lds,2'b00,rw?rd:wd,16'd0};count++;
   if(rw&&fc==6)lastpc=a;
   if(rw&&romsel&&rd!==fixture(a))$fatal(1,"cache word mismatch %h %h %h",a,rd,fixture(a));
   if(rw&&fc==6&&a==24'h28f08)calls++;
   if(rw&&fc==6&&a==24'h28d68)bsr_entries++;
   if(!rw&&a==24'h20df98&&wd==16'h0002)correct_hi++;
   if(!rw&&a==24'h20df9a&&wd==16'h8a7a)correct_lo++;
   if(rw&&fc==6&&a==24'hB8)returns++;
   if(rw&&a==24'h800400)reads++;
  end
  if(cpu.u_cpu.enT1&&cpu.u_cpu.Nanod.abl2Pren && (cpu.u_cpu.Ird==16'h48e7||cpu.u_cpu.Ird==16'h4cdf) && cpu.u_cpu.excUnit.dbin==0)begin
    $display("ZERO MOVEM MASK Ird=%h Irc=%h Ir=%h lastpc=%h micro=%h bus=%h data=%h",cpu.u_cpu.Ird,cpu.u_cpu.Irc,cpu.u_cpu.Ir,lastpc,cpu.u_cpu.microAddr,a,rd);
  end
  if(err)begin
   $display("FAULT addr=%h phase=%d calls=%d returns=%d irqs=%d", {wa,odd},cycles,calls,returns,irqs);
   for(int j=0;j<1024;j++)$display("%h",hist[(count+j)%1024]);
   $fatal(1,"CPU original sound routine fault");
  end
  if(returns>=800)begin if(calls<600||bsr_entries<600||correct_hi<600||correct_lo<600)$fatal(1,"missing actual caller coverage"); $display("PASS original caller BSR 028A76 plus sound MOVEM/MULU/DBRA/RTS returns=%d calls=%d interrupts=%d status_reads=%d wait_transactions=%d BSR=%d exact_return_hi=%d exact_return_lo=%d held_reads=%d",returns,calls,irqs,reads,waits,bsr_entries,correct_hi,correct_lo,held_reads);$finish;end
 end
end
initial begin $readmemh("private_rom/berlwall_words.hex",rom);repeat(10)@(negedge clk);rst=0;end
initial begin #1200000000;$fatal(1,"timeout calls=%d returns=%d irqs=%d pc=%h",calls,returns,irqs,lastpc);end
endmodule



