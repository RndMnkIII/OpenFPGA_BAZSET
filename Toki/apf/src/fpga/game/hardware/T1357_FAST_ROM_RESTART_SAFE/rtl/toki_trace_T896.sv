module toki_trace_T896(
 input wire clk,reset,frame_tick,pixel_ce,active_pixel,pixel_valid,
 input wire [8:0] x,y,input wire [11:0] rgb,
 input wire commit,input wire [56:0] draw,
 input wire gfx_accept,input wire [2:0] gfx_owner,input wire [19:0] gfx_addr,
 input wire gfx_reply,input wire [15:0] gfx_word,
 input wire oam_accept,input wire [15:0] oam_word,
 output wire [511:0] values
);
function automatic [31:0] crc16(input [31:0] c,input [15:0] d);
 reg [31:0] z;integer i;
 begin z=c;for(i=0;i<16;i=i+1)begin
  z=(z>>1)^((z[0]^d[(i<8)?i+8:i-8])?32'hedb88320:32'd0);
 end crc16=z;end
endfunction
reg [31:0] rgb_crc=32'hffffffff,bg_crc=32'hffffffff,fg_crc=32'hffffffff,
 sp_crc=32'hffffffff,tx_crc=32'hffffffff,pal_crc=32'hffffffff,compose_crc=32'hffffffff,
 gfx_crc=32'hffffffff,oam_crc=32'hffffffff;
reg [31:0] pixels=0,commits=0,invalid=0,frame_no=0;
reg armed=0,fault=0;
reg [31:0] first_frame=0,first_xy=0;
reg [22:0] last_gfx_addr=0;
reg [15:0] last_gfx_word=0;
reg [511:0] result=0;
assign values=result;
always @(posedge clk)begin
 if(reset)begin
  rgb_crc<=-1;bg_crc<=-1;fg_crc<=-1;sp_crc<=-1;tx_crc<=-1;pal_crc<=-1;compose_crc<=-1;gfx_crc<=-1;oam_crc<=-1;
  pixels<=0;commits<=0;invalid<=0;frame_no<=0;armed<=0;fault<=0;first_frame<=0;first_xy<=0;result<=0;
  last_gfx_addr<=0;last_gfx_word<=0;
 end else begin
  if(gfx_accept)last_gfx_addr<={gfx_owner,gfx_addr};
  if(gfx_reply)last_gfx_word<=gfx_word;
  if(frame_tick)begin
   result<={{31'd0,fault},frame_no,~rgb_crc,~bg_crc,first_xy,first_frame,invalid,commits,pixels,~oam_crc,~gfx_crc,~compose_crc,~pal_crc,~tx_crc,~sp_crc,~fg_crc}; 
   frame_no<=frame_no+1'b1;
   if(pixels==57344 && invalid==0)armed<=1;
   rgb_crc<=-1;bg_crc<=-1;fg_crc<=-1;sp_crc<=-1;tx_crc<=-1;pal_crc<=-1;compose_crc<=-1;gfx_crc<=-1;oam_crc<=-1;
   pixels<=0;commits<=0;invalid<=0;
  end else begin
   if(pixel_ce && active_pixel)begin
    pixels<=pixels+1'b1;rgb_crc<=crc16(rgb_crc,{4'd0,rgb});
    if(!pixel_valid)begin
     invalid<=invalid+1'b1;
     if(armed&&!fault)begin fault<=1;first_frame<=frame_no;first_xy<={13'd0,1'b1,y,x};end
    end
   end
   if(commit)begin
    commits<=commits+1'b1;
    bg_crc<=crc16(bg_crc,{12'd0,draw[16:13]});
    fg_crc<=crc16(fg_crc,{12'd0,draw[12:9]});
    sp_crc<=crc16(sp_crc,{11'd0,draw[0],draw[8:5]});
    tx_crc<=crc16(tx_crc,{12'd0,draw[4:1]});
    pal_crc<=crc16(pal_crc,{4'd0,draw[28:17]});
    compose_crc<=crc16(compose_crc,{4'd0,draw[40:29]});
   end
   if(gfx_reply)gfx_crc<=crc16(gfx_crc,gfx_word);
   if(oam_accept)oam_crc<=crc16(oam_crc,oam_word);
  end
 end
end
endmodule
