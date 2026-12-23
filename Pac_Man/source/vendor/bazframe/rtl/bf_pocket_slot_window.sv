// Decode a single fixed, aligned, non-APF-reserved image write aperture.
// Bus and word ingress share a clock; no implied backpressure or CDC.
// https://www.analogue.co/developer/docs/openfpga/bus-communication
// The bus carries no explicit byte enables. Infer the final valid-byte mask
// from a TRUSTED, stable manifest length; qualify padded tail-word behavior and
// lane order against the actual bridge/firmware before enabling hardware.
// Mask bits describe increasing BYTE ADDRESSES, not physical data lanes;
// bf_word_ingress.MSB_FIRST must agree with actual bridge byte order.
//
// The entire allocated window is selected, including unused capacity and
// unaligned addresses. Forward ALL selected writes, with mask zero when
// invalid; bf_word_ingress rejects them and invalidates image qualification.
// Dropping such writes would hide an overrun. Out-of-window writes are other
// devices' responsibility; the adapter must enforce a complete unique map.
// No memory access or readback claims; image read data is handled separately.
module bf_pocket_slot_window #(
    parameter [31:0] IMAGE_BASE=32'h10000000,
    parameter [31:0] WINDOW_BYTES=32'h00100000
)(
    input wire bus_write,
    input wire [31:0] bus_addr,bus_wdata,expected_bytes,
    output wire bus_selected,word_write,
    output wire [31:0] word_offset,word_data,
    output wire [3:0] word_mask
);
    localparam [32:0] WINDOW_END={1'b0,IMAGE_BASE}+{1'b0,WINDOW_BYTES};
    initial begin
        if(IMAGE_BASE[1:0]!=0 || WINDOW_BYTES[1:0]!=0 || WINDOW_BYTES==0 ||
           WINDOW_END>33'h100000000 ||
           ({1'b0,IMAGE_BASE}<33'h0f9000000 && WINDOW_END>33'h0f8000000))
            $fatal(1,"Invalid Pocket slot window map");
    end
    assign bus_selected=bus_addr>=IMAGE_BASE && {1'b0,bus_addr}<WINDOW_END;
    assign word_write=bus_write && bus_selected;
    assign word_offset=bus_selected ? bus_addr-IMAGE_BASE : 32'b0;
    assign word_data=bus_wdata;
    wire valid_word=bus_selected && bus_addr[1:0]==0 &&
                    expected_bytes!=0 && expected_bytes<=WINDOW_BYTES &&
                    word_offset<expected_bytes;
    wire [31:0] remaining=expected_bytes-word_offset;
    assign word_mask=!valid_word ? 4'b0000 :
                     remaining==1 ? 4'b0001 :
                     remaining==2 ? 4'b0011 :
                     remaining==3 ? 4'b0111 : 4'b1111;
endmodule
