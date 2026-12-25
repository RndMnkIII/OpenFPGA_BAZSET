// Source-only B02 atomic controller/option mailbox. Host contracts require
// all source fields synchronous to host_clk; byte steering centered 0x80,
// gas is 0 idle. No independent multi-bit synchronizers.
module chase_pocket_pad_cdc_b02(
 input wire host_clk,clk_sys,transport_reset_async,
 input wire [31:0] cont1_key,cont1_joy,
 input wire [7:0] pad_gas_host,
 input wire analog_enable_host,analog_gas_enable_host,in_menu_host,
 output wire [15:0] pad_key,output wire [7:0] pad_lstick_x,pad_gas,
 output wire analog_enable,analog_gas_enable,in_menu
);
 wire [34:0] coherent;
 chase_pocket_held_mailbox #(.W(35),.INIT(35'h000800000)) pad_transport(
   .src_clk(host_clk),.dst_clk(clk_sys),.reset(transport_reset_async),
   .src_data({analog_gas_enable_host,analog_enable_host,in_menu_host,
              pad_gas_host,cont1_joy[7:0],cont1_key[15:0]}),
   .dst_data(coherent));
 assign {analog_gas_enable,analog_enable,in_menu,pad_gas,
          pad_lstick_x,pad_key}=coherent;
endmodule

// Game-visible options cross as one stable held bundle. Enabled analog and
// menu options are in the pad mailbox, not duplicated in this bundle.
module chase_pocket_options_cdc_b02(
 input wire host_clk,clk_sys,transport_reset_async,
 input wire dips_valid_host,input wire [7:0] dip_a_host,dip_b_host,
 input wire audio_options_valid_host,
 input wire [2:0] music_gain_sel_host,sfx_gain_sel_host,
 input wire enhanced_stereo_opt_host,
 input wire video_options_valid_host,mode_60hz_opt_host,
 output wire dips_valid,output wire [7:0] dip_a,dip_b,
 output wire audio_options_valid,
 output wire [2:0] music_gain_sel,sfx_gain_sel,
 output wire enhanced_stereo_opt,
 output wire video_options_valid,mode_60hz_opt
);
 // 1+16+1+6+1+2=27 bits. Default all valid bits low;
 // game wrapper's fallback is FF/FF DIP, FF gains, mono, native timing.
 wire [26:0] coherent;
 chase_pocket_held_mailbox #(.W(27),.INIT(27'h3fffc00)) options_transport(
   .src_clk(host_clk),.dst_clk(clk_sys),.reset(transport_reset_async),
   .src_data({dips_valid_host,dip_a_host,dip_b_host,audio_options_valid_host,
              music_gain_sel_host,sfx_gain_sel_host,enhanced_stereo_opt_host,
              video_options_valid_host,mode_60hz_opt_host}),
   .dst_data(coherent));
 assign {dips_valid,dip_a,dip_b,audio_options_valid,music_gain_sel,
          sfx_gain_sel,enhanced_stereo_opt,video_options_valid,mode_60hz_opt}=coherent;
endmodule
