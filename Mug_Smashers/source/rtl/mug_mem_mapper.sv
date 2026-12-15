// Byte-addressed generic shared-memory mapper; no ROM data.
// region: 0 main ROM, 1 work RAM, 2 Z80 ROM, 3 BG ROM, 4 sprite ROM, 5 sample ROM.
// Caller presents region-local offsets. Runtime BG offsets are already in the
// selected fetcher's layout; only raw download bytes undergo the permutation.
module mug_mem_mapper #(
    parameter bit PAIRED_BG = 1'b0,
    parameter integer SAMPLE_BYTES = 0, // intentionally disabled until confirmed
    parameter integer BACKEND_BYTES = 16*1024*1024
) (
    input logic [2:0] region,
    input logic [26:0] offset,
    input logic download, write, byte_access,
    input logic [15:0] wdata,
    input logic [1:0] wemask,
    output logic valid,
    output logic [23:0] word_addr, // aligned BYTE address, not word index
    output logic [1:0] word_we, // [1] even/high, [0] odd/low
    output logic [15:0] word_wdata,
    output logic read_high
);
    localparam integer MAIN_BASE=32'h000000, MAIN_LEN=32'h080000;
    localparam integer WORK_BASE=32'h080000, WORK_LEN=32'h010000;
    localparam integer Z80_BASE=32'h090000,  Z80_LEN=32'h008000;
    localparam integer BG_BASE=32'h200000,   BG_LEN=32'h200000;
    localparam integer SPR_BASE=32'h400000,  SPR_LEN=32'h300000;
    localparam integer OKI_BASE=32'h800000;
    localparam bit PARAM_OK=SAMPLE_BYTES>=0 && SAMPLE_BYTES<=262144 && BACKEND_BYTES>0 && BACKEND_BYTES<=16777216 && (BACKEND_BYTES%2)==0 && SPR_BASE+SPR_LEN<=BACKEND_BYTES && (SAMPLE_BYTES==0 || OKI_BASE+SAMPLE_BYTES<=BACKEND_BYTES);
    logic [26:0] base, region_len, dest_offset;
    logic [26:0] phys;
    logic selected, readonly;
    always_comb begin
        base=27'(0); region_len=27'(0); selected=1'b1; readonly=1'b1;
        case(region)
            3'd0: begin base=27'(MAIN_BASE); region_len=27'(MAIN_LEN); end
            3'd1: begin base=27'(WORK_BASE); region_len=27'(WORK_LEN); readonly=1'b0; end
            3'd2: begin base=27'(Z80_BASE); region_len=27'(Z80_LEN); end
            3'd3: begin base=27'(BG_BASE); region_len=27'(BG_LEN); end
            3'd4: begin base=27'(SPR_BASE); region_len=27'(SPR_LEN); end
            3'd5: begin base=27'(OKI_BASE); region_len=27'(SAMPLE_BYTES); end
            default: selected=1'b0;
        endcase
        dest_offset=offset;
        if (PAIRED_BG && download && region==3'd3)
            dest_offset={offset[26:5],offset[3:0],offset[4]};
        phys=base | dest_offset; // equal to addition by compile-time alignment
        valid=PARAM_OK && selected && offset<region_len &&
            (byte_access || (!offset[0] && offset+27'd1<region_len)) &&
            ((!download && (!write || !readonly)) ||
             (download && readonly && write && byte_access)) &&
            (!write || byte_access || wemask!=2'b00) &&
            (32'(phys)<BACKEND_BYTES);
        word_addr=0; word_wdata=0; word_we=0; read_high=1'b0;
        if(valid) begin
            word_addr={phys[23:1],1'b0};
            read_high=!phys[0];
            if(write) begin
                word_wdata=byte_access ? {wdata[7:0],wdata[7:0]} : wdata;
                word_we=byte_access ? (phys[0] ? 2'b01 : 2'b10) : wemask;
            end
        end
    end
    // Synthesis uses constant region parameters; reject unsafe overrides in sim.
    `ifndef SYNTHESIS
    initial begin
        if (SAMPLE_BYTES<0 || SAMPLE_BYTES>262144)
            $fatal(1,"sample region exceeds unbanked JT6295 physical address space");
        if (MAIN_BASE+MAIN_LEN>WORK_BASE || WORK_BASE+WORK_LEN>Z80_BASE ||
            Z80_BASE+Z80_LEN>BG_BASE || BG_BASE+BG_LEN>SPR_BASE ||
            SPR_BASE+SPR_LEN>OKI_BASE)
            $fatal(1,"region overlap");
        if (BACKEND_BYTES<=0 || BACKEND_BYTES>16777216 || (BACKEND_BYTES%2)!=0 ||
            SPR_BASE+SPR_LEN>BACKEND_BYTES ||
            (SAMPLE_BYTES>0 && OKI_BASE+SAMPLE_BYTES>BACKEND_BYTES))
            $fatal(1,"backend too small or exceeds address width");
        // OR-based translation depends on each region fitting disjoint base bits.
        if ((MAIN_BASE & (MAIN_LEN-1))!=0 || (WORK_BASE & (WORK_LEN-1))!=0 ||
            (Z80_BASE & (Z80_LEN-1))!=0 || (BG_BASE & (BG_LEN-1))!=0 ||
            (SPR_BASE & 32'h3fffff)!=0 || (OKI_BASE & 32'h03ffff)!=0)
            $fatal(1,"region alignment invalid");
    end
    `endif
endmodule
