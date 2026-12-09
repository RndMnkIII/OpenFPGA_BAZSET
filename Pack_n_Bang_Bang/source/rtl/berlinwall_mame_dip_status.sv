// SPDX-License-Identifier: GPL-3.0-only
// Pack'n Bang Bang DIP matrix, MAME kaneko16.cpp packbang input ports.
module berlinwall_mame_dip_status(
 input wire [1:0] difficulty,language,
 input wire [2:0] coin_a,coin_b,
 input wire timer_slow,free_play_on,demo_sounds_off,service_on,flip_on,
 output wire [7:0] dsw1,dsw2
);
 reg [2:0] a,b;
 reg [1:0] lang;
 always_comb begin
  case(coin_a)
   0:a=7;1:a=0;2:a=1;3:a=3;4:a=2;5:a=6;6:a=5;7:a=4;default:a=7;
  endcase
  case(coin_b)
   0:b=7;1:b=3;2:b=2;3:b=6;4:b=5;5:b=4;6:b=1;7:b=0;default:b=7;
  endcase
  case(language)
   1:lang=1;2:lang=2;default:lang=3;
  endcase
 end
 assign dsw1={b,a,1'b1,~flip_on};
 assign dsw2={~service_on,~demo_sounds_off,~free_play_on,lang,~timer_slow,~difficulty};
endmodule
