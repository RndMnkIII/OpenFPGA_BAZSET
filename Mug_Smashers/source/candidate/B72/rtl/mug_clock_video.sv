// Provisional CRT-safe diagnostic raster, NOT measured PCB sync timing.
module mug_clock_video #(parameter integer SYS_HZ=60000000,PIXEL_HZ=6288000)(
    input logic clk, reset,
    output logic ce_cpu, ce_z80, ce_ym, ce_oki, ce_pixel,
    output logic [8:0] x, y,
    output logic hs, vs, active, vblank_start,
    output logic hblank,vblank
);
    baz_rational_ce #(.CLK_HZ(SYS_HZ),.RATE_HZ(12000000)) m68k(clk,reset,ce_cpu);
    baz_rational_ce #(.CLK_HZ(SYS_HZ),.RATE_HZ(4000000)) z80(clk,reset,ce_z80);
    baz_rational_ce #(.CLK_HZ(SYS_HZ),.RATE_HZ(3579545)) ym(clk,reset,ce_ym);
    baz_rational_ce #(.CLK_HZ(SYS_HZ),.RATE_HZ(1122000)) oki(clk,reset,ce_oki);
    baz_rational_ce #(.CLK_HZ(SYS_HZ),.RATE_HZ(PIXEL_HZ)) pixel(clk,reset,ce_pixel);
    always_comb begin
        hblank = !(x < 320);
        vblank = !(y >= 8 && y < 248);
        active = !(hblank || vblank);
        hs = !(x >= 336 && x < 368);
        vs = !(y >= 250 && y < 254);
    end
    always_ff @(posedge clk) begin
        vblank_start <= 1'b0;
        if(reset) begin x <= '0; y <= '0; end
        else if(ce_pixel) begin
            if(x==399) begin
                x <= 0;
                if(y==261) y <= 0;
                else begin
                    y <= y+1'b1;
                    if(y==247) vblank_start <= 1'b1;
                end
            end else x <= x+1'b1;
        end
    end
endmodule
