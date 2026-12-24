// m6301ysv_mcu.sv -- on-chip blocks of the HD6301Y0 family: registers $00-$27, 256 B RAM $0040-$013F, 16 K ROM select $C000,
// ports 1-7, timer 1 (two output compares, input capture), timer 2, RAM / port 5 and port 6 control, interrupt priority.
// Copyright (C) 2026 Rodimus.  From the Hitachi HD6301 / HD6303 Series Handbook (1989), HD6301Y0 sections 2-5.
// Reads are registered (valid 1 clk after the address); their side effects and all writes act at cyc_end.  Timer cycle
// placement follows m6800sv_mcu.sv (the 6301V block); the IS / Tin / TCLK pins are sampled at E fall #unverified.

module m6301ysv_mcu #(
    parameter bit HAS_ROM = 1'b1
) (
    input  logic        clk,
    input  logic        reset_n,
    input  logic  [1:0] mode,
    input  logic        cyc_end,
    input  logic        acc,            // the CPU owns this cycle (not halted)
    input  logic [15:0] a,
    input  logic        rw,
    input  logic  [7:0] wd,
    output logic        int_sel,
    output logic        rom_sel,
    output logic  [7:0] rd_q,
    output logic        addr_err,
    output logic        irq1_n,
    output logic        irq2,
    output logic [15:0] irq2_vec,
    output logic        halt_en, mr_en, amr_en,
    input  logic  [7:0] p1_in, p2_in, p3_in, p4_in, p5_in, p6_in,
    output logic  [7:0] p1_out, p2_out, p3_out, p4_out, p5_out, p6_out, p7_out,
    output logic  [7:0] p1_ddr, p2_ddr, p3_ddr, p4_ddr, p5_ddr, p6_ddr
);
    // ------------------------------------------------------------------ map (Fig. 2-4)
    wire       single   = (mode == 2'd3);
    wire [5:0] r        = a[5:0];
    wire       regs_hit = (a[15:6] == 10'h000) && (r < 6'h28);
    wire       reg_ext  = !single && (r == 6'h00 || r == 6'h02 || r == 6'h04 || r == 6'h05 || r == 6'h06 || r == 6'h07 ||
                                      r == 6'h18);
    wire       reg_sel  = regs_hit & ~reg_ext;
    logic      rame, stby_pwr, irq1e, irq2e;
    wire       ram_area = (a >= 16'h0040) && (a < 16'h0140);
    wire       ram_sel  = ram_area & rame;
    assign rom_sel = HAS_ROM && (mode != 2'd1) && (a[15:14] == 2'b11);
    assign int_sel = reg_sel | ram_sel | rom_sel;
    // op-code fetches that trap (Table 3-8): $0000-$001F; single chip: everything but RAM and ROM (Fig. 2-4 #unverified)
    assign addr_err = single ? ~(ram_area | rom_sel) : (a < 16'h0020);

    wire rd  = cyc_end & acc & rw & reg_sel;
    wire wr  = cyc_end & acc & ~rw & reg_sel;

    logic [7:0] ram [0:255];
    logic [7:0] ram_q;
    always_ff @(posedge clk) begin
        if (cyc_end && acc && !rw && ram_sel) ram[a[7:0]] <= wd;
        ram_q <= ram[a[7:0]];
    end

    // ------------------------------------------------------------------ state
    logic [15:0] cnt, ocr1, ocr2, icr;
    logic  [7:0] cnt_lsb, frc_hi;
    logic        icf, ocf1, ocf2, tof, eici, eoci1, etoi, iedg, olvl1;
    logic        eoci2, olvl2, oe2, oe1, lvl1, lvl2;
    logic        seen_icf, seen_ocf1, seen_ocf2, seen_tof, tin_q, ic_due;
    logic  [7:0] t2cnt, tconr;
    logic        cmf, ecmi, t2e, tout3, tclk_q;
    logic  [1:0] tos, cks;
    logic  [7:0] p1_d, p2_d, p3_d, p4_d, p5_d, p6_d, p6_lat, p2_dr;
    logic  [4:0] p7_d;
    logic        p1_dd, p3_dd;
    logic        isf, isie, ose, oss, le, seen_isf, is_q, latched, os_n;
    logic  [7:0] rmcr, trcsr;

    wire        wr_fh  = wr && r == 6'h09;
    wire        wr_fl  = wr && r == 6'h0A;
    wire        wr_o1  = wr && (r == 6'h0B || r == 6'h0C);
    wire        wr_o2  = wr && (r == 6'h19 || r == 6'h1A);
    wire [15:0] cnt_nx = wr_fh ? 16'hFFF8 : wr_fl ? {frc_hi, wd} : cnt + 16'd1;
    wire [15:0] o1_nx  = {(wr && r == 6'h0B) ? wd : ocr1[15:8], (wr && r == 6'h0C) ? wd : ocr1[7:0]};
    wire [15:0] o2_nx  = {(wr && r == 6'h19) ? wd : ocr2[15:8], (wr && r == 6'h1A) ? wd : ocr2[7:0]};
    // the compare is inhibited for the cycle after a high-byte write (4.2)
    wire        m1     = (cnt_nx == o1_nx) && !(wr && r == 6'h0B);
    wire        m2     = (cnt_nx == o2_nx) && !(wr && r == 6'h19);
    wire        ovf    = (cnt == 16'hFFFF) && !wr_fh && !wr_fl;
    wire        ic_edge = iedg ? (p2_in[0] & ~tin_q) : (~p2_in[0] & tin_q);
    wire        rd_ich = rd && r == 6'h0D;                 // the capture waits one cycle (4.3)
    wire        ic_go  = ic_due && !rd_ich;

    logic       t2_tick;
    always_comb begin
        case (cks)
            2'd0:    t2_tick = 1'b1;
            2'd1:    t2_tick = (cnt[2:0] == 3'd7);
            2'd2:    t2_tick = (cnt[6:0] == 7'h7F);
            default: t2_tick = p2_in[7] & ~tclk_q;
        endcase
    end
    wire        t2_go    = t2e & t2_tick;
    wire        t2_match = t2_go && (t2cnt == tconr);
    wire        os_go    = oss ? (wr && r == 6'h17) : (rd && r == 6'h17);

    // ------------------------------------------------------------------ reads
    logic [7:0] rd_c, reg_q;
    logic       ram_sel_q;
    always_ff @(posedge clk) begin reg_q <= rd_c; ram_sel_q <= ram_sel; end
    assign rd_q = ram_sel_q ? ram_q : reg_q;
    always_comb begin
        case (r)
            6'h02:   rd_c = (p1_in & ~p1_ddr) | (p1_d & p1_ddr);
            6'h03:   rd_c = (p2_in & ~p2_ddr) | (p2_d & p2_ddr);
            6'h06:   rd_c = (p3_in & ~p3_ddr) | (p3_d & p3_ddr);
            6'h07:   rd_c = (p4_in & ~p4_ddr) | (p4_d & p4_ddr);
            6'h08:   rd_c = {icf, ocf1, tof, eici, eoci1, etoi, iedg, olvl1};
            6'h09:   rd_c = cnt[15:8];
            6'h0A:   rd_c = cnt_lsb;
            6'h0B:   rd_c = ocr1[15:8];
            6'h0C:   rd_c = ocr1[7:0];
            6'h0D:   rd_c = icr[15:8];
            6'h0E:   rd_c = icr[7:0];
            6'h0F:   rd_c = {icf, ocf1, ocf2, 1'b1, eoci2, olvl2, oe2, oe1};
            6'h10:   rd_c = {2'b11, rmcr[5:0]};
            6'h11:   rd_c = {3'b001, trcsr[4:0]};
            6'h12:   rd_c = 8'h00;
            6'h14:   rd_c = {stby_pwr, rame, 1'b1, amr_en, halt_en, mr_en, irq2e, irq1e};
            6'h15:   rd_c = (p5_in & ~p5_ddr) | (p5_d & p5_ddr);
            6'h17:   rd_c = ((latched ? p6_lat : p6_in) & ~p6_ddr) | (p6_d & p6_ddr);
            6'h18:   rd_c = {3'b111, p7_d};
            6'h19:   rd_c = ocr2[15:8];
            6'h1A:   rd_c = ocr2[7:0];
            6'h1B:   rd_c = {cmf, ecmi, 1'b1, t2e, tos, cks};
            6'h1D:   rd_c = t2cnt;
            6'h1E:   rd_c = 8'h28;
            6'h21:   rd_c = {isf, isie, ose, oss, le, 3'b111};
            default: rd_c = 8'hFF;
        endcase
    end

    always_ff @(posedge clk) begin
        if (!reset_n) begin
            rame <= 1'b1; amr_en <= 1'b1; halt_en <= 1'b1; mr_en <= 1'b0; irq1e <= 1'b0; irq2e <= 1'b0;
            cnt <= 16'h0000; ocr1 <= 16'hFFFF; ocr2 <= 16'hFFFF; icr <= 16'h0000; cnt_lsb <= 8'h00; frc_hi <= 8'h00;
            {icf, ocf1, ocf2, tof, eici, eoci1, etoi, iedg, olvl1} <= 9'h000;
            {eoci2, olvl2, oe2, oe1, lvl1, lvl2} <= 6'h00;
            {seen_icf, seen_ocf1, seen_ocf2, seen_tof, ic_due} <= 5'h00; tin_q <= 1'b1;
            t2cnt <= 8'h00; tconr <= 8'hFF; {cmf, ecmi, t2e, tout3} <= 4'h0; tos <= 2'd0; cks <= 2'd0; tclk_q <= 1'b1;
            p1_d <= 8'h00; p2_d <= 8'h00; p3_d <= 8'h00; p4_d <= 8'h00; p5_d <= 8'h00; p6_d <= 8'h00; p7_d <= 5'h00;
            p1_dd <= 1'b0; p2_dr <= 8'h00; p3_dd <= 1'b0; p4_ddr <= 8'h00; p5_ddr <= 8'h00; p6_ddr <= 8'h00;
            {isf, isie, ose, oss, le, seen_isf, latched} <= 7'h00; is_q <= 1'b1; os_n <= 1'b1; p6_lat <= 8'h00;
            rmcr <= 8'h00; trcsr <= 8'h00;
        end else if (cyc_end) begin
            // ---------------------------------------------------------- flag clears (a set in the same cycle wins)
            if (rd && r == 6'h08) begin seen_icf <= icf; seen_ocf1 <= ocf1; seen_tof <= tof; end
            if (rd && r == 6'h0F) begin seen_icf <= icf; seen_ocf1 <= ocf1; seen_ocf2 <= ocf2; end
            if (rd && r == 6'h09) begin cnt_lsb <= cnt[7:0]; if (seen_tof) tof <= 1'b0; seen_tof <= 1'b0; end
            if (rd_ich)           begin if (seen_icf)  icf  <= 1'b0; seen_icf  <= 1'b0; end
            if (wr_o1)            begin if (seen_ocf1) ocf1 <= 1'b0; seen_ocf1 <= 1'b0; end
            if (wr_o2)            begin if (seen_ocf2) ocf2 <= 1'b0; seen_ocf2 <= 1'b0; end
            // ---------------------------------------------------------- timer 1
            cnt <= cnt_nx; ocr1 <= o1_nx; ocr2 <= o2_nx;
            if (wr_fh) frc_hi <= wd;
            if (ovf) tof <= 1'b1;
            if (m1) begin ocf1 <= 1'b1; lvl1 <= olvl1; end
            if (m2) begin ocf2 <= 1'b1; lvl2 <= olvl2; end
            tin_q <= p2_in[0];
            ic_due <= ic_edge | (ic_due & rd_ich);
            if (ic_go) begin icr <= cnt_nx; icf <= 1'b1; end
            // ---------------------------------------------------------- timer 2
            tclk_q <= p2_in[7];
            if (wr && r == 6'h1D) t2cnt <= wd;
            else if (t2_match)    t2cnt <= 8'h00;
            else if (t2_go)       t2cnt <= t2cnt + 8'd1;
            if (wr && r == 6'h1B) begin
                {ecmi, t2e, tos, cks} <= {wd[6], wd[4:0]};
                if (!wd[7]) cmf <= 1'b0;
            end
            if (t2_match) begin
                cmf <= 1'b1;
                case (tos)
                    2'd1:    tout3 <= ~tout3;
                    2'd2:    tout3 <= 1'b0;
                    2'd3:    tout3 <= 1'b1;
                    default: ;
                endcase
            end
            if (tos == 2'd0) tout3 <= 1'b0;
            // ---------------------------------------------------------- port 6 handshake
            is_q <= p5_in[4];
            if ((rd || wr) && r == 6'h17) begin
                if (seen_isf) isf <= 1'b0;
                seen_isf <= 1'b0;
            end
            if (rd && r == 6'h17) latched <= 1'b0;
            if (rd && r == 6'h21) seen_isf <= isf;
            if (is_q && !p5_in[4]) begin
                isf <= 1'b1;
                if (le) begin p6_lat <= p6_in; latched <= 1'b1; end
            end
            os_n <= ~os_go;
            // ---------------------------------------------------------- writes
            if (wr) begin
                case (r)
                    6'h00: p1_dd <= wd[0];
                    6'h01: p2_dr <= wd;
                    6'h02: p1_d <= wd;
                    6'h03: p2_d <= wd;
                    6'h04: p3_dd <= wd[0];
                    6'h05: p4_ddr <= wd;
                    6'h06: p3_d <= wd;
                    6'h07: p4_d <= wd;
                    6'h08: {eici, eoci1, etoi, iedg, olvl1} <= wd[4:0];
                    6'h0F: {eoci2, olvl2, oe2, oe1} <= wd[3:0];
                    6'h10: rmcr <= wd;
                    6'h11: trcsr <= wd;
                    6'h14: begin stby_pwr <= wd[7]; rame <= wd[6];
                                 {amr_en, halt_en, mr_en, irq2e, irq1e} <= wd[4:0]; end
                    6'h15: p5_d <= wd;
                    6'h16: p6_ddr <= wd;
                    6'h17: p6_d <= wd;
                    6'h18: p7_d <= wd[4:0];
                    6'h1C: tconr <= wd;
                    6'h20: p5_ddr <= wd;
                    6'h21: begin {isie, ose, oss, le} <= wd[6:3]; if (!wd[3]) latched <= 1'b0; end
                    default: ;
                endcase
            end
        end
    end
    initial stby_pwr = 1'b0;

    // ------------------------------------------------------------------ interrupts (Table 3-9, Fig. 2-24)
    wire ici = icf & eici;
    wire oci = (ocf1 & eoci1) | (ocf2 & eoci2);
    wire toi = tof & etoi;
    wire cmi = cmf & ecmi;
    wire ir2 = irq2e & ~p5_in[1];
    assign irq1_n   = ~((irq1e & ~p5_in[0]) | (isf & isie));
    assign irq2     = ici | oci | toi | cmi | ir2;
    assign irq2_vec = ici ? 16'hFFF6 : oci ? 16'hFFF4 : toi ? 16'hFFF2 : cmi ? 16'hFFEC : ir2 ? 16'hFFEA : 16'hFFF0;

    // ------------------------------------------------------------------ pins
    assign p1_ddr = {8{p1_dd}};
    assign p3_ddr = {8{p3_dd}};
    assign p1_out = p1_d;
    assign p3_out = p3_d;
    assign p4_out = p4_d;
    assign p6_out = p6_d;
    assign p7_out = {3'b111, p7_d};
    always_comb begin
        p2_ddr = p2_dr;
        p2_out = p2_d;
        if (oe1)         begin p2_ddr[1] = 1'b1; p2_out[1] = lvl1;  end
        if (oe2)         begin p2_ddr[5] = 1'b1; p2_out[5] = lvl2;  end
        if (tos != 2'd0) begin p2_ddr[6] = 1'b1; p2_out[6] = tout3; end
        p5_out = p5_d;
        if (ose) p5_out[5] = os_n;
    end
endmodule
