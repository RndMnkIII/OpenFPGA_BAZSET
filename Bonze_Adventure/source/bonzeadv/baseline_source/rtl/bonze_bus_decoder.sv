module bonze_bus_decoder(
    input  logic        clk, reset,
    input  logic [23:1] cpu_a,
    input  logic        cpu_as_n, cpu_rw, cpu_uds_n, cpu_lds_n,
    input  logic [15:0] cpu_dout,
    output logic [15:0] cpu_din,
    output logic        cpu_dtack_n,

    output logic rom_cs, input logic [15:0] rom_dout, input logic rom_ready,
    output logic work_cs, work_we, input logic [15:0] work_dout,
    output logic pcr_cs, pcr_we, input logic [15:0] pcr_dout,
    output logic spr_ctrl_cs,
    output logic dswa_cs, dswb_cs, input logic [7:0] dswa, dswb,
    output logic sound_port_cs, sound_comm_cs, sound_we, sound_re,
    input  logic [7:0] sound_dout,
    output logic cchip_mem_cs, cchip_asic_cs, cchip_we,
    input  logic [7:0] cchip_dout, input logic cchip_dtack_n,
    output logic scn_ram_cs, scn_ram_we, input logic [15:0] scn_ram_dout,
    output logic scn_ctrl_cs, scn_ctrl_we, input logic [15:0] scn_ctrl_dout,
    output logic spr_ram_cs, spr_ram_we, input logic [15:0] spr_ram_dout,
    output logic watchdog_cs, nop_cs,
    output logic dbg_unmapped, output logic [23:0] dbg_unmapped_addr
);

wire active = ~cpu_as_n;
wire [23:0] a = {cpu_a,1'b0};
wire wr = active & ~cpu_rw;
always_comb begin
    rom_cs        = active && ((a <= 24'h03ffff) || ((a >= 24'h080000) && (a <= 24'h0fffff)));
    work_cs       = active && (a >= 24'h10c000) && (a <= 24'h10ffff);
    pcr_cs        = active && (a >= 24'h200000) && (a <= 24'h200007);
    dswa_cs       = active && (a == 24'h390000);
    spr_ctrl_cs   = active && (a == 24'h3a0000);
    dswb_cs       = active && (a == 24'h3b0000);
    watchdog_cs   = active && (a == 24'h3c0000);
    nop_cs        = active && (a == 24'h3d0000);
    sound_port_cs = active && (a == 24'h3e0000) && !cpu_lds_n;
    sound_comm_cs = active && (a == 24'h3e0002) && !cpu_lds_n;
    cchip_mem_cs  = active && (a >= 24'h800000) && (a <= 24'h8007ff) && !cpu_lds_n;
    cchip_asic_cs = active && (a >= 24'h800800) && (a <= 24'h800fff) && !cpu_lds_n;
    scn_ram_cs    = active && (a >= 24'hc00000) && (a <= 24'hc0ffff);
    scn_ctrl_cs   = active && (a >= 24'hc20000) && (a <= 24'hc2000f);
    spr_ram_cs    = active && (a >= 24'hd00000) && (a <= 24'hd03fff);

    work_we    = wr && work_cs;
    pcr_we     = wr && pcr_cs;
    cchip_we   = wr && (cchip_mem_cs || cchip_asic_cs);
    scn_ram_we = wr && scn_ram_cs;
    scn_ctrl_we= wr && scn_ctrl_cs;
    spr_ram_we = wr && spr_ram_cs;
    sound_we   = wr && (sound_port_cs || sound_comm_cs);
    sound_re   = active && cpu_rw && sound_comm_cs;
end
always_comb begin
    cpu_din = 16'hffff;
    if      (rom_cs)        cpu_din = rom_dout;
    else if (work_cs)       cpu_din = work_dout;
    else if (pcr_cs)        cpu_din = pcr_dout;
    else if (dswa_cs)       cpu_din = {8'hff,dswa};
    else if (dswb_cs)       cpu_din = {8'hff,dswb};
    else if (sound_comm_cs) cpu_din = {8'hff,sound_dout};
    else if (cchip_mem_cs || cchip_asic_cs) cpu_din = {8'hff,cchip_dout};
    else if (scn_ram_cs)    cpu_din = scn_ram_dout;
    else if (scn_ctrl_cs)   cpu_din = scn_ctrl_dout;
    else if (spr_ram_cs)    cpu_din = spr_ram_dout;
end

wire cchip_sel = cchip_mem_cs | cchip_asic_cs;
wire any_sel = rom_cs|work_cs|pcr_cs|dswa_cs|spr_ctrl_cs|dswb_cs|watchdog_cs|nop_cs|
               sound_port_cs|sound_comm_cs|cchip_sel|scn_ram_cs|scn_ctrl_cs|spr_ram_cs;
reg as_n_d;
always_ff @(posedge clk) begin
    as_n_d <= cpu_as_n;
    if (reset || cpu_as_n) cpu_dtack_n <= 1'b1;
    else if (rom_cs)       cpu_dtack_n <= ~rom_ready;
    else if (cchip_sel)    cpu_dtack_n <= cchip_dtack_n;
    else                   cpu_dtack_n <= as_n_d;

    if (reset) begin dbg_unmapped <= 1'b0; dbg_unmapped_addr <= 24'd0; end
    else if (active && !any_sel && !dbg_unmapped) begin
        dbg_unmapped <= 1'b1; dbg_unmapped_addr <= a;
    end
end
endmodule
