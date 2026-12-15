// Generic xRGB555 palette lookup and video flag alignment. Synchronous palette
// RAM, one-clock request/read latency; output registered the following edge.
// No artwork, palette values, or game assets included.
module mug_palette_pipeline(
    input logic clk,rst,
    input logic in_valid,in_active,in_hsync,in_vsync,
    input logic [9:0] in_index,
    output logic pal_scan_en,
    output logic [9:0] pal_scan_addr,
    input logic [15:0] pal_scan_rdata,
    output logic out_valid,out_active,out_hsync,out_vsync,
    output logic [23:0] out_rgb,
    output logic invalid_index
);
    logic valid_d,active_d,hs_d,vs_d,index_ok_d;
    logic [4:0] r5,g5,b5;
    always_comb begin
        pal_scan_en = !rst && in_valid && in_active && in_index<10'd768;
        pal_scan_addr = in_index;
        r5=pal_scan_rdata[14:10];
        g5=pal_scan_rdata[9:5];
        b5=pal_scan_rdata[4:0];
    end
    always_ff @(posedge clk)begin
        if(rst)begin
            valid_d<=0;active_d<=0;hs_d<=0;vs_d<=0;index_ok_d<=0;
            out_valid<=0;out_active<=0;out_hsync<=0;out_vsync<=0;
            out_rgb<=0;invalid_index<=0;
        end else begin
            valid_d<=in_valid;
            active_d<=in_active;
            hs_d<=in_hsync;
            vs_d<=in_vsync;
            index_ok_d<=in_index<10'd768;
            out_valid<=valid_d;
            invalid_index<=valid_d&&active_d&&!index_ok_d;
            if(valid_d)begin
                out_active<=active_d;
                out_hsync<=hs_d;
                out_vsync<=vs_d;
                // Common 5->8-bit bit replication, ignores x bit15.
                out_rgb<=(active_d&&index_ok_d)?
                    {r5,r5[4:2],g5,g5[4:2],b5,b5[4:2]}:24'h000000;
            end
        end
    end
endmodule
