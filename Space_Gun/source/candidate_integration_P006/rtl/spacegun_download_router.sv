// Space Gun MRA stream decoder.
// region_addr is REGION-LOCAL; the SDRAM bridge adds the physical base.
module spacegun_download_router (
    input logic ioctl_download, ioctl_wr,
    input logic [7:0] ioctl_index,
    input logic [26:0] ioctl_addr,
    output logic main_wr, sub_wr, scn_wr, sprite_wr, map_wr, adpcma_wr, adpcmb_wr,
    output logic [26:0] region_addr
);
    always_comb begin
        main_wr=0; sub_wr=0; scn_wr=0; sprite_wr=0; map_wr=0; adpcma_wr=0; adpcmb_wr=0;
        region_addr='0;
        if (ioctl_download && ioctl_wr && ioctl_index==8'd0) begin
            if (ioctl_addr < 27'h080000) begin main_wr=1; region_addr=ioctl_addr; end
            else if (ioctl_addr < 27'h0c0000) begin sub_wr=1; region_addr=ioctl_addr-27'h080000; end
            else if (ioctl_addr < 27'h140000) begin scn_wr=1; region_addr=ioctl_addr-27'h0c0000; end
            else if (ioctl_addr < 27'h540000) begin sprite_wr=1; region_addr=ioctl_addr-27'h140000; end
            else if (ioctl_addr < 27'h5c0000) begin map_wr=1; region_addr=ioctl_addr-27'h540000; end
            else if (ioctl_addr < 27'h640000) begin adpcma_wr=1; region_addr=ioctl_addr-27'h5c0000; end
            else if (ioctl_addr < 27'h6c0000) begin adpcmb_wr=1; region_addr=ioctl_addr-27'h640000; end
        end
    end
endmodule
