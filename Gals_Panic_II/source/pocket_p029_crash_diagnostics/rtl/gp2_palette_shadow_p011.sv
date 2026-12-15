// U742 private background palette shadow, exact original MAME shared
// 256 x 16-bit xGRB_555 BG8 CLUT at main CPU 0x310000..0x3101fe.
// TWO synchronous read ports support both BG8 layers in the pixel mixer.
// CRITICAL: cannot shadow a write before the original physical SDRAM ACK.
// A hardware owner must obey same 68k write byte strobes and no ROM loader.
module gp2_mame_bg8_palette_shadow #(
 parameter BAD_ACK_BYPASS=0
)(
 input wire clk,reset,gp2_active,game_ready,ioctl_download,
 input wire special_profile,frame_latch,video_blank,
 input wire[23:1]main_addr,
 input wire[23:0]main_cs,
 input wire main_as_n,main_rw_n,main_uds_n,main_lds_n,
 input wire[15:0]main_data_out,
 input wire main_ext_dtack_n,
 input wire committed_write,input wire[24:0]committed_addr,
 input wire[15:0]committed_data,input wire[1:0]committed_be,
 input wire[7:0]index0,index1,
 output wire[15:0]palette0,palette1
);
wire is_palette_addr=(main_addr>=23'h188000&&main_addr<=23'h1880ff);
wire cpu_commit=gp2_active&&game_ready&&!reset&&!ioctl_download&&
 !main_as_n&&!main_rw_n&&(!main_uds_n||!main_lds_n)&&
 main_cs[4]&&is_palette_addr&&(BAD_ACK_BYPASS||!main_ext_dtack_n);
wire phys_commit=gp2_active&&game_ready&&!reset&&!ioctl_download&&committed_write&&
 committed_addr>=25'h1949010&&committed_addr<25'h1949110;
