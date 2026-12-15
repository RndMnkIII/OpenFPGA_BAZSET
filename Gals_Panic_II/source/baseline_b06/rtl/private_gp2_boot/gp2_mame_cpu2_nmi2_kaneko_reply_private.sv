// GP2 PRIVATE MAME-EMULATION BOOT CANDIDATE, not original PCB MCU firmware.
// MAME galpani2_mcu_nmi2() invokes galpani2_write_kaneko(MAIN) on CPU2 NMI2
// after its queued jobs; preserve RAM-test pattern guard and physical P0 path.
// Not genuine Kaneko NEC MCU firmware or PCB electrical proof.
module gp2_mame_cpu2_nmi2_kaneko_reply_private #(
 parameter BAD_IGNORE_RAMTEST=0
)(
 input wire clk,rst,active,rom_loaded,download,run_request,
 output wire rd_req,output wire[15:0]rd_word,input wire rd_ack,
 input wire[15:0]rd_data,output wire wr_req,output wire[15:0]wr_word,
 output reg[15:0]wr_data,output wire[1:0]wr_be,input wire wr_ack,
 output reg done,skipped,output wire busy
);
localparam IDLE=0,READ=1,READ_WAIT=2,READ_LOW=3,
 WRITE=4,WRITE_WAIT=5,WRITE_LOW=6,FINISH=7;
reg[2:0]state=IDLE;
reg[2:0]idx=0;
reg pattern_found=0;
wire enabled=active&&rom_loaded&&!rst&&!download;
assign busy=(state!=IDLE);
assign rd_req=state==READ || state==READ_WAIT;
assign wr_req=state==WRITE || state==WRITE_WAIT;
assign rd_word={13'd0,idx};
assign wr_word={13'd0,idx};
assign wr_be=2'b11;
always @*begin
 case(idx)
 0:wr_data=16'h4b41; // KA
 1:wr_data=16'h4e45; // NE
 2:wr_data=16'h4b4f; // KO
 default:wr_data=16'h0000;
 endcase
end
function automatic is_pattern(input[7:0]b);
begin is_pattern=(b==8'hff)||(b==8'h55)||(b==8'haa)||
 (b==8'hdd)||(b==8'hbb)||(b==8'h99);end
endfunction
wire scan_bad=is_pattern(rd_data[15:8]) ||
 ((idx!=3) && is_pattern(rd_data[7:0]));
always @(posedge clk)begin
 if(!enabled)begin
  state<=IDLE;idx<=0;pattern_found<=0;done<=0;skipped<=0;
 end else begin
  done<=0;
  case(state)
   IDLE:if(run_request)begin idx<=0;pattern_found<=0;skipped<=0;state<=READ;end
   READ:state<=READ_WAIT;
   READ_WAIT:if(rd_ack)begin
     if(|scan_bad)pattern_found<=1;
     state<=READ_LOW;
   end
   READ_LOW:if(!rd_ack)begin
     if(idx==3)begin
       idx<=0;
       if(!BAD_IGNORE_RAMTEST && pattern_found)begin skipped<=1;state<=FINISH;end
       else state<=WRITE;
     end else begin idx<=idx+1'b1;state<=READ;end
   end
   WRITE:state<=WRITE_WAIT;
   WRITE_WAIT:if(wr_ack)state<=WRITE_LOW;
   WRITE_LOW:if(!wr_ack)begin
     if(idx==2)state<=FINISH;
     else begin idx<=idx+1'b1;state<=WRITE;end
   end
   FINISH:begin done<=1;state<=IDLE;end
   default:state<=IDLE;
  endcase
 end
end
endmodule
