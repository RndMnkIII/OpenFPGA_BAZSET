// =============================================================================
// tc0040ioc.sv
// Taito TC0040IOC — digital I/O + watchdog (Chase H.Q.)
// =============================================================================
// Port of MAME src/mame/taito/taitoio.cpp's tc0040ioc_device. "Taito's
// first custom I/O interface": a 64-pin DIP with an address port and a
// data port. Indirect addressing scheme -- odd byte offsets are control
// operations (address select on write, watchdog-reset-and-return-0 on
// read); even byte offsets access whatever the selected address currently
// points at.
//
// Register map (byte offsets, matches MAME exactly):
//   0x00  R   input port 0 (DSA -- DIP switch bank A)
//   0x01  R   watchdog reset, returns 0
//   0x02  R   input port 1 (DSB -- DIP switch bank B)
//   0x03  R   watchdog reset, returns 0
//   0x04  RW  coin counters/lockout (write: m_port select happens on ODD
//             offsets only per MAME -- offset 0x04 itself is the DATA
//             offset for whichever address m_port currently holds; see
//             note below on how this maps to Chase HQ's actual bus wiring)
//   0x05  W   sets m_port (address select)
//   0x06..    input port 2/3 (1P/2P) and coin input (offset 7) via the
//             same indirect data/control offset pairing
//
// IMPORTANT: MAME's tc0040ioc_device numbers its OWN internal offsets
//0-7 (a small internal register file addressed by an m_port selector
// that's itself set via odd-offset writes), which is a different, more
// indirect scheme than "one fixed offset per port." This first cut
// implements the literal MAME semantics (m_port register + odd/even
// split) rather than assuming a flat memory-mapped register file, since
// that indirection is exactly how the real chip behaves and Chase HQ's
// $400001/$400003 memory-map entries ("portreg/input bypass",
// "watchdog/port") are consistent with this odd/even split.
// =============================================================================

`timescale 1ns / 1ps

module tc0040ioc (
    input  logic       clk,
    input  logic        reset,

    input  logic        cs,
    input  logic         we,
    input  logic [2:0]  addr,        // byte address within the I/O window
    input  logic [7:0]  din,
    output logic [7:0]  dout,

    input  logic [7:0]  dsa,         // DIP switch bank A (port 0)
    input  logic [7:0]  dsb,         // DIP switch bank B (port 1)
    input  logic [7:0]  in_1p,       // player 1 inputs (port 2)
    input  logic [7:0]  in_2p,       // player 2 inputs (port 3)
    input  logic [7:0]  coin_in,     // coin port (port 7)

    output logic [3:0]  coin_ctrl,   // coin counter/lockout nibble (port 4 write)
    output logic        watchdog_kick, // one-cycle pulse on any odd-offset read
    // Selected-port readback, for driver-level bypass logic (Chase HQ's
    // chasehq_input_bypass_r needs to know m_port to special-case ports
    // 0x08-0x0d before falling back to the standard portreg_r path).
    output logic [3:0]  port_sel
);

    logic [3:0] m_port;
    assign port_sel = m_port;

    // Port 4 readback. Verified verbatim against MAME's real
    // tc0040ioc_device::portreg_w/portreg_r (src/mame/taito/taitoio.cpp,
    // fetched fresh this session):
    //     portreg_w: if (m_port < size(m_regs)) m_regs[m_port] = data;
    //                switch(m_port) { case 4: m_write_4_cb(data & 0x0f); ... }
    //     portreg_r: case 4: return m_regs[4];
    // The FULL byte written is stored and read back -- only the external
    // coin-lockout hardware line sees the masked nibble, as a side effect,
    // separate from the readable register. Our earlier RTL stored just the
    // masked nibble and re-padded the top nibble with 0 on readback
    // ({4'h0,coin_ctrl}), so any self-test writing a full byte to port 4 and
    // reading it back to verify a round-trip would see its own upper nibble
    // silently zeroed -- exactly the shape of failure a real bad TC0040IOC
    // chip also produces, which is why this looked identical to hardware
    // rot in the "I/O ERROR" self-test screen.
    logic [7:0] port4_reg;

    // Real chip semantics (verified against MAME's tc0040ioc_device source,
    // src/mame/taito/taitoio.cpp -- NOT assumed from the odd/even offset
    // convention alone, which turned out backwards from an earlier reading
    // of just the driver's map() line): odd offset = "port_r"/"port_w",
    // i.e. m_port SELECT (port_r reads back which port is selected, port_w
    // sets it). Even offset = "portreg_r"/"portreg_w", i.e. the DATA
    // register accessed through whichever port m_port currently selects.
    always_ff @(posedge clk) begin
        watchdog_kick <= 1'b0;
        if (reset) begin
            m_port    <= 4'd0;
            coin_ctrl <= 4'h0;
            port4_reg <= 8'h00;
        end else if (cs) begin
            if (addr[0]) begin
                // odd offset: port_r (readback handled combinationally
                // below via port_sel)/port_w (select)
                if (we) m_port <= din[3:0];
                else    watchdog_kick <= 1'b1; // watchdog_r shares this offset on this game's wiring
            end else begin
                // even offset: portreg_r/portreg_w -- data through m_port
                if (we && (m_port == 4'd4)) begin
                    coin_ctrl <= din[3:0];
                    port4_reg <= din;
                end
            end
        end
    end

    always_comb begin
        dout = 8'h00;
        if (cs && !we) begin
            if (addr[0]) begin
                dout = 8'h00; // watchdog read returns 0
            end else begin
                case (m_port)
                    3'd0: dout = dsa;
                    3'd1: dout = dsb;
                    3'd2: dout = in_1p;
                    3'd3: dout = in_2p;
                    3'd4: dout = port4_reg;
                    3'd7: dout = coin_in;
                    default: dout = 8'hFF;
                endcase
            end
        end
    end

endmodule
