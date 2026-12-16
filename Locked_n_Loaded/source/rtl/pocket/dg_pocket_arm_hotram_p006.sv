module dg_pocket_arm_hotram_p006 #(parameter PAGES=8)(
 input wire clk,cold_reset,game_reset,req,ram,write,input wire [20:0] addr,input wire [31:0] wdata,input wire [3:0] mask,
 output wire selected,done,idle,output reg clear_done,output wire [31:0] data
);
 function automatic integer page_slot(input [4:0] page);
 begin
 case(page)
  31:page_slot=0;
  24:page_slot=1;
  25:page_slot=2;
  5:page_slot=3;
  6:page_slot=4;
  27:page_slot=5;
  9:page_slot=6;
  10:page_slot=7;
  default:page_slot=-1;
 endcase
 end
 endfunction
 localparam IW=$clog2(PAGES*1024);
 wire signed [31:0] slot=page_slot(addr[16:12]);
 assign selected=ram&&addr<21'h20000&&addr[1:0]==0&&slot>=0&&slot<PAGES;
 wire [IW-1:0] ix={slot[3:0],addr[11:2]};
 // Independent power-of-two-depth banks, avoiding Quartus 17's non-power-of-two RAM expansion.
 localparam FIRST_WORDS=(PAGES>8?8:PAGES)*1024;
 localparam FIRST_AW=$clog2(FIRST_WORDS);
 (* ramstyle="M10K" *) reg [31:0] words[0:FIRST_WORDS-1];
 reg [31:0] first_q;
 wire [31:0] second_q;
 reg bank_q=0;
 wire [31:0] read_q=bank_q?second_q:first_q;
 reg data_valid=0,reply=0;
 reg [IW-1:0] clear_index;
 wire access=!cold_reset&&!game_reset&&!reply&&req&&selected;
 wire clearing=!cold_reset&&game_reset&&!clear_done;
 wire [IW-1:0] port_addr=game_reset?clear_index:ix;
 wire [31:0] port_data=game_reset?32'b0:wdata;
 wire [3:0] port_be=clearing?4'hf:access&&write?mask:4'b0;
 wire second_bank=(PAGES>8)&&(port_addr>=8192);
 wire read_en=access&&!write;
 always @(posedge clk)begin
  if(read_en)bank_q<=second_bank;
  if(read_en&&!second_bank)first_q<=words[port_addr[FIRST_AW-1:0]];
  for(integer k=0;k<4;k++)if(port_be[k]&&!second_bank)words[port_addr[FIRST_AW-1:0]][8*k+:8]<=port_data[8*k+:8];
 end
 generate if(PAGES>8)begin:tail
  localparam TAIL_WORDS=(PAGES-8)*1024;
  localparam TAIL_AW=$clog2(TAIL_WORDS);
  (* ramstyle="M10K" *) reg [31:0] words[0:TAIL_WORDS-1];
  reg [31:0] q;
  assign second_q=q;
  always @(posedge clk)begin
   if(read_en&&second_bank)q<=words[port_addr[TAIL_AW-1:0]];
   for(integer k=0;k<4;k++)if(port_be[k]&&second_bank)words[port_addr[TAIL_AW-1:0]][8*k+:8]<=port_data[8*k+:8];
  end
 end else begin:no_tail
  assign second_q=32'b0;
 end endgenerate
 assign data=data_valid?read_q:32'b0;
 assign done=reply;
 assign idle=!reply&&(!game_reset||clear_done);
 always @(posedge clk)begin
  if(cold_reset)begin reply<=0;data_valid<=0;clear_done<=0;clear_index<=0;end
  else if(game_reset)begin
   reply<=0;data_valid<=0;
   if(!clear_done)begin
    if(clear_index==PAGES*1024-1)clear_done<=1;
    else clear_index<=clear_index+1'b1;
   end
  end else begin
   clear_done<=0;clear_index<=0;
   if(reply)reply<=0;
   else if(access)begin reply<=1;data_valid<=!write;end
  end
 end
endmodule
