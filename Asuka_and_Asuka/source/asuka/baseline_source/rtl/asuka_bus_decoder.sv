// Asuka & Asuka (Taito, 1988) 68000 bus decode.
// Address map follows MAME src/mame/taito/asuka.cpp.
module asuka_bus_decoder(
    input  logic clk, reset,
    input  logic [23:1] cpu_a,
    input  logic cpu_as_n, cpu_rw, cpu_uds_n, cpu_lds_n,
    input  logic [15:0] cpu_dout,
    output logic [15:0] cpu_din,
    output logic cpu_dtack_n,

    output logic rom_cs, input logic [15:0] rom_dout, input logic rom_ready,
    output logic work_cs, work_we, input logic [15:0] work_dout,
    output logic pcr_cs, pcr_we, input logic [15:0] pcr_dout,
    output logic spr_ctrl_cs,
    output logic sound_port_cs, sound_comm_cs, sound_we, sound_re,
    input  logic [7:0] sound_dout,
    output logic ioc_cs, ioc_we, output logic [2:0] ioc_addr,
    input  logic [7:0] ioc_dout,
    output logic scn_ram_cs, scn_ram_we, input logic [15:0] scn_ram_dout,
    output logic scn_ctrl_cs, scn_ctrl_we, input logic [15:0] scn_ctrl_dout,
    output logic spr_ram_cs, spr_ram_we, input logic [15:0] spr_ram_dout,
    output logic nop_cs,
    output logic dbg_unmapped, output logic [23:0] dbg_unmapped_addr
);
wire active = ~cpu_as_n;
wire [23:0] a = {cpu_a,1'b0};
wire wr = active & ~cpu_rw;

always_comb begin
    rom_cs        = active && (a <= 24'h0fffff);
    work_cs       = active && (a >= 24'h100000) && (a <= 24'h103fff);
    pcr_cs        = active && (a >= 24'h200000) && (a <= 24'h20000f);
    spr_ctrl_cs   = active && (a >= 24'h3a0000) && (a <= 24'h3a0003);
    sound_port_cs = active && (a == 24'h3e0000) && !cpu_lds_n;
    sound_comm_cs = active && (a == 24'h3e0002) && !cpu_lds_n;
    ioc_cs        = active && (a >= 24'h400000) && (a <= 24'h40000f) && !cpu_lds_n;
    ioc_addr      = cpu_a[3:1];
    scn_ram_cs    = active && (a >= 24'hc00000) && (a <= 24'hc0ffff);
    nop_cs        = active && (((a >= 24'h3e0000) && (a <= 24'h3e0001)) ||
                              ((a >= 24'hc10000) && (a <= 24'hc103ff)));
    scn_ctrl_cs   = active && (a >= 24'hc20000) && (a <= 24'hc2000f);
    spr_ram_cs    = active && (a >= 24'hd00000) && (a <= 24'hd03fff);

    work_we       = wr && work_cs;
    pcr_we        = wr && pcr_cs;
    scn_ram_we    = wr && scn_ram_cs;
    scn_ctrl_we   = wr && scn_ctrl_cs;
    spr_ram_we    = wr && spr_ram_cs;
    sound_we      = wr && (sound_port_cs || sound_comm_cs);
    sound_re      = active && cpu_rw && sound_comm_cs;
    ioc_we        = wr && ioc_cs;
end

always_comb begin
    cpu_din = 16'hffff;
    if      (rom_cs)        cpu_din = rom_dout;
    else if (work_cs)       cpu_din = work_dout;
    else if (pcr_cs)        cpu_din = pcr_dout;
    else if (sound_comm_cs) cpu_din = {8'hff,sound_dout};
    else if (ioc_cs)        cpu_din = {8'hff,ioc_dout};
    else if (scn_ram_cs)    cpu_din = scn_ram_dout;
    else if (scn_ctrl_cs)   cpu_din = scn_ctrl_dout;
    else if (spr_ram_cs)    cpu_din = spr_ram_dout;
end

wire any_sel = rom_cs|work_cs|pcr_cs|spr_ctrl_cs|sound_port_cs|sound_comm_cs|
               ioc_cs|scn_ram_cs|scn_ctrl_cs|spr_ram_cs|nop_cs;
reg as_n_d;
always_ff @(posedge clk) begin
    as_n_d <= cpu_as_n;
    if (reset || cpu_as_n) cpu_dtack_n <= 1'b1;
    else if (rom_cs)       cpu_dtack_n <= ~rom_ready;
    else                   cpu_dtack_n <= as_n_d;

    if (reset) begin
        dbg_unmapped <= 1'b0;
        dbg_unmapped_addr <= 24'd0;
    end else if (active && !any_sel && !dbg_unmapped) begin
        dbg_unmapped <= 1'b1;
        dbg_unmapped_addr <= a;
    end
end
endmodule
