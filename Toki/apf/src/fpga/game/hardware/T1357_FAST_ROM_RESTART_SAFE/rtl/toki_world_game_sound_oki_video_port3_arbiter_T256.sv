// Copyright (c) 2026 BAZSET. T230 3-client original World
// MiSTer physical SDRAM port3 owner-arbitrated source-only frontend.
// Client priorities: initial immutable original MAME CHAR preload,
// per-frame physical work-RAM VIDEO snapshot, live BG/FG/sprite ROM reads.
// Each independent request toggle is mapped into a new PHY request parity.
// Do not bypass CHR upload or read unready BRAM. No copyrighted ROM in HDL.
module toki_world_game_sound_oki_video_port3_arbiter_T256(
 input wire clk_sys,reset,
 input wire [4:0] client_reset,
 input wire [24:1] char_addr,
 input wire [3:0] char_len,
 input wire char_req,
 output reg char_ack,
 output wire char_valid,char_owner,
 output wire [15:0] char_data,
 input wire [24:1] sound_addr,
 input wire [3:0] sound_len,
 input wire sound_req,
 output reg sound_ack,
 output wire sound_valid,sound_owner,
 output wire [15:0] sound_data,
 input wire [24:1] oki_addr,
 input wire [3:0] oki_len,
 input wire oki_req,
 output reg oki_ack,
 output wire oki_valid,oki_owner,
 output wire [15:0] oki_data,
 input wire [24:1] vram_addr,
 input wire [3:0] vram_len,
 input wire vram_req,
 output reg vram_ack,
 output wire vram_valid,vram_owner,
 output wire [15:0] vram_data,
 input wire [24:1] gfx_addr,
 input wire [3:0] gfx_len,
 input wire gfx_req,
 output reg gfx_ack,
 output wire gfx_valid,gfx_owner,
 output wire [15:0] gfx_data,
 output reg [24:1] phy_addr3,
 output reg [3:0] phy_len3,
 output reg phy_req3,
 input wire phy_ack3,phy_burst_valid,phy_burst_owner,
 input wire [15:0] phy_burst_dout,
 output reg [31:0] char_grants,sound_grants,oki_grants,video_grants,graphics_grants,
 output reg [31:0] completed_requests,
 output reg [31:0] foreign_beats,
 output reg error
);
 localparam [2:0] CHAR=0,SOUND=1,OKI=2,VRAM=3,GFX=4;
 reg busy=0;
 reg active_token=0,drop_reply=0;
 reg [2:0] active_client=CHAR;
 reg [3:0] beats=0,expected=0;
 wire pending_char=(!client_reset[0] && char_req!=char_ack);
 wire pending_sound=(!client_reset[1] && sound_req!=sound_ack);
 wire pending_oki=(!client_reset[2] && oki_req!=oki_ack);
 wire pending_video=(!client_reset[3] && vram_req!=vram_ack);
 wire pending_gfx=(!client_reset[4] && gfx_req!=gfx_ack);
 wire take_char=!busy&&pending_char;
 wire take_sound=!busy&&!pending_char&&pending_sound;
 wire take_oki=!busy&&!pending_char&&!pending_sound&&pending_oki;
 wire take_video=!busy&&!pending_char&&!pending_sound&&!pending_oki&&pending_video;
 wire take_gfx=!busy&&!pending_char&&!pending_sound&&!pending_oki&&!pending_video&&pending_gfx;
 wire physical_beat=busy && phy_burst_valid && phy_burst_owner;
 wire beat=physical_beat && !drop_reply && !client_reset[active_client] && !reset;
 assign char_valid=beat && active_client==CHAR;
 assign sound_valid=beat && active_client==SOUND;
 assign oki_valid=beat && active_client==OKI;
 assign vram_valid=beat && active_client==VRAM;
 assign gfx_valid=beat && active_client==GFX;
 assign char_owner=phy_burst_owner;
 assign sound_owner=phy_burst_owner;
 assign oki_owner=phy_burst_owner;
 assign vram_owner=phy_burst_owner;
 assign gfx_owner=phy_burst_owner;
 assign char_data=phy_burst_dout;
 assign sound_data=phy_burst_dout;
 assign oki_data=phy_burst_dout;
 assign vram_data=phy_burst_dout;
 assign gfx_data=phy_burst_dout;
 always @(posedge clk_sys)begin
  if(reset)begin
   busy<=0;active_client<=CHAR;active_token<=0;drop_reply<=0;
   char_ack<=0;sound_ack<=0;oki_ack<=0;vram_ack<=0;gfx_ack<=0;
   phy_addr3<=0;phy_len3<=1;phy_req3<=0;
   beats<=0;expected<=0;
   char_grants<=0;sound_grants<=0;oki_grants<=0;video_grants<=0;graphics_grants<=0;
   completed_requests<=0;foreign_beats<=0;error<=0;
  end else begin
   if(client_reset[0])char_ack<=0;
   if(client_reset[1])sound_ack<=0;
   if(client_reset[2])oki_ack<=0;
   if(client_reset[3])vram_ack<=0;
   if(client_reset[4])gfx_ack<=0;
   if(busy&&client_reset[active_client])drop_reply<=1;
   if(!busy)begin
   if(take_char || take_sound || take_oki || take_video || take_gfx)begin
    busy<=1;drop_reply<=0;
    beats<=0;
    phy_req3<=~phy_req3;
    if(take_char)begin
     active_client<=CHAR;expected<=char_len;active_token<=char_req;
     phy_addr3<=char_addr;phy_len3<=char_len;
     char_grants<=char_grants+1'b1;
     if(char_len<1 || char_len>8)error<=1;
    end else if(take_sound)begin
     active_client<=SOUND;expected<=sound_len;active_token<=sound_req;
     phy_addr3<=sound_addr;phy_len3<=sound_len;
     sound_grants<=sound_grants+1'b1;
     if(sound_len<1 || sound_len>8)error<=1;
    end else if(take_oki)begin
     active_client<=OKI;expected<=oki_len;active_token<=oki_req;
     phy_addr3<=oki_addr;phy_len3<=oki_len;
     oki_grants<=oki_grants+1'b1;
     if(oki_len<1 || oki_len>8)error<=1;
    end else if(take_video)begin
     active_client<=VRAM;expected<=vram_len;active_token<=vram_req;
     phy_addr3<=vram_addr;phy_len3<=vram_len;
     video_grants<=video_grants+1'b1;
     if(vram_len<1 || vram_len>8)error<=1;
    end else begin
     active_client<=GFX;expected<=gfx_len;active_token<=gfx_req;
     phy_addr3<=gfx_addr;phy_len3<=gfx_len;
     graphics_grants<=graphics_grants+1'b1;
     if(gfx_len<1 || gfx_len>8)error<=1;
    end
   end
  end else begin
   if(phy_burst_valid && !phy_burst_owner)
     foreign_beats<=foreign_beats+1'b1;
   if(physical_beat)begin
    if(beats>=expected)error<=1;
    beats<=beats+4'd1;
   end
   if(phy_ack3==phy_req3)begin
    if(beats==expected || (physical_beat && beats+4'd1==expected))begin
     if(!drop_reply&&!client_reset[active_client])case(active_client)
      CHAR:char_ack<=active_token;
      SOUND:sound_ack<=active_token;
      OKI:oki_ack<=active_token;
      VRAM:vram_ack<=active_token;
      GFX:gfx_ack<=active_token;
      default:error<=1;
     endcase
     busy<=0;beats<=0;drop_reply<=0;
     completed_requests<=completed_requests+1'b1;
    end else error<=1;
   end
  end
 end
 end
endmodule
