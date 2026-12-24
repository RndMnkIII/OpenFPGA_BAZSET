// P005 normalized physical bank dispatcher, independently authored.
module p005_bank_dispatch(
 input logic clk,rst,
 input logic req,wr,
 input logic [1:0] bank,
 input logic [25:0] addr,
 input logic [127:0] din,
 input logic [15:0] dsn,
 output logic done,fault,
 output logic [127:0] dout,
 output logic [2:0] bank_req,
 output logic bank_wr,
 output logic [25:0] bank_addr,
 output logic [127:0] bank_din,
 output logic [15:0] bank_dsn,
 input logic [2:0] bank_ready,bank_done,bank_error,
 input logic [2:0][127:0] bank_dout
);
 typedef enum logic [2:0] {IDLE,WAIT_READY,ACTIVE,DROP,FAILED} state_t;
 state_t state;
 logic [1:0] owner;
 logic [2:0] sel;
 // Source is the held destination CDC mailbox. Valid only while req is active.
 assign dout=bank_dout[owner];
 assign bank_wr=wr;assign bank_addr=addr;assign bank_din=din;assign bank_dsn=dsn;
 always_comb begin
   sel=0;
   if(owner<3)sel[owner]=1;
   bank_req=(state==ACTIVE)?sel:3'b000;
 end
 always_ff @(posedge clk) begin
   if(rst) begin
     state<=IDLE;owner<=0;
     done<=0;fault<=0;
   end else begin
     done<=0;
     if((bank_done&~bank_req)!=0 || bank_error!=0)begin state<=FAILED;fault<=1;end
     else case(state)
       IDLE:if(req)begin
         if(bank==3 || addr[3:1]!=0 || (addr[0]&&(wr||bank!=0||addr[4])) || (bank!=0&&addr[25:24]!=0))begin state<=FAILED;fault<=1;end
         else begin owner<=bank;if(bank==0&&bank_ready[0])state<=ACTIVE;else state<=WAIT_READY;end
       end
       WAIT_READY:if(!req)begin state<=FAILED;fault<=1;end
                  else if(bank_ready[owner])state<=ACTIVE;
       ACTIVE:if(!req)begin state<=FAILED;fault<=1;end
              else if(bank_done[owner])begin done<=1;state<=DROP;end
       DROP:if(!req)state<=IDLE;
       FAILED:state<=FAILED;
       default:begin state<=FAILED;fault<=1;end
     endcase
   end
 end
endmodule
