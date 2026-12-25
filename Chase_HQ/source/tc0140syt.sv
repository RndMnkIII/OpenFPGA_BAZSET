// tc0140syt.sv — Taito TC0140SYT (68k ↔ Z80 mailbox)
// Author: bazset — https://github.com/bazset
//
// Synced verbatim from the Superman core's validated copy on 2026-08-18
// (hardware-tested, mailbox-race and NMI-wake fixes included). Chase HQ's
// previous copy predated those fixes: it used level-triggered CS instead of
// one-cycle edge strobes (a real race with multi-cycle bus writes), had no
// slave_reset_n/NMI-wake gating, and reset mainmode/submode to 0 instead of
// auto-advancing 0->1->2->3->4. See codex_changes.md for the full diff
// rationale. This module now exposes slave_reset_n and 8 debug telemetry
// outputs that chasehq_top.sv does not yet wire up -- required when Chase's
// Z80/sound island is built (Basic Hardware phase), not before.

`timescale 1ns / 1ps

module tc0140syt (
    input  logic       clk,
    input  logic       reset,
    // 1 while Z80 is out of reset (gates NMI until then)
    input  logic       slave_reset_n,

    // 68k side
    input  logic       master_port_cs,
    input  logic       master_comm_cs,
    input  logic       master_we,
    input  logic [7:0] master_din,
    output logic [7:0] master_dout,

    // Z80 side
    input  logic       slave_port_cs,
    input  logic       slave_comm_cs,
    input  logic       slave_we,
    input  logic [7:0] slave_din,
    output logic [7:0] slave_dout,

    // NMI + audio reset
    output logic       nmi_n,          // active-low NMI to Z80
    output logic       audio_reset_n,  // optional; held high unless board wires it

    // sticky telemetry
    output logic       dbg_syt_nmi_en,   // nmi_enabled ever high
    output logic       dbg_syt_pending,  // pending ever true
    output logic       dbg_syt_nmi_arm,  // nmi_arm reached 1
    output logic       dbg_syt_nmi_fall, // nmi_n falling edge
    output logic       dbg_syt_mport_wr, // 68k wrote master port (mode)
    output logic       dbg_syt_mcomm_wr, // 68k wrote master comm (data)
    output logic       dbg_syt_full_set, // PORT01/23_FULL bit was set
    output logic [3:0] dbg_syt_last_mode // last mainmode nibble
);

    // status bits
    localparam logic [7:0] PORT01_FULL        = 8'h01;
    localparam logic [7:0] PORT23_FULL        = 8'h02;
    localparam logic [7:0] PORT01_FULL_MASTER = 8'h04;
    localparam logic [7:0] PORT23_FULL_MASTER = 8'h08;

    logic [3:0] slavedata  [0:3];  // main → slave
    logic [3:0] masterdata [0:3];  // slave → main
    logic [3:0] mainmode, submode;
    logic [7:0] status;
    logic       nmi_enabled;
    logic [7:0] master_read_hold, slave_read_hold;

    // level CS → one-cycle strobes
    logic mp_d, mc_d, sp_d, sc_d;
    always_ff @(posedge clk) begin
        if (reset) begin
            mp_d <= 1'b0;
            mc_d <= 1'b0;
            sp_d <= 1'b0;
            sc_d <= 1'b0;
        end else begin
            mp_d <= master_port_cs;
            mc_d <= master_comm_cs;
            sp_d <= slave_port_cs;
            sc_d <= slave_comm_cs;
        end
    end
    wire mp_stb = master_port_cs & ~mp_d;
    wire mc_stb = master_comm_cs & ~mc_d;
    wire sp_stb = slave_port_cs  & ~sp_d;
    wire sc_stb = slave_comm_cs  & ~sc_d;

    // Master and slave can complete independent bus cycles on the same clock.
    // Merge their flag updates once; a new message wins over its simultaneous
    // consumption so its pending notification survives.
    logic [7:0] status_set, status_clear;
    always_comb begin
        status_set = 8'h00;
        status_clear = 8'h00;
        if (mc_stb && master_we) begin
            if (mainmode == 4'h1) status_set |= PORT01_FULL;
            if (mainmode == 4'h3) status_set |= PORT23_FULL;
        end
        if (sc_stb && slave_we) begin
            if (submode == 4'h1) status_set |= PORT01_FULL_MASTER;
            if (submode == 4'h3) status_set |= PORT23_FULL_MASTER;
        end
        if (sc_stb && !slave_we) begin
            if (submode == 4'h1) status_clear |= PORT01_FULL;
            if (submode == 4'h3) status_clear |= PORT23_FULL;
        end
        if (mc_stb && !master_we) begin
            if (mainmode == 4'h1) status_clear |= PORT01_FULL_MASTER;
            if (mainmode == 4'h3) status_clear |= PORT23_FULL_MASTER;
        end
    end

    // NMI arm: force inactive while Z80 held, then wake delay for clean edge
    localparam int NMI_WAKE_CYCLES = 16;

    wire pending = nmi_enabled && ((status & (PORT01_FULL | PORT23_FULL)) != 8'h00);

    logic        slave_rst_d;
    logic [4:0]  wake_cnt;
    logic        nmi_arm;   // 1 = may assert nmi_n low

    always_ff @(posedge clk) begin
        if (reset) begin
            slave_rst_d <= 1'b0;
            wake_cnt    <= '0;
            nmi_arm     <= 1'b0;
        end else begin
            slave_rst_d <= slave_reset_n;

            if (!slave_reset_n) begin
                // Z80 held: park NMI inactive, prepare for edge on release
                wake_cnt <= '0;
                nmi_arm  <= 1'b0;
            end else if (!slave_rst_d && slave_reset_n) begin
                // Rising edge of slave_reset_n: start wake delay
                wake_cnt <= 5'(NMI_WAKE_CYCLES);
                nmi_arm  <= 1'b0;
            end else if (wake_cnt != 5'd0) begin
                wake_cnt <= wake_cnt - 5'd1;
                nmi_arm  <= 1'b0;
            end else begin
                nmi_arm  <= 1'b1;
            end
        end
    end

    assign nmi_n = ~(nmi_arm && pending);

    // sticky probes
    logic nmi_n_d;
    always_ff @(posedge clk) begin
        if (reset) begin
            dbg_syt_nmi_en    <= 1'b0;
            dbg_syt_pending   <= 1'b0;
            dbg_syt_nmi_arm   <= 1'b0;
            dbg_syt_nmi_fall  <= 1'b0;
            dbg_syt_mport_wr  <= 1'b0;
            dbg_syt_mcomm_wr  <= 1'b0;
            dbg_syt_full_set  <= 1'b0;
            dbg_syt_last_mode <= 4'h0;
            nmi_n_d           <= 1'b1;
        end else begin
            if (nmi_enabled)                dbg_syt_nmi_en  <= 1'b1;
            if (pending)                    dbg_syt_pending <= 1'b1;
            if (nmi_arm)                    dbg_syt_nmi_arm <= 1'b1;
            nmi_n_d <= nmi_n;
            if (!nmi_n && nmi_n_d)          dbg_syt_nmi_fall <= 1'b1;

            if (mp_stb && master_we) begin
                dbg_syt_mport_wr  <= 1'b1;
                dbg_syt_last_mode <= master_din[3:0];
            end
            if (mc_stb && master_we) begin
                dbg_syt_mcomm_wr  <= 1'b1;
                // FULL is set on mode 1 or 3 data writes
                if (mainmode == 4'h1 || mainmode == 4'h3)
                    dbg_syt_full_set <= 1'b1;
            end
            // also catch if status already has FULL (in case set path differs)
            if ((status & (PORT01_FULL | PORT23_FULL)) != 8'h00)
                dbg_syt_full_set <= 1'b1;
        end
    end

    // audio_reset_n (mode-4); held released after global reset
    logic audio_reset_n_r = 1'b1;
    assign audio_reset_n = audio_reset_n_r;

    always_ff @(posedge clk) begin
        if (reset) begin
            mainmode         <= 4'd0;
            submode          <= 4'd0;
            status           <= 8'd0;
            // MAME/TC0140SYT reset state: the sound CPU enables NMI with
            // slave mode 6 after its initialization is complete.
            nmi_enabled      <= 1'b0;
            audio_reset_n_r  <= 1'b1;   // Z80 free to run after global reset
            master_read_hold <= 8'h00;
            slave_read_hold  <= 8'h00;
            for (int i = 0; i < 4; i++) begin
                slavedata[i]  <= 4'd0;
                masterdata[i] <= 4'd0;
            end
        end else begin
            // ---------------------------------------------------------------
            // MASTER writes
            // ---------------------------------------------------------------
            status <= (status & ~status_clear) | status_set;
            if (mp_stb && master_we) begin
                mainmode <= master_din[3:0];
            end

            if (mc_stb && master_we) begin
                unique case (mainmode)
                    4'h0: begin
                        slavedata[0] <= master_din[3:0];
                        mainmode     <= 4'h1;
                    end
                    4'h1: begin
                        slavedata[1] <= master_din[3:0];
                        mainmode     <= 4'h2;
                    end
                    4'h2: begin
                        slavedata[2] <= master_din[3:0];
                        mainmode     <= 4'h3;
                    end
                    4'h3: begin
                        slavedata[3] <= master_din[3:0];
                        mainmode     <= 4'h4;
                    end
                    4'h4: begin
                        // Mode 4 = sound-CPU reset control (MAME behaviour).
                        // Non-zero nibble holds Z80 in reset; zero releases it.
                        audio_reset_n_r <= (master_din[3:0] == 4'h0);
                    end
                    default: ;
                endcase
            end

            // ---------------------------------------------------------------
            // SLAVE writes
            // ---------------------------------------------------------------
            if (sp_stb && slave_we) begin
                submode <= slave_din[3:0];
            end

            if (sc_stb && slave_we) begin
                unique case (submode)
                    4'h0: begin
                        masterdata[0] <= slave_din[3:0];
                        submode       <= 4'h1;
                    end
                    4'h1: begin
                        masterdata[1] <= slave_din[3:0];
                        submode       <= 4'h2;
                    end
                    4'h2: begin
                        masterdata[2] <= slave_din[3:0];
                        submode       <= 4'h3;
                    end
                    4'h3: begin
                        masterdata[3] <= slave_din[3:0];
                        submode       <= 4'h4;
                    end
                    4'h4: begin
                        // port status — no-op write
                    end
                    4'h5: begin
                        nmi_enabled <= 1'b0;
                    end
                    4'h6: begin
                        nmi_enabled <= 1'b1;
                    end
                    default: ;
                endcase
            end

            // ---------------------------------------------------------------
            // Flag clear on data reads (MAME behaviour)
            // ---------------------------------------------------------------
            if (sc_stb && !slave_we) begin
                // Capture before advancing submode. T80 samples DI later in
                // the still-active memory cycle, so the selected nibble must
                // remain stable after this system-clock edge.
                unique case (submode)
                    4'h0: slave_read_hold <= {4'h0, slavedata[0]};
                    4'h1: slave_read_hold <= {4'h0, slavedata[1]};
                    4'h2: slave_read_hold <= {4'h0, slavedata[2]};
                    4'h3: slave_read_hold <= {4'h0, slavedata[3]};
                    4'h4: slave_read_hold <= status;
                    default: slave_read_hold <= 8'h00;
                endcase
                unique case (submode)
                    4'h0: submode <= 4'h1;
                    4'h1: begin
                        submode <= 4'h2;
                    end
                    4'h2: submode <= 4'h3;
                    4'h3: begin
                        submode <= 4'h4;
                    end
                    default: ;
                endcase
            end
            if (mc_stb && !master_we) begin
                unique case (mainmode)
                    4'h0: master_read_hold <= {4'h0, masterdata[0]};
                    4'h1: master_read_hold <= {4'h0, masterdata[1]};
                    4'h2: master_read_hold <= {4'h0, masterdata[2]};
                    4'h3: master_read_hold <= {4'h0, masterdata[3]};
                    4'h4: master_read_hold <= status;
                    default: master_read_hold <= 8'h00;
                endcase
                unique case (mainmode)
                    4'h0: mainmode <= 4'h1;
                    4'h1: begin
                        mainmode <= 4'h2;
                    end
                    4'h2: mainmode <= 4'h3;
                    4'h3: begin
                        mainmode <= 4'h4;
                    end
                    default: ;
                endcase
            end
        end
    end

    // Master read
    always_comb begin
        master_dout = 8'h00;
        if (master_comm_cs && !master_we) begin
            if (!mc_d) begin
                unique case (mainmode)
                    4'h0: master_dout = {4'h0, masterdata[0]};
                    4'h1: master_dout = {4'h0, masterdata[1]};
                    4'h2: master_dout = {4'h0, masterdata[2]};
                    4'h3: master_dout = {4'h0, masterdata[3]};
                    4'h4: master_dout = status;
                    default: master_dout = 8'h00;
                endcase
            end else begin
                master_dout = master_read_hold;
            end
        end
    end

    // Slave read
    always_comb begin
        slave_dout = 8'h00;
        if (slave_comm_cs && !slave_we) begin
            if (!sc_d) begin
                unique case (submode)
                    4'h0: slave_dout = {4'h0, slavedata[0]};
                    4'h1: slave_dout = {4'h0, slavedata[1]};
                    4'h2: slave_dout = {4'h0, slavedata[2]};
                    4'h3: slave_dout = {4'h0, slavedata[3]};
                    4'h4: slave_dout = status;
                    default: slave_dout = 8'h00;
                endcase
            end else begin
                slave_dout = slave_read_hold;
            end
        end
    end

endmodule
