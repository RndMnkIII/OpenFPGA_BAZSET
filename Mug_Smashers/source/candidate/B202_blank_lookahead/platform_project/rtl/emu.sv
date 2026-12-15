// B76 diagnostic map-only MiSTer binding. Do NOT program on hardware.
module emu (
    `include "emu_ports.vh"
);
    wire clk_sys,mem_clk,mem_pin_clk,locked,started,boot_fault,backend_fault,profile_fault;
    wire [15:0] dq_out;
    wire dq_oe;
    wire [1:0] dqm;
    wire raw_cs,raw_cke;
    wire [2:0] raw_cmd;
    wire [12:0] raw_addr;
    wire [1:0] raw_ba,raw_dqm;
    wire [15:0] pin_data;
    wire pin_oe;
    wire hb,vb;
    wire [127:0] status;
    wire [1:0] hps_buttons;
    wire direct_video,forced_scandoubler;
    pll pll(.refclk(CLK_50M),.rst(RESET),.outclk_0(clk_sys),.outclk_1(mem_clk),.outclk_2(mem_pin_clk),.locked);
`ifdef B76_XS_PROFILE
    localparam integer PROFILE=1;
`else
    localparam integer PROFILE=0;
`endif
    b72_portable_platform #(.PROFILE(PROFILE),.MEM_HZ(62880000),.POWERUP(14000),.REFRESH_MAX(450),.T_RCD(2),.T_RAS(4),.T_RP(2),.T_RC(6),.T_WR(2),.T_RTP(1),.T_RFC(5),.T_MRD(2)) binding(
        .clk(clk_sys),.mem_clk,.reset_async(RESET),.pll_locked(locked),.mute(status[5]),
        .HPS_BUS,.sw1_n(8'he1),.sw2_n(8'hda),
        .CLK_VIDEO,.CE_PIXEL,.VGA_HS,.VGA_VS,.VGA_DE,.VGA_HB(hb),.VGA_VB(vb),.VGA_SCALER,
        .VGA_R,.VGA_G,.VGA_B,.AUDIO_L(AUDIO_L),.AUDIO_R(AUDIO_R),.direct_video,.forced_scandoubler,
        .hps_buttons,.status,.started,.boot_fault,.backend_fault,.profile_fault,
        .sd_cke(raw_cke),.sd_ncs(raw_cs),.sd_nras(raw_cmd[2]),
        .sd_ncas(raw_cmd[1]),.sd_nwe(raw_cmd[0]),.sd_a(raw_addr),.sd_ba(raw_ba),
        .sd_dqm(raw_dqm),.dq_out,.dq_oe,.dq_in(SDRAM_DQ)
    );
    // Independent shifted external SDR clock; diagnostic profile, physical aperture unverified.
    assign SDRAM_CLK=mem_pin_clk;
    wire pin_cke;
    baz_sdr_pin_launch pad_launch(.clk(mem_clk),.rst(RESET||!locked),
       .cs(raw_cs),.cke(raw_cke),.cmd(raw_cmd),.addr(raw_addr),.ba(raw_ba),.dqm(raw_dqm),.data(dq_out),.oe(dq_oe),
       .pin_cs(SDRAM_nCS),.pin_cke(pin_cke),.pin_cmd({SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE}),
       .pin_addr(SDRAM_A),.pin_ba(SDRAM_BA),.pin_dqm(dqm),.pin_data,.pin_oe);
    assign SDRAM_CKE=PROFILE==1?1'b1:pin_cke;
    assign {SDRAM_DQMH,SDRAM_DQML}=dqm;
    assign SDRAM_DQ=pin_oe?pin_data:16'bz;
    wire [11:0] arx=status[19:18]==1?12'd0:status[19:18]==2?12'd1:status[19:18]==3?12'd16:12'd4;
    wire [11:0] ary=status[19:18]==1?12'd0:status[19:18]==2?12'd1:status[19:18]==3?12'd9:12'd3;
    wire [12:0] scaled_x,scaled_y;
    wire [2:0] scale_mode=status[21:20]==1?3'd1:status[21:20]==2?3'd4:3'd0;
    video_freak vf(.CLK_VIDEO,.CE_PIXEL,.VGA_VS,.HDMI_WIDTH,.HDMI_HEIGHT,.VGA_DE(),.VIDEO_ARX(scaled_x),.VIDEO_ARY(scaled_y),
      .VGA_DE_IN(VGA_DE),.ARX(arx),.ARY(ary),.CROP_SIZE(12'd0),.CROP_OFF(5'd0),.SCALE(scale_mode));
    wire [11:0] manual_x,manual_y;
    wire manual_size;
    bazset_hdmi_size size_control(.clk(clk_sys),.vs(VGA_VS),.width(HDMI_WIDTH),.height(HDMI_HEIGHT),
      .hmode(status[26:24]),.vmode(status[29:27]),.manual_size,.manual_x,.manual_y);
    assign VIDEO_ARX=manual_size?{1'b1,manual_x}:status[21:20]!=0?scaled_x:{1'b0,arx};
    assign VIDEO_ARY=manual_size?{1'b1,manual_y}:status[21:20]!=0?scaled_y:{1'b0,ary};
    assign BUTTONS=0;
    assign VGA_F1=0;
    assign VGA_SL=status[23:22];
    assign VGA_DISABLE=0;
    assign HDMI_FREEZE=0;
    assign HDMI_BLACKOUT=0;
    assign HDMI_BOB_DEINT=0;
    assign LED_USER=boot_fault||!started;
    assign LED_POWER=0;
    assign LED_DISK=0;
    assign AUDIO_S=1;
    assign AUDIO_MIX=0;
    assign ADC_BUS=4'bz;
    assign USER_OUT=7'h7f;
    assign SD_SCK=0;
    assign SD_MOSI=1;
    assign SD_CS=1;
    assign DDRAM_CLK=clk_sys;
    assign DDRAM_BURSTCNT=0;
    assign DDRAM_ADDR=0;
    assign DDRAM_RD=0;
    assign DDRAM_DIN=0;
    assign DDRAM_BE=0;
    assign DDRAM_WE=0;
    assign UART_RTS=0;
    assign UART_TXD=1;
    assign UART_DTR=0;
    // No board-profile assumed and no SDR driver active in this canary.
