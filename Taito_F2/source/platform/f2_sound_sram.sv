// P011 SRAM write timing margin: two-cycle setup and hold; reuse disabled OE between writes.
// Direct pin registers remove the state/address mux from the physical pin paths.
// Two-cycle turnaround, two-cycle setup/hold, three-cycle WE pulse and five-cycle read wait.
module f2_sound_sram(
 input wire clk,reset,write,input wire [16:0] address,input wire [7:0] data,
 output reg [7:0] q,output wire ready,
 output reg [16:0] sram_a,inout wire [15:0] sram_dq,
 output reg sram_oe_n,sram_we_n,output wire sram_ub_n,output reg sram_lb_n
);
 localparam IDLE=3'd0,TURN_WRITE=3'd1,SETUP=3'd2,WRITE_CYCLE=3'd3,HOLD=3'd4,TURN_READ=3'd5;
 reg [2:0] state,count,read_wait;
 reg [16:0] ra;
 reg [7:0] wd;
 reg drive;
 assign ready=state==IDLE&&!reset;
 assign sram_ub_n=1'b1;
 assign sram_dq=drive?{8'h00,wd}:16'hzzzz;
 always @(posedge clk or posedge reset) begin
  if(reset)begin sram_oe_n<=1;sram_we_n<=1;sram_lb_n<=1;drive<=0;end
  else begin
   sram_lb_n<=0;
   case(state)
    IDLE:begin sram_oe_n<=write;sram_we_n<=1;drive<=write&&sram_oe_n;end
    TURN_WRITE:if(count==0)drive<=1;
    SETUP:if(count==0)sram_we_n<=0;
    WRITE_CYCLE:if(count==0)sram_we_n<=1;
    HOLD:if(count==0)drive<=0;
    TURN_READ:sram_oe_n<=0;
    default:begin sram_oe_n<=1;sram_we_n<=1;drive<=0;end
   endcase
  end
 end
 always @(posedge clk) begin
  if(reset)begin state<=IDLE;count<=0;read_wait<=4;ra<=0;sram_a<=0;wd<=0;q<=0;end
  else case(state)
   IDLE:if(write)begin
          sram_a<=address;wd<=data;
          state<=sram_oe_n?SETUP:TURN_WRITE;count<=1;read_wait<=4;
        end
        else if(ra!=address||sram_oe_n)begin ra<=address;sram_a<=address;read_wait<=4;end
        else if(read_wait!=0)read_wait<=read_wait-1'b1;
        else q<=sram_dq[7:0];
   TURN_WRITE:if(count==0)begin state<=SETUP;count<=1;end else count<=count-1'b1;
   SETUP:if(count==0)begin state<=WRITE_CYCLE;count<=2;end else count<=count-1'b1;
   WRITE_CYCLE:if(count==0)begin state<=HOLD;count<=1;end else count<=count-1'b1;
   HOLD:if(count==0)begin state<=IDLE;sram_a<=ra;read_wait<=4;end else count<=count-1'b1;
   TURN_READ:begin state<=IDLE;sram_a<=ra;read_wait<=4;end
   default:begin state<=IDLE;sram_a<=ra;end
  endcase
 end
endmodule

