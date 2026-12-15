// SPDX-License-Identifier: GPL-3.0-only
// MAME 0.289 BW002 original YM2149 I/O port B/port A DIP bytes.
// OSD status bits default 0 = original MAME factory DSW1/2 defaults 0xFF.
// All 4-way DIP settings encode active-low 11,10,01,00 natively.
// The actual MAME "Lives" values are 3,2,5,7 (NOT 3,2,4,5).
module berlinwall_mame_dip_status(
 input wire [1:0] difficulty,lives,country,
 input wire demo_sounds_off,service_on,flip_on,
 output wire [7:0] dsw1,dsw2
);
 assign dsw1={7'b1111111,~flip_on};
 assign dsw2={~service_on,~demo_sounds_off,~country,
              ~lives,~difficulty};
endmodule