`ifdef MISTER_DUAL_SDRAM
    assign SDRAM2_CLK=1'bz;
    assign SDRAM2_A=13'bz;
    assign SDRAM2_BA=2'bz;
    assign SDRAM2_DQ=16'bz;
    assign SDRAM2_nCS=1'bz;
    assign SDRAM2_nRAS=1'bz;
    assign SDRAM2_nCAS=1'bz;
    assign SDRAM2_nWE=1'bz;
`endif
`ifdef MISTER_FB
    assign FB_EN=0;
    assign FB_FORMAT=0;
    assign FB_WIDTH=0;
    assign FB_HEIGHT=0;
    assign FB_BASE=0;
    assign FB_STRIDE=0;
    assign FB_FORCE_BLANK=1;
`ifdef MISTER_FB_PALETTE
    assign FB_PAL_CLK=CLK_50M;
    assign FB_PAL_ADDR=0;
    assign FB_PAL_DOUT=0;
    assign FB_PAL_WR=0;
`endif
`endif
endmodule


// Frame-sampled, multi-cycle HDMI geometry arithmetic. No timing exceptions.
// Each calculation stage contains at most one 13-bit add/subtract or compare.
module bazset_hdmi_size(input wire clk,vs,input wire [11:0] width,height,
 input wire [2:0] hmode,vmode,output reg manual_size,
 output reg [11:0] manual_x,manual_y);
 initial begin manual_size=0;manual_x=0;manual_y=0;end
 reg old_vs=1;
 reg [3:0] step=0;
 reg [11:0] w,h,base_w,base_h,fit_h;
 reg [2:0] hm,vm;
 reg [12:0] part_a,part_b,fit_w,raw_x,raw_y;
 function automatic [12:0] size_raw(input [11:0] b,input [2:0] m);
  begin
   case(m)
    1:size_raw={1'b0,b}-{1'b0,b>>4};
    2:size_raw={1'b0,b}-{1'b0,b>>3};
    3:size_raw={1'b0,b}+{1'b0,b>>4};
    4:size_raw={1'b0,b}+{1'b0,b>>3};
    default:size_raw={1'b0,b};
   endcase
  end
 endfunction
 always @(posedge clk)begin
  old_vs<=vs;
  case(step)
   0:if(vs&&!old_vs)begin w<=width;h<=height;hm<=hmode;vm<=vmode;step<=1;end
   1:begin part_a<={1'b0,h}+({1'b0,h}>>2);part_b<=({1'b0,h}>>4)+({1'b0,h}>>6);step<=2;end
   2:begin fit_w<=part_a+part_b;step<=3;end
   3:begin base_w<=fit_w>{1'b0,w}?w:fit_w[11:0];step<=4;end
   4:begin fit_h<=(base_w>>1)+(base_w>>2);step<=5;end
   5:begin base_h<=fit_h>h?h:fit_h;step<=6;end
   6:begin raw_x<=size_raw(base_w,hm);raw_y<=size_raw(base_h,vm);step<=7;end
   7:begin
    manual_x<=raw_x>{1'b0,w}?w:raw_x[11:0];
    manual_y<=raw_y>{1'b0,h}?h:raw_y[11:0];
    manual_size<=w!=0&&h!=0&&(hm!=0||vm!=0);
    step<=0;
   end
   default:step<=0;
  endcase
 end
endmodule
