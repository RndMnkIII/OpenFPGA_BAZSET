// Explicit beta-only EEPROM erase. NO is default; clearing is never automatic.
module kaneko_family_beta_reset(
 input wire clk,rst,trigger,left,right,confirm,upload,busy,
 output wire visible,hold_reset,write_word,save_request,
 output wire [5:0] address,output wire [2:0] state_o,
 output reg yes_selected
);
 localparam IDLE=0,ASK=1,ERASE=2,SAVE=3,DONE=4;
 reg [2:0] state=IDLE;
 reg [5:0] index=0;
 reg trigger_d=0,left_d=0,right_d=0,confirm_d=0,upload_seen=0;
 assign visible=state!=IDLE;
 assign hold_reset=state>=ERASE;
 assign write_word=state==ERASE&&!busy;
 assign address=index;
 assign save_request=state==SAVE;
 assign state_o=state;
 always @(posedge clk) begin
  trigger_d<=trigger;left_d<=left;right_d<=right;confirm_d<=confirm;
  if(rst) begin state<=IDLE;index<=0;yes_selected<=0;upload_seen<=0;end
  else case(state)
   IDLE:if(trigger&&!trigger_d)begin state<=ASK;yes_selected<=0;end
   ASK:begin
    if(left&&!left_d)yes_selected<=0;
    if(right&&!right_d)yes_selected<=1;
    if(confirm&&!confirm_d)begin
     if(yes_selected)begin state<=ERASE;index<=0;end else state<=IDLE;
    end
   end
   ERASE:if(!busy)begin
    if(index==63)begin state<=SAVE;upload_seen<=0;end else index<=index+1'b1;
   end
   SAVE:begin
    if(upload)upload_seen<=1;
    if(upload_seen&&!upload)state<=DONE;
   end
   DONE:;
   default:state<=IDLE;
  endcase
 end
endmodule