wire write_en=special_profile?cpu_commit:phys_commit;
wire[7:0]word_addr=special_profile?main_addr[8:1]:(committed_addr[7:0]-8'h10);
wire[15:0]commit_data=special_profile?main_data_out:committed_data;
wire commit_hi=special_profile?!main_uds_n:committed_be[1];
wire commit_lo=special_profile?!main_lds_n:committed_be[0];

// The CPU/physical SDRAM commit path is unchanged. Only SE's displayed
// palette is frame coherent. Swap at a blanking-only boundary, then copy
// the newly published bank to the next staging bank. CPU writes always
// win over copy, and per-byte dirty bits preserve all post-swap commits.
// Original non-SE one-clock live palette path remains bank zero.
reg front=0,copy_active=0,copy_valid=0;
reg[7:0]copy_index=0,copy_index_d=0;
// P003 lazy dirty tracking: one 32-bit MLAB row per 16 palette entries.
// Keep dirty read addresses independent: copy_step already excludes writes.
// This eliminates write_en from the copy dirty lookup, so late physical ACK
// gates palette write enables directly, not via an MLAB address/read mux.
// Shared synchronous writes and per-view last-write forwarding are retained.
reg [15:0] dirty_group_valid=0;
wire [31:0] dirty_write_q,dirty_copy_q;
wire [3:0] dirty_write_group=word_addr[7:4],dirty_write_pixel=word_addr[3:0];
wire [3:0] dirty_copy_group=copy_index[7:4],dirty_copy_pixel=copy_index[3:0];
wire [31:0] dirty_write_current=dirty_group_valid[dirty_write_group]?dirty_write_q:32'd0;
wire [31:0] dirty_copy_current=dirty_group_valid[dirty_copy_group]?dirty_copy_q:32'd0;
wire [1:0] dirty_pair=dirty_copy_current[{dirty_copy_pixel,1'b0}+:2];
wire [31:0] dirty_updated=dirty_write_current|({30'd0,commit_hi,commit_lo}<<{dirty_write_pixel,1'b0});
wire enabled=gp2_active&&game_ready&&!reset&&!ioctl_download;
wire swap=enabled&&special_profile&&frame_latch&&video_blank&&!copy_active;
wire copying=enabled&&special_profile&&copy_active&&video_blank;
wire copy_step=copying&&copy_valid&&copy_index_d==copy_index&&!write_en;
wire dirty_clear=!enabled||!special_profile||swap;
wire dirty_write=copy_active&&write_en&&(commit_hi||commit_lo);
gp2_p011_valid_mlab #(.WIDTH(32),.VIEWS(2)) dirty_ram(
 .clk(clk),.clear(dirty_clear),.we(dirty_write),
 .wa({1'b0,dirty_write_group}),.wd(dirty_updated),
 .ra({1'b0,dirty_copy_group,1'b0,dirty_write_group}),.rd({dirty_copy_q,dirty_write_q}));
wire[7:0]read0_index=copying?copy_index:index0;
wire[15:0]q0[0:1],q1[0:1];
wire[15:0]copy_data=front?q0[1]:q0[0];
wire[7:0]write_addr=write_en?word_addr:copy_index;
wire[15:0]write_data=write_en?commit_data:copy_data;
wire write_hi=(write_en&&commit_hi)||(copy_step&&!dirty_pair[1]);
wire write_lo=(write_en&&commit_lo)||(copy_step&&!dirty_pair[0]);

assign palette0=(special_profile&&front)?q0[1]:q0[0];
assign palette1=(special_profile&&front)?q1[1]:q1[0];
always @(posedge clk)begin
 if(!enabled||!special_profile)begin
  front<=0;copy_active<=0;copy_valid<=0;copy_index<=0;copy_index_d<=0;
  dirty_group_valid<=0;
 end else if(swap)begin
  front<=!front;copy_active<=1;copy_index<=0;copy_valid<=0;
  dirty_group_valid<=0;
 end else begin
  copy_valid<=copying;copy_index_d<=copy_index;
  if(copy_active&&write_en)begin
   if(commit_hi||commit_lo)begin
    dirty_group_valid[dirty_write_group]<=1'b1;

   end
  end
  if(copy_step)begin
   if(copy_index==8'hff)begin copy_active<=0;copy_valid<=0;end
   else copy_index<=copy_index+1'b1;
  end
 end
end
genvar bank;
generate for(bank=0;bank<2;bank=bank+1)begin: palette_bank
 (* ramstyle="M10K, no_rw_check" *) reg[15:0] pal0[0:255];
 (* ramstyle="M10K, no_rw_check" *) reg[15:0] pal1[0:255];
 reg[15:0] out0,out1;
 if(bank==0)begin: live_collision
  reg[1:0] hit0=0,hit1=0;
  reg[15:0] forward_data=0;
  always @(posedge clk)begin
   hit0<=(!special_profile&&enabled&&read0_index==write_addr)?{hi_we,lo_we}:2'b00;
   hit1<=(!special_profile&&enabled&&index1==write_addr)?{hi_we,lo_we}:2'b00;
   if(!special_profile&&write_en)forward_data<=write_data;
  end
  assign q0[bank]={hit0[1]?forward_data[15:8]:out0[15:8],hit0[0]?forward_data[7:0]:out0[7:0]};
  assign q1[bank]={hit1[1]?forward_data[15:8]:out1[15:8],hit1[0]?forward_data[7:0]:out1[7:0]};
 end else begin: unchanged_se_bank
  assign q0[bank]=out0;assign q1[bank]=out1;
 end
 wire is_back=special_profile?(front!=(bank!=0)):(bank==0);
 wire hi_we=is_back&&write_hi;
 wire lo_we=is_back&&write_lo;
 always @(posedge clk)begin
  out0<=pal0[read0_index];
  out1<=pal1[index1];
  if(hi_we)begin pal0[write_addr][15:8]<=write_data[15:8];pal1[write_addr][15:8]<=write_data[15:8];end
  if(lo_we)begin pal0[write_addr][7:0]<=write_data[7:0];pal1[write_addr][7:0]<=write_data[7:0];end
 end
end endgenerate
endmodule
