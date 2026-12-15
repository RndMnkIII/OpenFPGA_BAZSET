// GP2V2 M1244 SOURCE-ONLY two-stage registered 4-photo alpha
// compositor. Stage0 sorts C04 priority + original layer number, blends
// lower two; stage1 blends remaining two. Exact M1229 arithmetic/field
// behavior. Latency two CLK edges; needs full video/CLUT/sprite pipeline
// alignment before any GP2 RBF. No M1233/M1215 source replacement.
module gp2_m1385_asia_photo_pipe #(
 parameter BAD_FINAL_SPRITE_ONLY=0
)(
 input wire clk,reset,
 input wire special_profile,input wire[15:0] shape_word,
 input wire [3:0][15:0] plane_pixel,
 input wire [3:0] plane_enabled,
 input wire [3:0][1:0] plane_priority,
 input wire [3:0][7:0] plane_brightness,
 input wire late_alpha_valid,input wire[7:0]late_alpha,
 input wire [8:0] screen_x,field_origin_x,
 input wire [23:0] backdrop_rgb,
 input wire [23:0] sprite_rgb,
 input wire sprite_valid,
 input wire [1:0] sprite_class,
 input wire bg81_valid,
 input wire [15:0] bg81_word,clut81_grb,photo_cycle_word,
 output reg [23:0]result_rgb,
 output reg photo_visible,
 output reg[3:0]photo_layer_drawn
);
function automatic [23:0]grb555(input[14:0]v);
reg[4:0]g,r,b;
begin g=v[14:10];r=v[9:5];b=v[4:0];
grb555={r,r[4:2],g,g[4:2],b,b[4:2]};end
endfunction
function automatic[7:0]blend8(input[7:0]base,fg,a);
reg signed [8:0] delta;
reg signed [16:0] product;
reg [8:0] upper;
begin
 delta=$signed({1'b0,fg})-$signed({1'b0,base});
 product=delta*$signed({1'b0,a});
 upper={1'b0,base}+product[16:8];
 if(a==0)blend8=base;
 else if(a==8'hff)blend8=fg;
 else blend8=upper[7:0];
end
endfunction
function automatic[23:0]blend24(input[23:0]base,fg,input[7:0]a);
begin
 blend24={blend8(base[23:16],fg[23:16],a),
          blend8(base[15:8],fg[15:8],a),
          blend8(base[7:0],fg[7:0],a)};
end
endfunction
function automatic[7:0]capture8(input[7:0]base,fg);
reg[10:0] sum;
begin
 sum=({3'b0,base}<<2)+{3'b0,base}+({3'b0,fg}<<1)+{3'b0,fg};
 capture8=sum[10:3];
end
endfunction
function automatic[23:0]capture24(input[23:0]base,fg);
begin
 capture24={capture8(base[23:16],fg[23:16]),capture8(base[15:8],fg[15:8]),capture8(base[7:0],fg[7:0])};
end
endfunction
function automatic[32:0]premask(
 input[23:0]raw,input[1:0]layer,input[15:0]field,clut,c06,
 input[7:0]bright,input[15:0]shape,input special
);
reg[23:0]col;
reg[7:0]a;
reg capture,cover_cell,replace_backdrop;
begin
 col=raw;a=bright;replace_backdrop=0;
 capture=(field[7:0]==8'hf9)||(field[7:0]==8'hfd);
 cover_cell=!capture; // Asia C06 applies to flagged E4 too
 if(layer==2'd3 && !field[11] && clut[15])begin
  if(capture)begin
   if(special)replace_backdrop=1;
   else col=capture24(col,grb555(clut[14:0]));
  end else if(cover_cell && (!special || ((|shape[15:14]) && shape[7:0]==8'h50)))begin
   col=grb555(c06[14:0]);a=8'hff;
  end
 end
 premask={replace_backdrop,a,col};
end
endfunction

// Prepare plane 3's mask once per source pixel. Other planes are
// raw GRB555. Sort by (priority, original plane index) using
// independent pair comparisons instead of a chain of swaps.
wire [32:0] p3_mask=premask(grb555(plane_pixel[3][14:0]),2'd3,
 bg81_word,clut81_grb,photo_cycle_word,plane_brightness[3],shape_word,special_profile);
wire [23:0] p3_rgb=bg81_valid?p3_mask[23:0]:grb555(plane_pixel[3][14:0]);
wire [7:0] p3_alpha=bg81_valid?p3_mask[31:24]:plane_brightness[3];
wire p3_replace=bg81_valid&&p3_mask[32];
wire [23:0] replacement=grb555(photo_cycle_word[14:0]);
wire [3:0] sprite_rank=sprite_class==0?4'd1:
 sprite_class==1?4'd2:sprite_class==2?4'd3:4'd8;
// Prepared descriptor: 2 layer,2 priority,1 active,1 replace,8 alpha,24 RGB.
wire [37:0] desc[0:3];
wire [3:0] key[0:3];
wire [1:0] rank[0:3]; // retained for independent rank monitor; unused by datapath
wire [3:0] rank_mask[0:3];
wire c01=plane_priority[0]<=plane_priority[1];
wire c02=plane_priority[0]<=plane_priority[2];
wire c03=plane_priority[0]<=plane_priority[3];
wire c12=plane_priority[1]<=plane_priority[2];
wire c13=plane_priority[1]<=plane_priority[3];
wire c23=plane_priority[2]<=plane_priority[3];
function automatic [3:0] countmask(input a,b,c);
begin
 countmask[0]=!a&&!b&&!c;
 countmask[1]=(a&&!b&&!c)||(!a&&b&&!c)||(!a&&!b&&c);
 countmask[2]=(a&&b&&!c)||(a&&!b&&c)||(!a&&b&&c);
 countmask[3]=a&&b&&c;
end
endfunction
assign rank_mask[0]=countmask(!c01,!c02,!c03);
assign rank_mask[1]=countmask(c01,!c12,!c13);
assign rank_mask[2]=countmask(c02,c12,!c23);
assign rank_mask[3]=countmask(c03,c13,c23);

genvar g;
generate for(g=0;g<4;g=g+1)begin:prepare
 localparam [1:0] layer_id=g;
 wire active=plane_enabled[g]&&plane_brightness[g]!=0&&
   plane_pixel[g][15]&&plane_pixel[g][14:0]!=0&&
   ((g!=3)||(screen_x>=field_origin_x&&
    {1'b0,screen_x}<({1'b0,field_origin_x}+10'd256)));
 assign key[g]={plane_priority[g],layer_id};
 assign desc[g]={layer_id,plane_priority[g],active,(g==3)?p3_replace:1'b0,
 (g==3)?p3_alpha:plane_brightness[g],(g==3)?p3_rgb:grb555(plane_pixel[g][14:0])};
 assign rank[g]={1'b0,(key[0]<key[g])}+{1'b0,(key[1]<key[g])}+
                {1'b0,(key[2]<key[g])}+{1'b0,(key[3]<key[g])};
end endgenerate
wire [37:0] ordered[0:3];
genvar n;
generate for(n=0;n<4;n=n+1)begin:order
 localparam [1:0] slot=n;
 assign ordered[n]=({38{rank_mask[0][n]}}&desc[0])|
                   ({38{rank_mask[1][n]}}&desc[1])|
                   ({38{rank_mask[2][n]}}&desc[2])|
                   ({38{rank_mask[3][n]}}&desc[3]);
end endgenerate
// P010: determine insertion and visibility once, before the blend pipeline.
// Sorting order is unchanged. Visibility depends only on original active planes,
// even when a late alpha changes the final color operation.
wire [3:0] qualifies;
wire [3:0] drawn_in;
wire [34:0] compact[0:3];
genvar c;
generate for(c=0;c<4;c=c+1)begin: classify
 assign qualifies[c]=!BAD_FINAL_SPRITE_ONLY&&sprite_valid&&sprite_rank<={2'b00,ordered[c][35:34]};
 assign drawn_in[c]=desc[c][33];
 if(c==0)assign compact[c]={qualifies[c],ordered[c][33:0]};
 else assign compact[c]={qualifies[c]&&!(|qualifies[c-1:0]),ordered[c][33:0]};
end endgenerate
wire final_sprite=sprite_valid&&!(|qualifies);
function automatic [23:0] step_rgb(input[23:0] prior,input[34:0] d,
 input[23:0] spr,input[23:0] repl);
 reg[23:0] rgb;
 begin
  rgb=d[34]?spr:prior;
  if(d[33])rgb=blend24(d[32]?repl:rgb,d[23:0],d[31:24]);
  step_rgb=rgb;
 end
endfunction
reg[34:0] pre_desc0,pre_desc1,pre_desc2,pre_desc3;
reg[23:0] pre_bg,pre_sp;
reg[14:0] pre_repl;
reg pre_final,pre_late_valid;
reg[7:0] pre_late_alpha;
reg[23:0] stage0,stage1,stage2;
reg[34:0] d01,d02,d03,d12,d13,d23;
reg[23:0] sp0,sp1,sp2;
reg[14:0] repl0,repl1,repl2;
reg f0,f1,f2;
reg [3:0] pre_drawn,drawn0,drawn1,drawn2;
reg [2:0]late_valid_d;
reg [7:0]late_a0,late_a1,late_a2;
wire[34:0]last_descriptor={d23[34:32],late_valid_d[2]?late_a2:d23[31:24],d23[23:0]};
wire[23:0] last_step=step_rgb(stage2,last_descriptor,sp2,grb555(repl2));
always @(posedge clk)begin
 if(reset)begin
  pre_desc0<=0;pre_desc1<=0;pre_desc2<=0;pre_desc3<=0;
  pre_bg<=0;pre_sp<=0;pre_repl<=0;pre_final<=0;
  pre_late_valid<=0;pre_late_alpha<=0;
  late_valid_d<=0;late_a0<=0;late_a1<=0;late_a2<=0;
  stage0<=0;stage1<=0;stage2<=0;
  d01<=0;d02<=0;d03<=0;d12<=0;d13<=0;d23<=0;
  sp0<=0;sp1<=0;sp2<=0;repl0<=0;repl1<=0;repl2<=0;
  f0<=0;f1<=0;f2<=0;pre_drawn<=0;drawn0<=0;drawn1<=0;drawn2<=0;
  result_rgb<=0;photo_visible<=0;photo_layer_drawn<=0;
 end else begin
  pre_desc0<=compact[0];pre_desc1<=compact[1];pre_desc2<=compact[2];pre_desc3<=compact[3];
  pre_bg<=backdrop_rgb;pre_sp<=sprite_rgb;pre_final<=final_sprite;pre_repl<=photo_cycle_word[14:0];
  pre_drawn<=drawn_in;drawn0<=pre_drawn;drawn1<=drawn0;drawn2<=drawn1;
  pre_late_valid<=late_alpha_valid;pre_late_alpha<=late_alpha;
  late_valid_d<={late_valid_d[1:0],pre_late_valid};late_a0<=pre_late_alpha;late_a1<=late_a0;late_a2<=late_a1;
  stage0<=step_rgb(pre_bg,pre_desc0,pre_sp,grb555(pre_repl));
  d01<=pre_desc1;d02<=pre_desc2;d03<=pre_desc3;
  sp0<=pre_sp;f0<=pre_final;repl0<=pre_repl;
  stage1<=step_rgb(stage0,d01,sp0,grb555(repl0));
  d12<=d02;d13<=d03;sp1<=sp0;f1<=f0;repl1<=repl0;
  stage2<=step_rgb(stage1,d12,sp1,grb555(repl1));
  d23<=d13;sp2<=sp1;f2<=f1;repl2<=repl1;
  result_rgb<=f2?sp2:last_step;
  photo_visible<=|drawn2;photo_layer_drawn<=drawn2;
 end
end
endmodule
