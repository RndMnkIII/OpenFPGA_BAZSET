`timescale 1ns/1ps
module tb_p008_edge_replay;
 reg clk=0,reset=1;
 always #5 clk=~clk;
 reg [47:0] scroll_x=48'h001300050003,scroll_y=48'h000900030006;
 wire [2:0] vram_select;
 wire [12:0] vram_address;
 wire [15:0] vram_data;
 reg [15:0] combined_data,bank_data[0:3];
 integer physical=1;
 reg [1:0] profile=2;
 string game="robokid";
 wire [1:0] bank_select=vram_select==1?2'd3:vram_select-2;
 assign vram_data=physical?bank_data[bank_select]:combined_data;
 wire [10:0] sprite_mem_address,palette_address;
 reg [15:0] sprite_mem_data,palette_data;
 reg [15:0] scene[0:5887];
 reg [47:0] ctrl[0:2];
 reg [31:0] romwords[0:565247];
 integer scene_id=1000;
 wire [2:0] layer_enable=ctrl[2][2:0];
 wire tile_req,tile_ready,tile_valid,sprite_req,sprite_ready,sprite_valid;
 wire [1:0] tile_region;
 wire [18:0] tile_addr,sprite_addr;
 wire [31:0] tile_data;
 wire [31:0] sprite_data; wire [7:0] red,green,blue;
 wire pixel_ce,hblank,vblank,hsync,vsync,visible,cpu_vblank;
 wire [15:0] late_lines,late_frames;
 licensed_upl_robokid_video #(.DYNAMIC_PROFILE(1)) video(.board_profile(profile),.clk(clk),.reset(reset),.scroll_x(scroll_x),.scroll_y(scroll_y),.layer_enable(layer_enable),.flip_screen(1'b0),.overdraw(1'b0),
 .vram_select(vram_select),.vram_address(vram_address),.vram_data(vram_data),.sprite_mem_address(sprite_mem_address),.sprite_mem_data(sprite_mem_data),.palette_address(palette_address),.palette_data(palette_data),
 .tile_rom_req(tile_req),.tile_rom_ready(tile_ready),.tile_rom_region(tile_region),.tile_rom_address(tile_addr),.tile_rom_valid(tile_valid),.tile_rom_data(tile_data),
 .sprite_rom_req(sprite_req),.sprite_rom_ready(sprite_ready),.sprite_rom_address(sprite_addr),.sprite_rom_valid(sprite_valid),.sprite_rom_data(sprite_data),.*);
 reg [18:0] main_addr=0; reg [17:0] sound_addr=0;
 wire main_req=1,sound_req=1; wire main_wait_n,sound_wait_n;
 wire [7:0] main_data,sound_data;
 wire mem_req,mem_ready;wire [21:0] mem_addr;
 reg mem_valid=0;reg [31:0] mem_data=0;
 licensed_upl_robokid_rom_mux mux(.*);
 integer cycles=0,delay=0,lat=7,divcpu=12,divsnd=17,mask=15,reads=0;
 reg [21:0] accepted;
 assign mem_ready=delay==0;
 // Repeated tile art with per-plane phase and scrolling; every cache miss shares
 // a backend with both CPUs and the sprite reader. Delay sweeps cover refresh.
 always @(posedge clk)begin
   cycles<=cycles+1;
   combined_data<=scene[(bank_select*1024)+(vram_address>>1)];
   for(integer bank=0;bank<4;bank++)bank_data[bank]<=scene[bank*1024+(vram_address>>1)];
   palette_data<=scene[4096+(palette_address>>1)];
   sprite_mem_data<=scene[5120+(sprite_mem_address>>1)];
   if(!reset)begin
    if(main_wait_n&&cycles%divcpu==0)main_addr<=main_addr+4;
    if(sound_wait_n&&cycles%divsnd==0)sound_addr<=sound_addr+4;
    mem_valid<=0;
    if(mem_req&&mem_ready)begin accepted<=mem_addr;delay<=lat+((reads%40==0)?3:0);reads<=reads+1;end
    else if(delay>0)begin delay<=delay-1;if(delay==1)begin mem_valid<=1;mem_data<=romwords[accepted>>2];end end
   end
 end
 integer old_late=0,rows=0,black_rows=0,nonzero=0,px=0,worst=0,spent=0,fd=0;
 always @(negedge clk)if(!reset)begin
  if(video.line_busy)spent++;else if(spent!=0)begin if(spent>worst)worst=spent;spent=0;end
  if(pixel_ce&&visible)begin
   px++;if({red,green,blue}!=0)nonzero++;
   if(fd!=0&&rows>=192)$fwrite(fd,"%c%c%c",red,green,blue);
   if(px==256)begin rows++;if(nonzero==0)black_rows++;px=0;nonzero=0;end
  end
  if(late_lines!=old_late)begin old_late=late_lines;if(old_late<=5)$display("MISS y=%0d tag=%0d cycles=%0d",video.y,video.render_tag,spent);end
  if(rows==192&&px==0&&pixel_ce&&visible)begin $display("FIRST scene=%0d late=%0d black=%0d",scene_id,late_lines,black_rows);black_rows=0;end
  if(rows==384)begin
   $display("RESULT scene=%0d delay=%0d rows=%0d black=%0d late=%0d worst=%0d reads=%0d",scene_id,lat,rows,black_rows,late_lines,worst,reads);
   if(fd!=0)$fclose(fd);
   $finish;
  end
 end
 string picture;
 initial begin
  if($value$plusargs("LAT=%d",lat))begin end
  if($value$plusargs("PHYSICAL=%d",physical))begin end
  if($value$plusargs("SET=%s",game))begin end
  if(game=="mnight")profile=1;
  if($value$plusargs("MASK=%d",mask))begin end
  if($value$plusargs("CPU=%d",divcpu))begin end
  if($value$plusargs("PICTURE=%s",picture))begin fd=$fopen(picture,"wb");$fwrite(fd,"P6\n256 192\n255\n");end
  if($value$plusargs("SCENE=%d",scene_id))begin end
  if(game=="mnight")begin
    $readmemh($sformatf("private_sim_roms/p004_mnight_%0d.hex",scene_id),scene);
    $readmemh($sformatf("private_sim_roms/p004_mnight_%0d_ctrl.hex",scene_id),ctrl);
  end else begin
    $readmemh($sformatf("private_sim_roms/p003_replay_%0d.hex",scene_id),scene);
  $readmemh($sformatf("private_sim_roms/p003_replay_%0d_ctrl.hex",scene_id),ctrl);
  end
  $readmemh({"private_sim_roms/",game,"_words.hex"},romwords);
  scroll_x=ctrl[0];scroll_y=ctrl[1];
  repeat(4)@(negedge clk);reset=0;
 end
 initial begin #50000000;$fatal(1,"timeout");end
endmodule



