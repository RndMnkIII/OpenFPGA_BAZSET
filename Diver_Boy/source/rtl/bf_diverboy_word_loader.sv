// BAZFRAME bridge words -> Diver Boy boot stream (two 16-bit beats per word).
// Same request/response contract as the Pac-Man loader, unchanged BAZFRAME CDC.
module bf_diverboy_word_loader(
 input wire arst_n,bridge_clk,game_clk,sdram_settled,
 input wire mem_valid,input wire [21:0] mem_addr,input wire [31:0] mem_data,input wire [3:0] mem_mask,
 output wire mem_ready,mem_rsp_valid,mem_rsp_error,input wire mem_rsp_ready,
 output reg initialized,
 output reg host_start,host_finish,output wire host_valid,
 output wire [21:0] host_addr,output wire [15:0] host_data,input wire host_ready,
 output reg stream_done
);
 localparam [21:0] LAST=22'h267ffc;
 wire srst_n,drst_n;
 bf_reset_sync sreset(.clk(bridge_clk),.arst_n(arst_n),.rst_n(srst_n));
 bf_reset_sync dreset(.clk(game_clk),.arst_n(arst_n),.rst_n(drst_n));
 (* async_reg="true" *) reg settled1,settled2;
 always @(posedge bridge_clk)if(!srst_n){settled2,settled1}<=0;else {settled2,settled1}<={settled1,sdram_settled};
 wire mb_ready,mb_valid,mb_done;wire [53:0] payload;
 localparam [1:0] IDLE=0,WAIT_ACK=1,RESP=2;
 reg [1:0] state;reg saw_busy,error_q;
 // The image is a whole number of 32-bit words: anything partial is a fault.
 wire word_ok=mem_addr[1:0]==0&&mem_addr<=LAST&&mem_mask==4'hf;
 assign mem_ready=srst_n&&initialized&&state==IDLE&&mb_ready;
 wire accept=mem_valid&&mem_ready;
 assign mem_rsp_valid=srst_n&&state==RESP;
 assign mem_rsp_error=mem_rsp_valid&&error_q;
 bf_cdc_mailbox #(.WIDTH(54)) writes(
 .arst_n(arst_n),.src_clk(bridge_clk),.src_valid(accept&&word_ok),
 .src_data({mem_addr,mem_data}),.src_ready(mb_ready),
 .dst_clk(game_clk),.dst_valid(mb_valid),.dst_data(payload),.dst_ready(mb_done));
 always @(posedge bridge_clk or negedge srst_n)begin
  if(!srst_n)begin state<=IDLE;saw_busy<=0;error_q<=0;initialized<=0;end
  else begin
   if(mb_ready&&settled2)initialized<=1;
   case(state)
   IDLE:if(accept)begin error_q<=!word_ok;saw_busy<=0;state<=word_ok?WAIT_ACK:RESP;end
   WAIT_ACK:begin if(!mb_ready)saw_busy<=1;if(saw_busy&&mb_ready)state<=RESP;end
   RESP:if(mem_rsp_ready)state<=IDLE;
   default:state<=IDLE;
   endcase
  end
 end
 reg started,half,last_seen;
 wire [21:0] addr=payload[53:32];
 assign host_valid=drst_n&&mb_valid&&started&&!stream_done;
 assign host_addr={addr[21:2],half,1'b0};
 // bf_pocket_pilot puts file byte 0 of each word in mask lane 0 (bits 7:0).
 assign host_data=half?{payload[23:16],payload[31:24]}:{payload[7:0],payload[15:8]};
 assign mb_done=host_valid&&host_ready&&half;
 always @(posedge game_clk or negedge drst_n)begin
  if(!drst_n)begin started<=0;half<=0;host_start<=0;host_finish<=0;last_seen<=0;stream_done<=0;end
  else begin
   host_start<=0;host_finish<=0;
   if(mb_valid&&!started&&!host_start)host_start<=1;
   if(host_start)started<=1;
   if(host_valid&&host_ready)begin
    half<=!half;
    if(half&&addr==LAST)last_seen<=1;
   end
   if(last_seen&&!stream_done)begin host_finish<=1;stream_done<=1;end
  end
 end
endmodule
