// Copyright (c) 2026 BAZSET.
// T175: independent 8-bit MiSTer HPS ioctl stream -> SDRAM 16-bit ROM words.
// This source is an UNINTEGRATED bring-up candidate. Not a playable core.
// Contract: index 0, sequential big-endian bytes:
//   000000..05ffff main 68000 World program ROM (384 KiB)
//   060000..07ffff Seibu OKI 9.m1 ROM (128 KiB)
// Physical 16-bit SDRAM words = byte_addr >> 1:
//   00000..2ffff program; 30000..3ffff sample.
// Port 0 mux belongs to board top: loader only while CPU held in reset.
// Clock-domain crossing to a faster SDRAM controller NOT implemented here.
// Use ioctl_wait backpressure: DO NOT silently lose HPS write bytes.
module toki_world_hps_rom_loader_T175 #(
    parameter integer ROM_BYTES=524288
)(
    input wire clk,
    input wire reset,
    input wire ioctl_download,
    input wire ioctl_wr,
    input wire [24:0] ioctl_addr,
    input wire [7:0] ioctl_dout,
    input wire [7:0] ioctl_index,
    output wire ioctl_wait,
    output reg [24:1] ram_addr,
    output reg [15:0] ram_din,
    output wire ram_wrl,
    output wire ram_wrh,
    output reg ram_req,
    input wire ram_ack,
    output reg rom_ready,
    output reg rom_error,
    output wire loading,
    output reg [31:0] accepted_bytes,
    output reg [31:0] retired_words,
    output wire stream_admit
);
    localparam integer FIFO_DEPTH=16;
    reg [15:0] fifo_data[0:FIFO_DEPTH-1];
    reg [3:0] wrptr=0,rdptr=0;
    reg [4:0] queued=0;
    reg have_high=0;
    reg [7:0] high_byte=0;
    reg [24:0] high_address=0;
    reg previous_selected=0;
    reg reopen_waiting=0;
    reg stream_closed=0;
    reg transfer_pending=0;
    wire selected=ioctl_download && (ioctl_index==8'd0);
    assign stream_admit=!reset && selected && !previous_selected && !transfer_pending && queued==0;
    assign loading=selected || transfer_pending || queued!=0 || (previous_selected && !stream_closed);
    assign ioctl_wait=selected && (!previous_selected || queued==FIFO_DEPTH);
    assign ram_wrl=transfer_pending;
    assign ram_wrh=transfer_pending;
    wire take_byte=selected && ioctl_wr && !ioctl_wait;
    wire word_ready=take_byte && ioctl_addr[0] && have_high &&
                    ioctl_addr==high_address+25'd1 && ioctl_addr==accepted_bytes &&
                    ioctl_addr<ROM_BYTES && !rom_error;
    wire acknowledge=transfer_pending && (ram_ack==ram_req);
    // Retire the previous word and submit a queued successor on the same
    // edge. Never read an entry being written on this edge; preserve order.
    wire issue_next=(!transfer_pending && queued!=0) ||
                    (acknowledge && queued>1);
    always @(posedge clk) begin
        if(reset) begin
            wrptr<=0; rdptr<=0; queued<=0;
            have_high<=0; high_byte<=0; high_address<=0;
            previous_selected<=0; reopen_waiting<=0; stream_closed<=0;
            transfer_pending<=0; ram_req<=0; ram_addr<=0; ram_din<=0;
            rom_ready<=0; rom_error<=0;
            accepted_bytes<=0; retired_words<=0;
        end else begin
            previous_selected<=selected && (previous_selected || stream_admit);
            if(selected && !previous_selected && !stream_admit) begin
                reopen_waiting<=1;
                rom_ready<=0;
            end
            if(!selected && reopen_waiting) begin
                // A host abandoned a new image before it was admitted.
                // Never release the preceding image as the requested game.
                reopen_waiting<=0;
                rom_error<=1;
                rom_ready<=0;
            end
            if(stream_admit) begin
                reopen_waiting<=0;
                wrptr<=0; rdptr<=0; queued<=0;
                have_high<=0;
                stream_closed<=0; transfer_pending<=0;
                rom_ready<=0; rom_error<=0;
                accepted_bytes<=0; retired_words<=0;
            end else begin
                if(previous_selected && !selected) begin
                    stream_closed<=1;
                    if(have_high || accepted_bytes!=ROM_BYTES)
                        rom_error<=1;
                end
                if(take_byte) begin
                    if(ioctl_addr!=accepted_bytes || ioctl_addr>=ROM_BYTES)
                        rom_error<=1;
                    else begin
                        accepted_bytes<=accepted_bytes+1'b1;
                        if(!ioctl_addr[0]) begin
                            if(have_high) rom_error<=1;
                            high_byte<=ioctl_dout;
                            high_address<=ioctl_addr;
                            have_high<=1;
                        end else begin
                            if(!have_high || ioctl_addr!=high_address+25'd1)
                                rom_error<=1;
                            else if(word_ready) begin
                                fifo_data[wrptr]<={high_byte,ioctl_dout};
                                wrptr<=wrptr+1'b1;
                            end
                            have_high<=0;
                        end
                    end
                end
                if(issue_next) begin
                    ram_addr<=retired_words[23:0]+{23'd0,acknowledge};
                    ram_din<=fifo_data[rdptr+{3'd0,acknowledge}];
                    ram_req<=~ram_req;
                    transfer_pending<=1;
                end
                if(acknowledge) begin
                    rdptr<=rdptr+1'b1;
                    transfer_pending<=issue_next;
                    retired_words<=retired_words+1'b1;
                end
                case({word_ready,acknowledge})
                    2'b10: queued<=queued+1'b1;
                    2'b01: queued<=queued-1'b1;
                    default: ;
                endcase
                if(!selected && !reopen_waiting && stream_closed && queued==0 && !transfer_pending &&
                   !have_high && !rom_error &&
                   accepted_bytes==ROM_BYTES &&
                   retired_words==(ROM_BYTES/2))
                    rom_ready<=1;
            end
        end
    end
endmodule
