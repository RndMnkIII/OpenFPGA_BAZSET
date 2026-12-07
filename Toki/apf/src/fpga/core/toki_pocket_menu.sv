// Toki Pocket in-game settings. Both native and in-game controls share
// the APF option bank. The raster and sound clocks continue during pause.
module toki_pocket_menu(
 input wire clk, enabled, input wire [31:0] packet, input wire [59:0] values,
 input wire write_ready, output reg write_pending=0,
 output reg [31:0] write_addr=0, output reg [31:0] write_data=0,
 output reg save=0, output reg manual_toggle=0, output wire pause, output wire block_player_one,
 output reg [1:0] page=0, output reg [2:0] row=0
);
 localparam MAIN=2'd1, CHEATS=2'd2, EXTRAS=2'd3;
 wire valid=packet[31:28]>=1 && packet[31:28]<=3;
 wire [9:0] keys=packet[9:0];
 reg [9:0] last=10'h3ff;
 wire [9:0] press=keys & ~last;
 wire chord=&keys[9:8];
 reg chord_ready=0, consume=1, left_tap=0, right_tap=0;
 wire [2:0] last_row=(page==MAIN)?3'd4:(page==CHEATS)?3'd7:3'd6;
 reg [3:0] option_index, max_value, next_value;
 wire [3:0] value=values[4*option_index+:4];
 wire change=(max_value==1)?press[4]:(press[2]||press[3]);
 assign pause=page!=0;
 assign block_player_one=pause||consume;

 always @* begin
  option_index=0;
  max_value=1;
  case(page)
   CHEATS: case(row)
    0: option_index=2; // Infinite Lives
    1: option_index=6; // Invincibility
    2: option_index=7; // Freeze Stage Timer
    3: begin option_index=1; max_value=6; end // Always Have Weapon
    4: option_index=4; // Sneakers
    5: option_index=5; // Helmet
    6: option_index=8; // Disable Flying Skulls
    7: begin option_index=3; max_value=5; end // Starting Level
   endcase
   EXTRAS: case(row)
    0: begin option_index=0; max_value=7; end // Autofire
    1: option_index=10; // Title Screen
    2: option_index=9;  // Early Toki
    3: begin option_index=14; max_value=8; end // Victory Animations
    4: option_index=11; // Weight Artwork
    5: begin option_index=12; max_value=2; end // Ice Platform
    6: option_index=13; // Blastums Attacks
    default: ;
   endcase
   default: ;
  endcase
  if(max_value==1) next_value={3'b0,!value[0]};
  else if(press[2]) next_value=(value==0)?max_value:value-4'd1;
  else next_value=(value==max_value)?4'd0:value+4'd1;
 end

 always @(posedge clk) begin
  save<=0;
  if(write_ready) write_pending<=0;
  if(!enabled) begin
   page<=0; row<=0; last<=10'h3ff; chord_ready<=0; consume<=1;
   left_tap<=0; right_tap<=0; write_pending<=0;
  end else if(!valid) begin
   // Keep a paused game paused when a controller loses its connection.
   last<=10'h3ff; chord_ready<=0; consume<=1; left_tap<=0; right_tap<=0;
  end else begin
   last<=keys;
   if(keys==0) consume<=0;
   if(keys[9:8]==0) chord_ready<=1;
   if(chord && chord_ready) begin
    chord_ready<=0; consume<=1; left_tap<=0; right_tap<=0;
    page<=pause?2'd0:MAIN; row<=0;
   end else if(pause) begin
    if(press[5]) begin
     if(page==MAIN) consume<=1;
     page<=(page==MAIN)?2'd0:MAIN;
     row<=(page==CHEATS)?3'd1:(page==EXTRAS)?3'd2:3'd0;
    end else if(press[0]) row<=(row==0)?last_row:row-3'd1;
    else if(press[1]) row<=(row==last_row)?3'd0:row+3'd1;
    else if(page==MAIN && press[4]) case(row)
     0: begin page<=0; consume<=1; end
     1: begin page<=CHEATS; row<=0; end
     2: begin page<=EXTRAS; row<=0; end
     3: begin page<=0; consume<=1; save<=1; end
     4: if(!write_pending) begin
      write_addr<=32'h1100003c; write_data<=1; write_pending<=1; page<=0; consume<=1;
     end
     default: ;
    endcase
    else if(page!=MAIN && change && !write_pending) begin
     write_addr<=32'h11000000+{26'd0,option_index,2'b00};
     write_data<={28'd0,next_value};
     write_pending<=1;
    end
   end else if(!consume) begin
    // A solo L tap requests scores on release. A chord never requests a save.
    if(press[8] && !keys[9]) left_tap<=1;
    if(press[9] && !keys[8]) right_tap<=1;
    if(!keys[9]) begin
     if(right_tap && !keys[8]) manual_toggle<=~manual_toggle;
     right_tap<=0;
    end
    if(!keys[8]) begin
     if(left_tap && !keys[9]) save<=1;
     left_tap<=0;
    end
   end
  end
 end
endmodule

// Layout on the 256x224 active raster. Latch the coherent host snapshot at
// frame start so the cursor, labels and value fields update together.
module toki_pocket_menu_video(
 input wire clk, pixel_toggle, de,
 input wire [8:0] x, y,
 input wire [23:0] game_rgb,
 input wire [64:0] state,
 output reg [23:0] rgb
);
 localparam MAIN=2'd1, CHEATS=2'd2, EXTRAS=2'd3;
 localparam [23:0] BODY=24'h101b25, BAR=24'h1c3439, SELECTED=24'h2b4949,
                   TEXT=24'hf1efdd, ACCENT=24'hffda78, VALUE=24'h85e0c3;
 reg [64:0] frame=0;
 reg seen=0;
 // toki_raster_counters exposes x=0..255 and y=16..239 as active video.
 wire [7:0] line_y=y[7:0]-8'd16;
 always @(posedge clk) if(pixel_toggle!=seen) begin
  seen<=pixel_toggle;
  if(x==0 && y==15) frame<=state;
 end

 wire [1:0] page=frame[64:63];
 wire [2:0] cursor=frame[62:60];
 wire [59:0] values=frame[59:0];
 wire [3:0] text_row=line_y[7:4];
 wire is_entry=(text_row>=2 && text_row<=9);
 wire focused=is_entry && text_row=={1'b0,cursor}+4'd2;
 wire [4:0] column=x[7:3];
 reg [255:0] text;
 reg [103:0] field;
 reg [7:0] c;
 reg [7:0] font[0:767];
 initial $readmemh("game/hardware/T1357_FAST_ROM_RESTART_SAFE/rtl/bazset_stereo_font.hex",font);

 function automatic [103:0] onoff(input bit on);
  onoff=on?"           ON":"          OFF";
 endfunction
 function automatic [103:0] weapon(input [3:0] index);
  case(index)
   1: weapon="  Normal Shot";
   2: weapon="    Big Balls";
   3: weapon="      Whirler";
   4: weapon="       Flamer";
   5: weapon="         Lava";
   6: weapon="     Threeway";
   default: weapon="          Off";
  endcase
 endfunction
 function automatic [103:0] rate(input [3:0] index);
  case(index)
   1: rate="         5 Hz";
   2: rate="         8 Hz";
   3: rate="        10 Hz";
   4: rate="        12 Hz";
   5: rate="        15 Hz";
   6: rate="        20 Hz";
   7: rate="        30 Hz";
   default: rate="          Off";
  endcase
 endfunction

 always @* begin
  text="                                ";
  field="             ";
  case(text_row)
   0: case(page)
    MAIN:   text="  Game Menu               PAUSED";
    CHEATS: text="  Cheats                  PAUSED";
    EXTRAS: text="  Arcade Extras           PAUSED";
    default: ;
   endcase
   11: text=(page==MAIN)?"  A Select      B Resume        ":"  A Toggle  L/R Change  B Back  ";
   13: text="https://www.patreon.com/c/bazset";
   default: case(page)
    MAIN: case(text_row)
     2: text="  Resume Game                   ";
     3: text="  Cheats                     >  ";
     4: text="  Arcade Extras              >  ";
     5: text="  Save High Scores              ";
     6: text="  Reset Game                    ";
     default: ;
    endcase
    CHEATS: case(text_row)
     2: begin text="  Infinite Lives                "; field=onoff(values[8]); end
     3: begin text="  Invincible (No Pits)          "; field=onoff(values[24]); end
     4: begin text="  Freeze Stage Timer            "; field=onoff(values[28]); end
     5: begin text="  Always Have Weapon            "; field=weapon(values[7:4]); end
     6: begin text="  Sneakers                      "; field=onoff(values[16]); end
     7: begin text="  Helmet                        "; field=onoff(values[20]); end
     8: begin text="  Disable Flying Skulls         "; field=onoff(values[32]); end
     9: begin text="  Starting Level                "; field={"      Level ",8'd49+{4'd0,values[15:12]}}; end
     default: ;
    endcase
    EXTRAS: case(text_row)
     2: begin text="  Autofire                      "; field=rate(values[3:0]); end
     3: begin text="  Title Screen                  "; field=values[40]?"JuJu Densetsu":"         Toki"; end
     4: begin text="  Early Toki                    "; field=onoff(values[36]); end
     5: begin
      text="  Victory Animations            ";
      case(values[59:56])
       0: field="     Original";
       1: field="  Stage Style";
       2: field="      Default";
       default: field={"  Alternate ",8'd46+{4'd0,values[59:56]}};
      endcase
     end
     6: begin text="  Weight Artwork                "; field=values[44]?"  Unused Pink":"     Original"; end
     7: begin
      text="  Ice Platform                  ";
      case(values[51:48])
       1: field="  Alternate A";
       2: field="  Alternate B";
       default: field="     Original";
      endcase
     end
     8: begin text="  Blastums Attacks              "; field=values[52]?"     Vertical":"     Original"; end
     10: text="  Reset applies Blastums        ";
     default: ;
    endcase
    default: ;
   endcase
  endcase
  c=text[255-column*8-:8];
  if(page!=MAIN && is_entry && column>=19 && field[103-(column-19)*8-:8]!=8'h20)
   c=field[103-(column-19)*8-:8];
  if(focused && column==0) c=8'h3e;
 end
 wire [9:0] font_addr={c[6:0]-7'h20,line_y[3:1]};
 wire [7:0] bits=font[font_addr];

 always @* begin
  rgb=game_rgb;
  if(de && page!=0) begin
   rgb=focused?SELECTED:((text_row==0 || text_row==13)?BAR:BODY);
   if(c>=8'h20 && c<8'h80 && bits[3'd7-x[2:0]])
    rgb=focused||text_row==0?ACCENT:(text_row==13 || (page!=MAIN && is_entry && column>=19 && c!=text[255-column*8-:8]))?VALUE:TEXT;
  end
 end
endmodule
