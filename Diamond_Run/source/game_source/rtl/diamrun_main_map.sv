// Diamond Run (KH Video) main 6809 address decode; original BAZSET implementation.
// Reference: MAME gng.cpp commit 7e7a99fd7b5a725a5c60ebc632c166cc2c655335.
// MAME's 0x6000 read=0 is an emulation workaround, NOT verified PCB circuitry.
// 'accept' is the one-cycle completion event from the eventual 6809 bus wrapper.
// External memory/IO are provided by the caller; this is NOT a complete game core.
module diamrun_main_map (
    input  wire        clk,
    input  wire        reset,
    input  wire        bus_valid,
    input  wire        bus_write,
    input  wire        accept,
    input  wire [15:0] cpu_addr,
    input  wire [7:0]  cpu_wdata,
    input  wire [7:0]  ram_data,
    input  wire [7:0]  rom_data,
    input  wire [7:0]  system_in,
    input  wire [7:0]  p1_in,
    input  wire [7:0]  p2_in,
    input  wire [7:0]  dsw1_in,
    input  wire [7:0]  dsw2_in,
    output reg  [7:0]  cpu_rdata,
    output reg  [16:0] rom_addr,
    output reg  [2:0]  bank_entry,
    output wire        ram_read,
    output wire        ram_write,
    output wire        rom_read,
    output wire        fg_write,
    output wire        bg_write,
    output wire        palette_ext_write,
    output wire        palette_write,
    output wire        sound_write,
    output wire        scrollx_write,
    output wire        scrolly_write,
    output wire        sprite_copy,
    output wire        bank_write,
    output wire        noop_write
);
    wire ram_sel = cpu_addr <= 16'h2fff;
    wire rom_sel = cpu_addr >= 16'h4000;
    wire rd = bus_valid && !bus_write;
    wire wr_commit = bus_valid && bus_write && accept;
    assign ram_read = rd && ram_sel;
    assign ram_write = wr_commit && ram_sel;
    assign rom_read = rd && rom_sel && cpu_addr != 16'h6000;
    assign fg_write = wr_commit && (cpu_addr >= 16'h2000 && cpu_addr <= 16'h27ff);
    assign bg_write = wr_commit && (cpu_addr >= 16'h2800 && cpu_addr <= 16'h2fff);
    assign palette_ext_write = wr_commit && (cpu_addr >= 16'h3800 && cpu_addr <= 16'h38ff);
    assign palette_write = wr_commit && (cpu_addr >= 16'h3900 && cpu_addr <= 16'h39ff);
    assign sound_write = wr_commit && cpu_addr == 16'h3a00;
    assign scrollx_write = wr_commit && (cpu_addr == 16'h3b08 || cpu_addr == 16'h3b09);
    assign scrolly_write = wr_commit && (cpu_addr == 16'h3b0a || cpu_addr == 16'h3b0b);
    assign sprite_copy = wr_commit && cpu_addr == 16'h3c00;
    assign bank_write = wr_commit && cpu_addr == 16'h3e00;
    // Diamrun does not have GnG's 3d00-3d07 LS259 main latch.
    assign noop_write = wr_commit && ((cpu_addr >= 16'h3000 && cpu_addr <= 16'h33ff)
                        || cpu_addr == 16'h3d00 || cpu_addr == 16'h3d01
                        || cpu_addr == 16'h6048);
    always @(posedge clk) begin
        if (reset)
            bank_entry <= 3'd0; // until first valid bank write: reset value needs ROM trace
        else if (bank_write)
            bank_entry <= (cpu_wdata == 8'd4) ? 3'd4 : {1'b0, cpu_wdata[1:0]};
    end
    always @* begin
        if (cpu_addr < 16'h4000) begin
            rom_addr = 17'h00000;
        end else if (cpu_addr < 16'h6000) begin
            if (bank_entry == 3'd4)
                rom_addr = 17'h04000 + {3'b000,cpu_addr[12:0]};
            else
                rom_addr = 17'h10000 + {bank_entry,13'b0} + {4'b0000,cpu_addr[12:0]};
        end else begin
            rom_addr = {1'b0,cpu_addr};
        end
    end
    always_comb begin
        cpu_rdata = 8'hff; // MAME unmap-value approximation; PCB/open-bus unknown.
        if (cpu_addr <= 16'h2fff)
            cpu_rdata = ram_data;
        else if (cpu_addr == 16'h3000)
            cpu_rdata = system_in;
        else if (cpu_addr == 16'h3001)
            cpu_rdata = p1_in;
        else if (cpu_addr == 16'h3002)
            cpu_rdata = p2_in;
        else if (cpu_addr == 16'h3003)
            cpu_rdata = dsw1_in;
        else if (cpu_addr == 16'h3004)
            cpu_rdata = dsw2_in;
        else if (cpu_addr == 16'h3c00)
            cpu_rdata = 8'h00; // MAME noprw read; KH PCB electrical data unknown
        else if (cpu_addr == 16'h6000)
            cpu_rdata = 8'h00; // MAME diamrun_hack_r(), not real protection evidence
        else if (cpu_addr >= 16'h4000)
            cpu_rdata = rom_data;
    end
endmodule
