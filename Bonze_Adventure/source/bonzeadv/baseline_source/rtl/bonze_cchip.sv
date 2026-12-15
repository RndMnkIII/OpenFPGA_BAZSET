module bonze_cchip(
    input  logic clk_sys, reset, pause,
    input  logic mem_cs, asic_cs, wr,
    input  logic [9:0] addr,
    input  logic [7:0] din,
    output logic [7:0] dout,
    output logic dtack_n,
    input  logic ext_irq,

    input  logic dl_en, ioctl_wr,
    input  logic [24:0] dl_addr,
    input  logic [7:0] ioctl_dout,

    input  logic service, start1, start2, coin1, coin2, tilt,
    input  logic [5:0] p1,
    input  logic [5:0] p2
);

logic [1:0] div_cnt = 2'd0;
always_ff @(posedge clk_sys) div_cnt <= div_cnt + 2'd1;
wire cen12 = (div_cnt == 2'd0) & ~pause;
wire cs = mem_cs | asic_cs;
wire [10:0] addr11 = {asic_cs,addr};

wire [11:0] mrom_addr;
wire [12:0] eprom_addr;
logic [7:0] mask_rom [0:4095];
logic [7:0] eprom [0:8191];
logic [7:0] mrom_q, eprom_q;
always_ff @(posedge clk_sys) begin
    if (dl_en && ioctl_wr) begin
        if (dl_addr < 25'h1000)
            mask_rom[dl_addr[11:0]] <= ioctl_dout;
        else if (dl_addr < 25'h3000)
            eprom[dl_addr - 25'h1000] <= ioctl_dout;
    end
    mrom_q  <= mask_rom[mrom_addr];
    eprom_q <= eprom[eprom_addr];
end

// Bonze C-Chip ports: PA=start/service, PB=active-high coins,
// PC=P1 controls/tilt. ADC digital channels carry cocktail/P2 inputs.
wire [7:0] pa_in = {~service,~start1,~start2,5'h1f};
wire [7:0] pb_in = {6'h00,coin2,coin1};
wire [7:0] pc_in = {~p1[5],~p1[4],~p1[3],~p1[2],~p1[1],~p1[0],1'b1,~tilt};
// P2/ADC wiring is asymmetric to P1. MiSTer direction bits are
// Right,Left,Down,Up (0..3), which this packing maps to P2 bits 4..1.
wire [7:0] an_in = {1'b1,~p2[5],~p2[4],~p2[3],~p2[2],~p2[1],~p2[0],1'b1};

jttc0030cmd u_cchip(
    .rst(reset), .clk(clk_sys), .cen(cen12),
    .cs(cs), .addr(addr11), .din(din), .dout(dout),
    .rnw(~wr), .dtack_n(dtack_n),
    .int1(ext_irq), .nmi_n(1'b1),
    .pa_in(pa_in), .pb_in(pb_in), .pc_in(pc_in),
    .pa_out(), .pb_out(), .pc_out(),
    .an(an_in),
    .mrom_addr(mrom_addr), .mrom_data(mrom_q),
    .eprom_addr(eprom_addr), .eprom_data(eprom_q),
    .dbg_pc(), .dbg_fetch()
);
endmodule
