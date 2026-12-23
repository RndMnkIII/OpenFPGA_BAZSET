`timescale 1ns/1ps
// Real controller + real gfx adapters + JEDEC CL3 pin model with bus-hold (KEEPER).
module tb_gfx;
 reg clk=0,f=0,init=1;always #5.208 clk=~clk;initial begin #7.068;forever #5.208 f=~f;end
 wire init_ok,fault;wire [12:0]a;wire [1:0]ba,dqm;wire [15:0]dq;
 reg [15:0] keep=0;assign (weak1,weak0) dq=keep;always @(dq)if((^dq)!==1'bx)keep=dq; // pad/bus capacitancewire ck,cke,ras,cas,we;
 wire [15:0]bd;wire bv,bo;wire r2,r3,k2,k3;wire [24:1]a2,a3;wire [3:0]l2,l3;
 chasehq_pocket_sdram_cl3_rephase dut(.clk(clk),.clk_fwd(f),.init(init),.runtime_quiesce(1'b0),.runtime_clients_reset(1'b0),
  .runtime_drained(),.runtime_quiesced(),.initialized(init_ok),.fault(fault),.addr0(24'd0),.addr1(24'd0),.addr2(a2),.addr3(a3),
  .din0(16'd0),.wrl0(1'b0),.wrh0(1'b0),.req0(1'b0),.req1(1'b0),.req2(r2),.req3(r3),.ack0(),.ack1(),.ack2(k2),.ack3(k3),
  .len2(l2),.len3(l3),.dout0(),.dout1(),.burst_dout(bd),.burst_dout_valid(bv),.burst_owner(bo),
  .dram_a(a),.dram_ba(ba),.dram_dqm(dqm),.dram_dq(dq),.dram_clk(ck),.dram_cke(cke),.dram_ras_n(ras),.dram_cas_n(cas),.dram_we_n(we));
 chq7_sdram_pin_rw_bfm #(.WORD_COUNT(256),.ALLOW_UNWRITTEN_PATTERN(1'b1)) bfm(.init(init),.initialized(init_ok),.dram_clk(ck),.dram_cke(cke),
  .dram_ras_n(ras),.dram_cas_n(cas),.dram_we_n(we),.dram_a(a),.dram_ba(ba),.dram_dqm(dqm),.dram_dq(dq),.dut_tx_oe(dut.tx_oe));
 reg q2=0,q3=0;reg [17:0]g2=0,g3=0;wire [31:0]d2;wire [63:0]d3;wire v2,v3;
 chasehq_gfx_adapter #(.BASE_WORD(24'h058000),.WORDS(2),.DATA_WIDTH(32)) scn(.clk(clk),.reset(!init_ok),.gfx_req(q2),.gfx_bank(1'b0),.gfx_addr(g2),
  .gfx_data(d2),.gfx_ack(v2),.up_req(r2),.up_addr(a2),.up_len(l2),.up_ack(k2),.up_dout(bd),.up_dout_valid(bv&&!bo));
 chasehq_gfx_adapter #(.BASE_WORD(24'h098000),.WORDS(4),.DATA_WIDTH(64),.ADDR_SCALE_SHIFT(2)) spr(.clk(clk),.reset(!init_ok),.gfx_req(q3),.gfx_bank(1'b0),.gfx_addr(g3),
  .gfx_data(d3),.gfx_ack(v3),.up_req(r3),.up_addr(a3),.up_len(l3),.up_ack(k3),.up_dout(bd),.up_dout_valid(bv&&bo));
 function automatic [15:0] p(input [23:0]w);p=w[15:0]^{w[23:16],w[23:16]}^16'ha53c;endfunction
 integer okt=0,dbl=0,oks=0,shf=0,oth=0;reg [23:0]w;
 initial begin repeat(4)@(negedge clk);init=0;wait(init_ok);repeat(4)@(negedge clk);
  for(integer i=0;i<2000;i++)begin
   g2=$random;q2=1;while(!v2)@(negedge clk);w=24'h058000+{g2,1'b0};
   if(d2==={p(w),p(w+1)})okt++;else if(d2==={p(w+1),p(w+1)})dbl++;else oth++;
   q2=0;repeat(3)@(negedge clk);
   g3=$random;q3=1;while(!v3)@(negedge clk);w=24'h098000+{g3,2'b0};
   if(d3==={p(w),p(w+1),p(w+2),p(w+3)})oks++;else if(d3==={p(w+1),p(w+2),p(w+3),p(w+3)})shf++;else oth++;
   q3=0;repeat(3)@(negedge clk);
  end
  $display("TILES correct=%0d right_half_doubled=%0d | SPRITE_ROWS correct=%0d planes_shifted_last_doubled=%0d | other=%0d fault=%b",okt,dbl,oks,shf,oth,fault);$finish;end
 initial begin #40000000;$fatal(1,"timeout");end
endmodule
