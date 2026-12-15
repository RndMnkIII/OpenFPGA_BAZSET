// GP2-only exact Asia MRA header; fresh pre/post ROM0 epoch.
module gp2_m1415_header_epoch #(parameter [26:0] EXPECTED_BYTES=27'h2a00000)(
input wire clk,reset,ioctl_download,ioctl_wr,
input wire[15:0]ioctl_index, input wire[26:0]ioctl_addr,
input wire[15:0]ioctl_dout,input wire rom_loaded,
output wire[7:0]game_id,output wire game_valid,marker_seen,invalid_marker,
output wire legacy_family_signature_seen,output wire[26:0]expected_rom_bytes);
wire rom0=ioctl_download&&ioctl_index==0;
wire meta=ioctl_download&&ioctl_index==1;
reg last_rom0,last_meta,ever_rom0,pre_pending,swap_bytes;
reg[2:0]stage;
localparam [31:0] SIZE_WORD={5'b0,EXPECTED_BYTES};
reg hi_match,lo_match;
reg [1:0] profile;
wire [31:0] profile_size=profile==2?32'h02ac0000:profile==1?32'h02a80000:SIZE_WORD;
wire exact_size=hi_match&&lo_match;
wire complete_header=stage==3&&exact_size;
assign game_valid=complete_header&&!meta;
assign game_id=game_valid?(8'h40+{6'b0,profile}):8'hff;
assign marker_seen=stage!=0;
assign invalid_marker=stage==4||(stage==3&&!exact_size);
assign legacy_family_signature_seen=0;
assign expected_rom_bytes=game_valid?profile_size[26:0]:27'd0;
always @(posedge clk)begin
 if(reset)begin
  profile<=0;last_rom0<=0;last_meta<=0;ever_rom0<=0;pre_pending<=0;swap_bytes<=0;stage<=0;hi_match<=(SIZE_WORD[31:16]==16'd0);lo_match<=(SIZE_WORD[15:0]==16'd0);
 end else begin
  last_rom0<=rom0;last_meta<=meta;
  if(rom0&&!last_rom0)begin
   ever_rom0<=1;pre_pending<=0;
   if(!(pre_pending&&complete_header))begin stage<=0;hi_match<=(SIZE_WORD[31:16]==16'd0);lo_match<=(SIZE_WORD[15:0]==16'd0);end
  end
  if(meta&&!last_meta)begin
   // A valid completed previous ROM distinguishes a fresh pre-header from
   // the late header belonging to an incomplete current stream.
   pre_pending<=!ever_rom0||rom_loaded||pre_pending;
   stage<=0;hi_match<=(SIZE_WORD[31:16]==16'd0);lo_match<=(SIZE_WORD[15:0]==16'd0);swap_bytes<=0;
   if(ioctl_wr)begin
    if(ioctl_addr==0&&(ioctl_dout==16'hba40||ioctl_dout==16'h40ba||ioctl_dout==16'hba41||ioctl_dout==16'h41ba||ioctl_dout==16'hba42||ioctl_dout==16'h42ba))begin
     stage<=1;swap_bytes<=ioctl_dout==16'h40ba||ioctl_dout==16'h41ba||ioctl_dout==16'h42ba;profile<=(ioctl_dout==16'hba42||ioctl_dout==16'h42ba)?2:(ioctl_dout==16'hba41||ioctl_dout==16'h41ba)?1:0;
    end else stage<=4;
   end
  end else if(meta&&ioctl_wr)begin
   case(stage)
    0:if(ioctl_addr==0&&(ioctl_dout==16'hba40||ioctl_dout==16'h40ba||ioctl_dout==16'hba41||ioctl_dout==16'h41ba||ioctl_dout==16'hba42||ioctl_dout==16'h42ba))begin stage<=1;swap_bytes<=ioctl_dout==16'h40ba||ioctl_dout==16'h41ba||ioctl_dout==16'h42ba;profile<=(ioctl_dout==16'hba42||ioctl_dout==16'h42ba)?2:(ioctl_dout==16'hba41||ioctl_dout==16'h41ba)?1:0;end else stage<=4;
    1:if(ioctl_addr==2)begin hi_match<=(swap_bytes?{ioctl_dout[7:0],ioctl_dout[15:8]}:ioctl_dout)==profile_size[31:16];stage<=2;end else stage<=4;
    2:if(ioctl_addr==4)begin lo_match<=(swap_bytes?{ioctl_dout[7:0],ioctl_dout[15:8]}:ioctl_dout)==profile_size[15:0];stage<=3;end else stage<=4;
    default:stage<=4;
   endcase
  end
 end
end
endmodule
