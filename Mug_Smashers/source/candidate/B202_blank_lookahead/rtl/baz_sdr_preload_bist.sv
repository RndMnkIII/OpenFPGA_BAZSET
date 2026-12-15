// Generic pre-load destructive SDR test; only use before contents are loaded.
// One transaction outstanding. Caller grants exclusive backend ownership.
module baz_sdr_preload_bist #(
 parameter integer TIMEOUT=2048
)(
 input logic clk,rst,start,backend_operational,b_ready,b_ack,
 input logic [63:0] b_rdata,
 output logic b_req,b_write,
 output logic [22:0] b_word_addr,
 output logic [1:0] b_we,
 output logic [15:0] b_wdata,
 output logic busy,done,passed,
 output logic [3:0] fail_reason,
 output logic [22:0] fail_addr,
 output logic [63:0] expected_line,observed_line,
 output logic [7:0] completed
);
 typedef enum logic [2:0] {IDLE,PREP,ISSUE,WAIT_ACK,NEXT_OP,FINISH} state_t;
 state_t state;
 logic [1:0] phase;
 logic [2:0] line;
 logic [1:0] lane;
 integer timeout_count;
 logic [63:0] expected_latched;
 function automatic [22:0] line_addr(input [2:0] n);
   // Two widely separated rows/columns in each of four banks.
   line_addr={n[2:1],{12{n[0]}},n[0]?9'd508:9'd0};
 endfunction
 function automatic [15:0] pat(input [2:0] n,input [1:0] k);
   logic [15:0] np,kp;
   begin
    case(n)
     3'd0:np=16'h0000;
     3'd1:np=16'h172b;
     3'd2:np=16'h2e56;
     3'd3:np=16'h4581;
     3'd4:np=16'h5cac;
     3'd5:np=16'h73d7;
     3'd6:np=16'h8b02;
     3'd7:np=16'ha22d;
    endcase
    case(k)
     2'd0:kp=16'h0000;
     2'd1:kp=16'hb6cd;
     2'd2:kp=16'h6d9a;
     2'd3:kp=16'h2467;
    endcase
    pat=16'h3c5a ^ np ^ kp;
   end
 endfunction
 function automatic [15:0] result_word(input [2:0] n,input [1:0] k,input bit masked);
   logic [15:0] a,b;
   begin a=pat(n,k);b=~a;
    result_word=!masked?a:((n[0]^k[0])?{b[15:8],a[7:0]}:{a[15:8],b[7:0]});
   end
 endfunction
 always_comb begin
   b_req=(state==ISSUE)&&backend_operational&&b_ready&&!b_ack;
   busy=(state!=IDLE&&state!=FINISH);
 end
 // Prepare the complete transaction one cycle before it can issue.
 // No changes to test patterns or logical transaction order.
 always_ff @(posedge clk) begin
   if(rst)begin b_write<=0;b_word_addr<=0;b_we<=0;b_wdata<=0;expected_latched<=0;end
   else if(state==PREP)begin
    b_write<=!phase[0];
    b_word_addr<=line_addr(line)|{21'd0,(phase[0]?2'b0:lane)};
    b_we<=phase==2?((line[0]^lane[0])?2'b10:2'b01):2'b11;
    b_wdata<=phase==2?~pat(line,lane):pat(line,lane);
    expected_latched<={result_word(line,3,phase==3),result_word(line,2,phase==3),result_word(line,1,phase==3),result_word(line,0,phase==3)};
   end
 end
 task automatic fail(input logic [3:0] why);
 begin fail_reason<=why;fail_addr<=b_word_addr;passed<=0;done<=1;state<=FINISH;end
 endtask
 always_ff @(posedge clk) begin
   if(rst)begin state<=IDLE;phase<=0;line<=0;lane<=0;timeout_count<=0;done<=0;passed<=0;fail_reason<=0;fail_addr<=0;expected_line<=0;observed_line<=0;completed<=0;end
   else case(state)
    IDLE:if(start)begin state<=PREP;phase<=0;line<=0;lane<=0;timeout_count<=0;done<=0;passed<=0;fail_reason<=0;completed<=0;end
    PREP:state<=ISSUE;
    ISSUE:if(b_req)begin state<=WAIT_ACK;timeout_count<=0;end
      else if(timeout_count>=TIMEOUT)fail(1);else timeout_count<=timeout_count+1;
    WAIT_ACK:if(!backend_operational)fail(2);
     else if(b_ack)begin
       completed<=completed+1'b1;
       if(!b_write)begin
        expected_line<=expected_latched;
        observed_line<=b_rdata;
        if(b_rdata!==expected_latched)fail(3);
        else state<=NEXT_OP;
       end else state<=NEXT_OP;
     end else if(timeout_count>=TIMEOUT)fail(4);else timeout_count<=timeout_count+1;
    NEXT_OP:begin
      timeout_count<=0;
      if(b_write&&lane!=3)begin lane<=lane+1'b1;state<=PREP;end
      else begin lane<=0;
       if(line!=7)begin line<=line+1'b1;state<=PREP;end
       else begin line<=0;
        if(phase==3)begin state<=FINISH;done<=1;passed<=1;end
        else begin phase<=phase+1'b1;state<=PREP;end
       end
      end
    end
    FINISH:if(!start)state<=IDLE;
    default:fail(5);
   endcase
 end
endmodule
