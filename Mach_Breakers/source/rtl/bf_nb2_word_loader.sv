// BAZFRAME bridge words -> NB-2 loader, one 32-bit file word per handshake.
// Same request/response contract as the Pac-Man loader, unchanged BAZFRAME CDC.
module bf_nb2_word_loader #(parameter [25:0] BYTES=26'h2484000)(
 input wire arst_n,bridge_clk,game_clk,sdram_settled,
 input wire mem_valid,input wire [25:0] mem_addr,input wire [31:0] mem_data,input wire [3:0] mem_mask,
 output wire mem_ready,mem_rsp_valid,mem_rsp_error,input wire mem_rsp_ready,
 output reg initialized,
 output wire hw_valid,output wire [25:0] hw_addr,output wire [31:0] hw_data,input wire hw_done,
 output reg stream_done
);
 localparam [25:0] LAST=BYTES-26'd4;
 wire srst_n,drst_n;
 bf_reset_sync sreset(.clk(bridge_clk),.arst_n(arst_n),.rst_n(srst_n));
 bf_reset_sync dreset(.clk(game_clk),.arst_n(arst_n),.rst_n(drst_n));
 (* async_reg="true" *) reg settled1,settled2;
 always @(posedge bridge_clk)if(!srst_n){settled2,settled1}<=0;else {settled2,settled1}<={settled1,sdram_settled};
 wire mb_ready,mb_valid,mb_done;wire [57:0] payload;
 localparam [1:0] IDLE=0,WAIT_ACK=1,RESP=2;
 reg [1:0] state;reg saw_busy,error_q;
 // The image is a whole number of 32-bit words: anything partial is a fault.
 wire word_ok=mem_addr[1:0]==0&&mem_addr<=LAST&&mem_mask==4'hf;
 assign mem_ready=srst_n&&initialized&&state==IDLE&&mb_ready;
 wire accept=mem_valid&&mem_ready;
 assign mem_rsp_valid=srst_n&&state==RESP;
 assign mem_rsp_error=mem_rsp_valid&&error_q;
 bf_cdc_mailbox #(.WIDTH(58)) writes(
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
 assign hw_valid=drst_n&&mb_valid&&!stream_done;
 assign hw_addr=payload[57:32];
 // bf_pocket_pilot puts file byte 0 of each word in mask lane 0 (bits 7:0).
 assign hw_data={payload[7:0],payload[15:8],payload[23:16],payload[31:24]};
 assign mb_done=hw_valid&&hw_done;
 always @(posedge game_clk or negedge drst_n)
  if(!drst_n)stream_done<=0;else if(mb_done&&hw_addr==LAST)stream_done<=1;
endmodule
