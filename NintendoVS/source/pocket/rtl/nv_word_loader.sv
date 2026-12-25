// Pacific Novelty host-to-game word loader using unchanged BAZFRAME CDC (from the BAZFRAME Pac-Man loader).
module nv_word_loader(
 input wire arst_n,bridge_clk,game_clk,game_run,
 input wire mem_valid,input wire [17:0] mem_addr,
 input wire [31:0] mem_data,input wire [3:0] mem_mask,
 output wire mem_ready,mem_rsp_valid,mem_rsp_error,
 input wire mem_rsp_ready,output reg initialized,
 output wire load_we,output wire [17:0] load_addr,output wire [7:0] load_data
);
 wire srst_n,drst_n;
 bf_reset_sync sreset(.clk(bridge_clk),.arst_n(arst_n),.rst_n(srst_n));
 bf_reset_sync dreset(.clk(game_clk),.arst_n(arst_n),.rst_n(drst_n));
 wire mb_ready,mb_valid,mb_done;
 wire [53:0] payload;
 localparam [1:0] IDLE=0,WAIT_ACK=1,RESP=2;
 reg [1:0] state;
 reg saw_busy,error_q;
 wire address_ok=(mem_addr[1:0]==0 && mem_addr<=18'h30300);
 assign mem_ready=srst_n && initialized && state==IDLE && mb_ready;
 wire accept=mem_valid&&mem_ready;
 assign mem_rsp_valid=srst_n&&state==RESP;
 assign mem_rsp_error=mem_rsp_valid&&error_q;
 bf_cdc_mailbox #(.WIDTH(54)) writes(
 .arst_n(arst_n),.src_clk(bridge_clk),.src_valid(accept&&address_ok),
 .src_data({mem_addr,mem_mask,mem_data}),.src_ready(mb_ready),
 .dst_clk(game_clk),.dst_valid(mb_valid),.dst_data(payload),.dst_ready(mb_done));
 always @(posedge bridge_clk or negedge srst_n) begin
  if(!srst_n)begin state<=IDLE;saw_busy<=0;error_q<=0;initialized<=0;end
  else begin
   if(mb_ready) initialized<=1;
   case(state)
    IDLE:if(accept)begin error_q<=!address_ok;saw_busy<=0;state<=address_ok?WAIT_ACK:RESP;end
    WAIT_ACK:begin if(!mb_ready)saw_busy<=1;if(saw_busy&&mb_ready)state<=RESP;end
    RESP:if(mem_rsp_ready)state<=IDLE;
    default:state<=IDLE;
   endcase
  end
 end
 reg [1:0] lane;
 wire beat=drst_n&&mb_valid&&!game_run;
 assign mb_done=beat&&lane==3;
 assign load_we=beat&&payload[32+lane];
 assign load_addr=payload[53:36]+{16'b0,lane};
 assign load_data=payload[{lane,3'b000}+:8];
 always @(posedge game_clk or negedge drst_n)begin
  if(!drst_n)lane<=0;else if(!mb_valid)lane<=0;else if(beat)lane<=lane+1'b1;
 end
endmodule
