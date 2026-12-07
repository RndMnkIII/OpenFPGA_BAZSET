// Copyright (c) 2026 BAZSET. Independent Toki World Seibu Z80 ROM bit decode.
// Derived from publicly documented SEI80BU hardware behaviour (MAME's
// BSD-3-Clause sei80bu device), NOT Jotego/JTFRAME code.
// MAME handles separate opcode/data reads based on the Z80 M1 cycle.
// Apply ONLY on encrypted 0x0000..0x1fff program ROM, not banked 0x8000+.
// A [15:0] accepts a full test-domain address but the original 8.m3
// encrypted part is 8KiB. This is combinational data only; Z80, sound
// latch, FM interrupt, YM3812, OKIM6295 and clocks remain unimplemented.
module toki_sei80bu_sound_decrypt_ctx(input wire context_capture,context_restore,context_reset,

    input  wire [15:0] address,
    input  wire [7:0] encrypted_byte,
    input  wire        opcode_fetch,
    output reg  [7:0]  decoded_byte
);
    reg [7:0] v;
    always @* begin
        v=encrypted_byte;
        // Common address-dependent bit XOR masks.
        if(address[9] && address[8]) v[7]=~v[7];
        if(address[11] && address[4] && address[1]) v[6]=~v[6];
        if(opcode_fetch && !address[13] && address[12]) v[5]=~v[5];
        if(opcode_fetch && !address[6] && address[1]) v[4]=~v[4];
        if(opcode_fetch && !address[12] && address[2]) v[3]=~v[3];
        if(address[11] && !address[8] && address[1]) v[2]=~v[2];
        if(address[13] && !address[6] && address[4]) v[1]=~v[1];
        if(!address[11] && address[9] && address[2]) v[0]=~v[0];
        // Three independent physical bit interchanges; their ORDER
        // matters when more than one condition is active.
        if(address[13] && address[4])begin
            v[1]=v[1]^v[0];
            v[0]=v[1]^v[0];
            v[1]=v[1]^v[0];
        end
        if(address[8] && address[4])begin
            v[3]=v[3]^v[2];
            v[2]=v[3]^v[2];
            v[3]=v[3]^v[2];
        end
        if(opcode_fetch && address[12] && address[9])begin
            v[5]=v[5]^v[4];
            v[4]=v[5]^v[4];
            v[5]=v[5]^v[4];
        end
        if(opcode_fetch && address[11] && !address[6])begin
            v[7]=v[7]^v[6];
            v[6]=v[7]^v[6];
            v[7]=v[7]^v[6];
        end
        decoded_byte=v;
    end
endmodule
