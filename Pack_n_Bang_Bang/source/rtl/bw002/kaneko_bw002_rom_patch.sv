// SPDX-License-Identifier: GPL-3.0-only
// MAME-equivalent, non-destructive ROM read overrides for BW002 code.
// MAME init_berlwall, init_berlwallt, init_berlwallk each replace two
// program words to bypass undocumented protection and fix the checksum.
// We do NOT alter original arcade ROM chip bytes/MRA CRCs.
// GAME PROFILE 0=berlwall 1=berlwallt 2=berlwallk 3=packbang 4=packbangp.
module kaneko_bw002_rom_patch(
    input  wire [2:0] game_profile,
    input  wire [16:0] cpu_rom_word_addr,
    input  wire [15:0] native_rom_word,
    output reg  [15:0] patched_rom_word,
    output reg         patch_hit
);
    reg [16:0] branch_addr;
    reg [15:0] checksum;
    reg        enable;
    always @* begin
        enable = 1'b1;
        branch_addr = 17'd0;
        checksum = 16'd0;
        case (game_profile)
          3'd0: begin branch_addr=17'h0d1f5; checksum=16'hc40d; end // berlwall 0x1a3ea/2
          3'd1: begin branch_addr=17'h0e7a4; checksum=16'haed4; end // berlwallt 0x1cf48/2
          3'd2: begin branch_addr=17'h0e758; checksum=16'h8364; end // berlwallk 0x1ceb0/2
          default: enable=1'b0; // packbang is NOT patched in MAME
        endcase
        patch_hit=1'b0;
        patched_rom_word=native_rom_word;
        if (enable) begin
          if(cpu_rom_word_addr==branch_addr) begin
             patched_rom_word=16'h602c;
             patch_hit=1'b1;
          end else if(cpu_rom_word_addr==17'h1ffff) begin
             patched_rom_word=checksum;
             patch_hit=1'b1;
          end
        end
    end
endmodule
