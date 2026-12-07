// SPDX-License-Identifier: GPL-3.0-or-later
// Runtime MRA14 video defaults with explicit saved-manual precedence.
// NEVER drive hps_io.status_set: that would overwrite MiSTer's saved status.
// Metadata absent/corrupt -> unchanged manual status, no hidden menus.
module chack_osd_video_profile(
 input wire metadata_ready,defaults_found,manual_selected,
 input wire [2:0] page_hide,
 input wire [1:0] manual_aspect,mra_aspect,
 input wire manual_adjust_off,mra_adjust_off,
 input wire signed [5:0] manual_h,manual_v,mra_h,mra_v,
 output wire mra_active,
 output wire [1:0] aspect,
 output wire adjust_on,
 output wire signed [5:0] h_shift,v_shift,
 output wire [15:0] menumask
);
 assign mra_active=metadata_ready && defaults_found && !manual_selected;
 assign aspect=mra_active?mra_aspect:manual_aspect;
 assign adjust_on=mra_active?~mra_adjust_off:~manual_adjust_off;
 assign h_shift=mra_active?mra_h:manual_h;
 assign v_shift=mra_active?mra_v:manual_v;
 // H0 Video, H1 Game, H2 Credits from independent MRA visibility.
 // H3 position/crop subsettings, H4 manual-only settings; never hide Reset/DIP.
 assign menumask={11'd0,
                  mra_active,
                  (mra_active || !adjust_on),
                  (metadata_ready?page_hide:3'd0)};
endmodule
