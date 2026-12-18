// SPDX-License-Identifier: GPL-3.0-or-later
// Independent isolated source-to-APF transport candidate; no PLL or physical pins.
// Source pixel enable updates donor RGB AND timing on its rising clk_sys edge.
// Capture them on the NEXT clk_sys edge, preserving the native primed pixel 0.
// Clocks must be related PLL outputs 96 MHz and 48 MHz. Payload held for >=9
// sys ticks; two video-clock toggle stages give settling time before sampling.
// Reset both domains together (asynchronous assert, locally synchronised release).
module p003_apf_video(
    input  logic clk_sys, clk_vid, rst_sys, rst_vid,
    input  logic pxl_cen,
    input  logic [4:0] red, green, blue,
    input  logic LHBL, LVBL, HS, VS,
    output logic [23:0] rgb,
    output logic de, skip, hs, vs
);
    logic after_ce, toggle;
    logic [17:0] payload;
    logic tok_meta, tok_sync, seen, old_hs, old_vs;
    function automatic logic [7:0] expand(input logic [4:0] c);
        return {c,c[4:2]};
    endfunction
    always_ff @(posedge clk_sys or posedge rst_sys) begin
        if(rst_sys) begin
            after_ce<=0; toggle<=0; payload<=0;
        end else begin
            after_ce<=pxl_cen;
            if(after_ce) begin
                payload<={LHBL && LVBL,HS,VS,red,green,blue};
                toggle<=~toggle;
            end
        end
    end
    always_ff @(posedge clk_vid or posedge rst_vid) begin
        if(rst_vid) begin
            tok_meta<=0; tok_sync<=0; seen<=0; old_hs<=0; old_vs<=0;
            rgb<=0; de<=0; skip<=0; hs<=0; vs<=0;
        end else begin
            tok_meta<=toggle;
            tok_sync<=tok_meta;
            hs<=0; vs<=0;
            if(tok_sync!=seen) begin
                seen<=tok_sync;
                de<=payload[17];
                old_hs<=payload[16];
                old_vs<=payload[15];
                hs<=payload[16]&&!old_hs;
                vs<=payload[15]&&!old_vs;
                skip<=0;
                rgb<=payload[17] ? {expand(payload[14:10]),expand(payload[9:5]),expand(payload[4:0])} : 24'b0;
            end else begin
                skip<=de;
            end
        end
    end
endmodule
