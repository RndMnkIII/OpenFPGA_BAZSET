 
`timescale 1ns/1ps

module tb_rally2_pocket_sram;
 reg clk=0,rst=1;always #5 clk=~clk;
 reg [23:0] ba=0;
 reg asn=1,ldsn=1,udsn=1,rwn=1;
 reg [15:0] data=0;
 wire [15:0] rd;
 wire dtack,req,wr,busy,ack;
 wire [16:0] addr,pa;
 wire [15:0] din,q;
 wire [1:0] be;
 wire oe_n,we_n,ub_n,lb_n;
 tri [15:0] dq;
 reg [15:0] mem[0:131071];
 assign dq=(!oe_n&&we_n)?mem[pa]:16'bz;
 always @(posedge we_n)if(!rst)begin if(!ub_n)mem[pa][15:8]=dq[15:8];if(!lb_n)mem[pa][7:0]=dq[7:0];end
 kaneko_rally2_pocket_bus d(.clk(clk),.rst(rst),.game_id(3'd4),.eab(ba[23:1]),.ASn(asn),.LDSn(ldsn),.UDSn(udsn),.eRWn(rwn),.oEdb(data),.cpu_space(1'b0),.iEdb(rd),.DTACKn(dtack),
 .rom_ack(1'b0),.rom_dout(64'b0),.vram0_q(16'b0),.vram1_q(16'b0),.spr_q(16'b0),.pal_q(16'b0),.v2r0_q(16'b0),.v2r1_q(16'b0),.sprreg_q(16'b0),.mcu_cpu_q(16'b0),
 .oki0_q(8'b0),.oki1_q(8'b0),.hit_q(16'b0),.in_p1(16'b0),.in_p2(16'b0),.in_system(16'b0),.in_extra(16'b0),.r2_dsw(16'hffff),.r2_wheel_paddle(8'b0),.r2_wheel_dial(8'b0),
 .wram_req(req),.wram_write(wr),.wram_addr(addr),.wram_din(din),.wram_be(be),.wram_busy(busy),.wram_ack(ack),.wram_q(q),
 .hs_req(1'b0),.hs_addr(15'b0),.hs_data(8'b0),.hs_hi(1'b0),.hs_lo(1'b0),.hs_hold(1'b0));
 rally2_pocket_cpu_sram ctl(.clk(clk),.cold_reset(rst),.req(req),.write(wr),.addr(addr),.din(din),.be(be),.busy(busy),.ack(ack),.q(q),.sram_a(pa),.sram_dq(dq),.sram_oe_n(oe_n),.sram_we_n(we_n),.sram_ub_n(ub_n),.sram_lb_n(lb_n));
 reg seen[0:131071];integer i,count=0,tx=0;
 integer request_count=0,ack_count=0;
 always @(posedge clk)begin if(req)request_count<=request_count+1;if(ack)ack_count<=ack_count+1;end
 task mapping(input [23:0] cpu,input [16:0] expected);
 begin ba=cpu;#1;if(!d.s_external||addr!==expected)$fatal(1,"map %h got %h expected %h",cpu,addr,expected);if(seen[addr])$fatal(1,"alias %h",addr);seen[addr]=1;count=count+1;end endtask
 task transaction(input [23:0] cpu,input w,input [1:0] b,input [15:0] dat,input [15:0] expected);
 integer n,oldreq,oldack;
 begin
 @(negedge clk);ba=cpu;asn=0;rwn=!w;udsn=!b[1];ldsn=!b[0];data=dat;
 oldreq=request_count;oldack=ack_count;n=0;
 while(dtack!==1'b0)begin @(negedge clk);n=n+1;if(n>25)$fatal(1,"timeout %h",cpu);end
 if(request_count!=oldreq+1||ack_count!=oldack+1)$fatal(1,"DTACK before durable ACK or duplicate request at %h",cpu);
 if(w&&d.s_scroll_tail&&(d.vram0_we||d.vram1_we))$fatal(1,"duplicate internal scroll write");
 if(!w&&rd!==expected)$fatal(1,"read %h got %h expected %h",cpu,rd,expected);
 repeat(4)begin @(negedge clk);if(dtack!==1'b0||request_count!=oldreq+1)$fatal(1,"hold failure");end
 asn=1;udsn=1;ldsn=1;@(negedge clk);@(negedge clk);
 if(dtack!==1'b1)$fatal(1,"AS release");
 tx=tx+1;
 end endtask
 initial begin
 for(i=0;i<131072;i=i+1)begin seen[i]=0;mem[i]=0;end
 for(i=0;i<32768;i=i+1)mapping(24'h100000+i*2,17'(i));
 for(i=0;i<49152;i=i+1)mapping(24'h310000+i*2,17'(32768+i));
 for(integer ch=0;ch<2;ch=ch+1)
  for(integer pg=0;pg<2;pg=pg+1)begin
   for(i=512;i<2048;i=i+1)
    mapping(24'h502000+ch*24'h080000+pg*4096+i*2,17'(17'h14000+ch*4096+pg*2048+i));
   for(i=0;i<512;i=i+1)begin ba=24'h502000+ch*24'h080000+pg*4096+i*2;#1;if(d.s_external)$fatal(1,"renderer scroll alias");end
  end
 if(count!=88064)$fatal(1,"count");
 ba=24'h110000;#1;if(d.s_external)$fatal(1,"WRAM upper boundary");
 ba=24'h30fffe;#1;if(d.s_external)$fatal(1,"scratch lower boundary");
 ba=24'h328000;#1;if(d.s_external)$fatal(1,"scratch upper boundary");
 // Distinct writes including the physical address bit 16; verify byte lanes and ACK hold.
 repeat(3)@(negedge clk);rst=0;
 transaction(24'h100000,1,3,16'h1357,0);
 transaction(24'h10fffe,1,3,16'h2468,0);
 transaction(24'h310000,1,3,16'h55aa,0);
 transaction(24'h31fffe,1,3,16'h1234,0);
 transaction(24'h320000,1,3,16'habcd,0);
 transaction(24'h327ffe,1,3,16'h4321,0);
 transaction(24'h320000,1,2,16'h7600,0);
 transaction(24'h320000,1,1,16'h0098,0);
 transaction(24'h100000,0,3,0,16'h1357);
 transaction(24'h10fffe,0,3,0,16'h2468);
 transaction(24'h310000,0,3,0,16'h55aa);
 transaction(24'h31fffe,0,3,0,16'h1234);
 transaction(24'h320000,0,3,0,16'h7698);
 transaction(24'h327ffe,0,3,0,16'h4321);
 transaction(24'h502400,1,3,16'ha5b6,0);
 transaction(24'h503ffe,1,3,16'hc7d8,0);
 transaction(24'h582400,1,3,16'h1234,0);
 transaction(24'h583ffe,1,3,16'h5678,0);
 transaction(24'h502400,1,1,16'h00f0,0);
 transaction(24'h502400,0,3,0,16'ha5f0);
 transaction(24'h503ffe,0,3,0,16'hc7d8);
 transaction(24'h582400,0,3,0,16'h1234);
 transaction(24'h583ffe,0,3,0,16'h5678);
 $display("PASS_RALLY2_POCKET_SRAM mapped_words=%0d durable_transactions=%0d physical_a16_verified=1",count,tx);$finish;
 end
endmodule

