// SPDX-License-Identifier: GPL-3.0-only
// BAZSET Kaneko16 Unified — stable game-profile decoder.
// TARGET INVENTORY ONLY: game_id recognized does NOT mean its RBF engine exists.
// Distinct from historical 2/3-bit Family and Tier1 MRA markers.
// BW002 0x20..0x24 reserved by 20261012 tested pending MRAs.
module kaneko_unified_profile(
    input  wire [7:0] game_id,
    output reg        valid,
    output reg [2:0]  board_class,
    output reg [3:0]  board_variant,
    output reg        vertical,
    output reg        dual_m68k,
    output reg [1:0]  main_cpu_rate,
    output reg        requires_protection
);
    // CLASS: 0 Tier1, 1 CALC3, 2 BW002, 3 TOYBOX, 4 RALLY, 5 GALS PANIC II.
    // RATE: 0 = 12MHz, 1 = 16MHz, 2 = 13.5MHz.
    always @* begin
        valid=1'b1;
        board_class=3'd7;
        board_variant=4'd0;
        vertical=1'b0;
        dual_m68k=1'b0;
        main_cpu_rate=2'd0;
        requires_protection=1'b0;
        case (game_id)
          8'h00: begin board_class=0;board_variant=0;vertical=1;end // explbrkr
          8'h01: begin board_class=0;board_variant=1;end // mgcrystl
          8'h02: begin board_class=0;board_variant=2;end // blazeon
          8'h03: begin board_class=0;board_variant=3;vertical=1;main_cpu_rate=1;end // wingforc
          8'h10: begin board_class=1;board_variant=0;requires_protection=1;end // brapboys
          8'h11: begin board_class=1;board_variant=1;requires_protection=1;end // brapboys special
          8'h12: begin board_class=1;board_variant=2;requires_protection=1;end // shogwarr
          8'h20: begin board_class=2;board_variant=0;requires_protection=1;end // berlwall
          8'h21: begin board_class=2;board_variant=1;requires_protection=1;end // berlwallt
          8'h22: begin board_class=2;board_variant=2;requires_protection=1;end // berlwallk
          8'h23: begin board_class=2;board_variant=3;vertical=1;end // packbang
          8'h24: begin board_class=2;board_variant=4;vertical=1;end // packbangp
          8'h30: begin board_class=3;board_variant=0;main_cpu_rate=1;requires_protection=1;end // bonkadv
          8'h31: begin board_class=3;board_variant=1;main_cpu_rate=1;requires_protection=1;end // bloodwar
          8'h32: begin board_class=4;board_variant=0;main_cpu_rate=1;requires_protection=1;end // gtmr
          8'h33: begin board_class=4;board_variant=1;main_cpu_rate=1;requires_protection=1;end // gtmre
          8'h34: begin board_class=4;board_variant=2;main_cpu_rate=1;requires_protection=1;end // gtmrusa
          8'h35: begin board_class=4;board_variant=3;main_cpu_rate=1;requires_protection=1;end // gtmr2
          8'h40: begin board_class=5;board_variant=0;vertical=1;dual_m68k=1;main_cpu_rate=2;requires_protection=1;end // galpani2
          default: begin valid=0;end
        endcase
    end
endmodule
