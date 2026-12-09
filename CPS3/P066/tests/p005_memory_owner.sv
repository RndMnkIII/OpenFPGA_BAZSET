// Mutually exclusive load/runtime owner. P004 asset mapper emits 4-byte words.
module p005_memory_owner(
 input logic clk,rst,load_mode,
 input logic asset_req,
 input logic [1:0] asset_bank,
 input logic [25:0] asset_addr,
 input logic [31:0] asset_data,
 output logic asset_done,
 input logic game_req,game_wr,
 input logic [1:0] game_bank,
 input logic [25:0] game_addr,
 input logic [127:0] game_din,
 output logic game_done,
 output logic [127:0] game_dout,
 output logic req,wr,
 output logic [1:0] bank,
 output logic [25:0] addr,
 output logic [127:0] din,
 output logic [15:0] dsn,
 input logic done,backend_fault,
 input logic [127:0] dout,
 output logic idle,fault
);
 typedef enum logic [1:0] {IDLE,ACTIVE,DROP,FAILED} state_t;
 state_t state;
 logic owner;
 wire invalid_owner=(load_mode&&game_req)||(!load_mode&&asset_req);
 wire selected_req=owner?asset_req:game_req;
 assign idle=state==IDLE&&!asset_req&&!game_req&&!fault;
 assign req=state==ACTIVE;
 always_ff @(posedge clk)begin
   if(rst)begin state<=IDLE;owner<=0;wr<=0;bank<=0;addr<=0;din<=0;dsn<=0;
     asset_done<=0;game_done<=0;game_dout<=0;fault<=0;end
   else begin
     asset_done<=0;game_done<=0;
     if(backend_fault||invalid_owner||(done&&state!=ACTIVE))begin state<=FAILED;fault<=1;end
     else case(state)
       IDLE:if(asset_req||game_req)begin
         owner<=load_mode;
         if(load_mode)begin
           if(asset_addr[1:0]!=0)begin state<=FAILED;fault<=1;end
           else begin
             bank<=asset_bank;addr<={asset_addr[25:4],4'b0};wr<=1;
             din<={96'b0,asset_data}<<(8*asset_addr[3:0]);
             dsn<=~(16'h000f<<asset_addr[3:0]);state<=ACTIVE;
           end
         end else begin bank<=game_bank;addr<=game_addr;wr<=game_wr;din<=game_din;dsn<=0;state<=ACTIVE;end
       end
       ACTIVE:if(load_mode!=owner||!selected_req)begin state<=FAILED;fault<=1;end
         else if(done)begin if(owner)asset_done<=1;else begin game_done<=1;game_dout<=dout;end state<=DROP;end
       DROP:if(load_mode!=owner)begin state<=FAILED;fault<=1;end
            else if(!selected_req)state<=IDLE;
       FAILED:state<=FAILED;
       default:begin state<=FAILED;fault<=1;end
     endcase
   end
 end
endmodule
