module p461_selection_snoop(
 input wire clk, reset, revision_ok, wr,
 input wire [26:2] word_addr, input wire [31:0] data, input wire [3:0] lanes,
 output wire profile_valid, output wire [1:0] profile_id,
 output reg locked, output reg [7:0] picked1,picked2,picked_aux
);
localparam [26:2] ID1=27'h2011384>>2,ID2=27'h2011388>>2,
 GLOBAL2=27'h2015544>>2, MENU1=27'h201553c>>2, AUX=27'h2016b18>>2, SCENE=27'h20154a4>>2;
reg [7:0] p1,p2,menu1,menu2,global_state,aux,scene;
reg armed, both;
reg [7:0] both1,both2;
wire [7:0] np1=(wr&&word_addr==ID1&&lanes[0])?data[7:0]:p1;
wire [7:0] np2=(wr&&word_addr==ID2&&lanes[3])?data[31:24]:p2;
wire [7:0] nm1=(wr&&word_addr==MENU1&&lanes[2])?data[23:16]:menu1;
wire [7:0] nm2=(wr&&word_addr==GLOBAL2&&lanes[2])?data[23:16]:menu2;
wire [7:0] ng=(wr&&word_addr==GLOBAL2&&lanes[0])?data[7:0]:global_state;
wire [7:0] ns=(wr&&word_addr==AUX&&lanes[2])?data[23:16]:aux;
wire [7:0] nscene=(wr&&word_addr==SCENE&&lanes[0])?data[7:0]:scene;
wire cat_a=picked1==8'h01&&picked2==8'h02&&picked_aux==8'h00;
wire cat_b=picked1==8'h13&&picked2==8'h14&&picked_aux==8'h04;
assign profile_valid=revision_ok&&!reset&&locked&&(cat_a||cat_b);
assign profile_id=cat_b?2'd2:cat_a?2'd1:2'd0;
always @(posedge clk) begin
 if(reset||!revision_ok)begin
  p1<=0;p2<=0;menu1<=0;menu2<=0;global_state<=0;aux<=0;scene<=0;
  armed<=0;both<=0;both1<=0;both2<=0;locked<=0;picked1<=0;picked2<=0;picked_aux<=0;
 end else if(wr) begin
  p1<=np1;p2<=np2;menu1<=nm1;menu2<=nm2;global_state<=ng;aux<=ns;scene<=nscene;
  if(ng!=global_state&&(ng==0||ng==1))begin
   locked<=0;both<=0;armed<=ng==1&&np1==0&&np2==0&&nscene==0;
  end else if(armed&&global_state==1&&ng==2)begin
   both<=np1!=0&&np2!=0&&np1!=8'hff&&np2!=8'hff&&nscene==0;
   both1<=np1;both2<=np2;armed<=0;
  end else if(both&&global_state==2&&ng==3)begin
   both<=0;
   if(np1==both1&&np2==both2&&nm1==5&&nm2==5&&nscene==0)begin
    locked<=1;picked1<=np1;picked2<=np2;picked_aux<=ns;
   end
  end else begin
   if(both&&(np1!=both1||np2!=both2||ng!=2||nscene!=0))both<=0;
   if(locked&&(np1!=picked1||np2!=picked2||ns!=picked_aux||ng!=3||(scene!=0&&nscene==0)))locked<=0;
  end
 end
end
endmodule



