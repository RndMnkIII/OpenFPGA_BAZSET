// SPDX-License-Identifier: GPL-3.0-only
// Berlin Wall RGB32 VIEW2-vs-BG15 priority selection only.
// MAME 0.289 kaneko16_v.cpp screen_update_common renders layer0
// then layer1 for category=0..7. Higher category paints later;
// SAME category: layer1 paints after layer0. 4bpp pen0 transparent.
// No sprite priority or final palette RGB translation in this stage.
// 19bit layer record: {opaque, 3bit category, 11bit palette, 4bit pen}.
module berlinwall_view2_priority_mixer(
 input wire display_enable,
 input wire [1:0] layer_enable,
 input wire [18:0] layer0_sample,layer1_sample,
 input wire [23:0] original_bg15_rgb,
 output wire [1:0] selected_source, // 0 bitmap, 1 layer0, 2 layer1
 output wire [10:0] palette_index,
 output wire [23:0] base_rgb,
 output wire needs_palette,
 output wire [2:0] output_category
);
 wire solid0=display_enable&&layer_enable[0]&&layer0_sample[18] &&
             layer0_sample[3:0]!=4'd0;
 wire solid1=display_enable&&layer_enable[1]&&layer1_sample[18] &&
             layer1_sample[3:0]!=4'd0;
 wire choose1=solid1&&(!solid0||
                     layer1_sample[17:15]>=layer0_sample[17:15]);
 wire choose0=solid0&&!choose1;
 assign selected_source=choose1?2'd2:(choose0?2'd1:2'd0);
 assign needs_palette=choose1||choose0;
 assign palette_index=choose1?layer1_sample[14:4]:(choose0?
                            layer0_sample[14:4]:11'd0);
 assign output_category=choose1?layer1_sample[17:15]:(choose0?
                            layer0_sample[17:15]:3'd0);
 assign base_rgb=original_bg15_rgb;
endmodule
