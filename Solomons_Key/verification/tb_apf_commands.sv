module tb; parameter integer WRONG_CRC=0;
 reg host=0,wr=0,rd=0;reg[31:0] addr=0,data=0;wire[31:0] response;
 integer i;reg [31:0] pp,rp;
 always #6.734 host=~host;
 core_top dut(.clk_74a(host),.clk_74b(host),.bridge_wr(wr),.bridge_rd(rd),
 .bridge_addr(addr),.bridge_wr_data(data),.bridge_rd_data(response),.cont1_key(32'd0),.cont2_key(32'd0));
 defparam dut.io.EXPECTED_CRC=WRONG_CRC ? 32'h00000000 : 32'h16dd0deb;
 task write_word(input [31:0] a,v);
 begin @(negedge host);addr=a;data=v;wr=1;@(negedge host);wr=0;repeat(14)@(negedge host);end endtask
 task read_word(input [31:0] a,output [31:0] v);
 begin @(negedge host);addr=a;rd=1;#1;v=response;@(negedge host);rd=0;end endtask
 task cmd(input[15:0] c,want);integer k;
 begin write_word(32'hf8000000,{16'h434d,c});addr=32'hf8000000;rd=1;#1;k=0;
 while(response[31:16]!==16'h4f4b&&k<100)begin @(negedge host);k=k+1;end
 if(response!=={16'h4f4b,want})$fatal(1,"cmd %h got %h expected %h",c,response,want);
 rd=0;end endtask
 task slot(input[31:0] id,n,input[15:0] want);
 begin write_word(32'hf8000000+pp,id);write_word(32'hf8000000+pp+4,n);cmd(16'h0082,want);end endtask
 initial begin
 repeat(45)@(negedge host);
 read_word(32'hf8000004,pp);read_word(32'hf8000008,rp);
 if(pp!==32'h20||rp!==32'h40)$fatal(1,"invalid relative mailbox pointer");
 $display("PASS actual command handler returns relative pointers");
 cmd(16'h0000,2);cmd(16'h0010,0);
 write_word(32'hf8000020,0);write_word(32'hf8000024,266240);cmd(16'h00b1,16'hffff);cmd(16'h0082,1);
 write_word(32'hf8000020,0);write_word(32'hf8000024,266240);write_word(32'hf8010024,266240);cmd(16'h0082,1);
 slot(1,266240,1);slot(0,266236,1);slot(0,266240,0);
 for(i=0;i<266240;i=i+4)write_word(i,{8'(i),8'(i+1),8'(i+2),8'(i+3)});
 cmd(16'h008f,0);repeat(100)@(negedge host);
 if(WRONG_CRC)begin
  if(!dut.io.error||dut.io.setup_done||!dut.io.reset_game)$fatal(1,"CRC mismatch accepted");
  $display("PASS complete transfer with incorrect expected CRC rejected");$finish;
 end
 if(!dut.io.setup_done||dut.io.error||dut.io.native_board.received!=266240)$fatal(1,"setup not complete");
 cmd(16'h0000,3);cmd(16'h0011,0);repeat(20)@(negedge host);
 if(dut.io.reset_game)$fatal(1,"reset not released");
 cmd(16'h0000,4);cmd(16'h0010,0);slot(0,266240,1);
 $display("PASS synthetic command lifecycle, size/slot guards, delivery and reset");
 $finish;
 end
 initial begin #100000000;$fatal(1,"timeout");end
endmodule


