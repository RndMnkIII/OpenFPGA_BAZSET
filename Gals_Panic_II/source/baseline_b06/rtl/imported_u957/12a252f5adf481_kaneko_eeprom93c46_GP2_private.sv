// SPDX-License-Identifier: GPL-3.0-only
// Kaneko 16-bit arcade core for MiSTer FPGA — Copyright (C) 2026 alphanu1
//
// 93C46 serial EEPROM, 64 words x 16 bits.
//
// explbrkr reaches this chip through three different places, which is why it
// took a bus-trace diff to find rather than a reading of the memory map:
//
//     CLK, DI   eeprom_w at d00001 — bit 0 clk, bit 1 di
//     CS        YM2149 #1 port B, written at 40021e
//     DO        YM2149 #1 port A, read at 40021c
//
// Without it the game spins forever in a loop at 00c30a..00c31c, reading
// 40021c a hundred times in the last two thousand bus cycles.
//
// MODELLED ON eepromser.cpp, NOT ON THE DATASHEET
//
// Three behaviours here are not what a plain reading of a 93C46 datasheet
// suggests, and each one cost a round of "the model is right, the trace still
// disagrees" before the device source was read:
//
//   * DO IDLES HIGH. It is open-drain with a pull-up, so outside a read it
//     reads 1, not 0 (eepromser.cpp:288, m_do_tristate = ASSERT_LINE). A model
//     that idles low agrees with 99.7% of the trace, because most reads happen
//     while data is being shifted out and the formatted contents are mostly
//     zero — which is exactly the kind of near-miss that looks like success.
//
//   * WHILE WAITING FOR A START BIT, DO IS THE READY/BUSY STATUS, not the
//     idle level (eepromser.cpp:658, the 93Cxx override). That is what the
//     game polls after a write, and with no status it never leaves the loop.
//
//   * GP2 READS DO NOT STREAM. MAME 0.289 eepromser.h default DISABLE;
//     galpani2.cpp uses that default. After one word, shift in ones.
//
// Timings are MAME's (eeprom.cpp:42-45) and are close to a real part: a write
// takes 1750 us, an erase 1000 us, and erase-all/write-all 8000 us. They are
// parameters in clocks so a different core clock does not silently change them.
//
// Verified two ways: a directed testbench for the protocol, and a replay of
// MAME's own captured CLK/DI/CS sequence checking every value the game reads
// back — 20,910 reads, zero mismatches (`make eetest`).
module kaneko_eeprom93c46_GP2_private #(
    parameter int unsigned CLK_HZ    = 48_000_000,
    parameter int unsigned WRITE_US  = 1750,
    parameter int unsigned ERASE_US  = 1000,
    parameter int unsigned ALL_US    = 8000
) (
    input  wire        clk,          // core clock, not the EEPROM's serial clock
    input  wire        rst,

    input  wire        cs,           // chip select, active high
    input  wire        sk,           // serial clock, sampled — not a clock
    input  wire        di,           // data in
    output logic       do_out,       // data out

    // Backup RAM port, for MiSTer's Save Backup RAM.
    //
    // A 93C46 is non-volatile: settings, high scores and the calibration the
    // game writes at first boot all live here, and they have to survive the
    // core being unloaded or they are not saves at all. Without this the game
    // finds a blank part every time and spends about four seconds reformatting
    // it before it will start.
    //
    // Word-addressed, 64 words, so the file is 128 bytes — which is what
    // `<nvram index="2" size="128"/>` in the MRA asks the HPS to keep.
    input  wire [5:0]  bk_addr,
    input  wire [15:0] bk_din,
    input  wire        bk_we,
    output logic [15:0] bk_q,

    // Direct internal write used by CALC3 mode 08. Unlike bk_we (HPS restore),
    // this is a game-side EEPROM update and therefore marks the backup dirty.
    input  wire        int_we,
    input  wire [5:0]  int_addr,
    input  wire [15:0] int_din,

    // High once the game has changed the contents, until the save is taken.
    // MiSTer's framework asks the core whether it has anything to save each
    // time the OSD is opened (menu.cpp MENU_SAVE_CHECK -> UIO_CHK_UPLOAD), and
    // writes the file if the answer is yes. A core that never says yes never
    // autosaves, however well it implements the upload itself.
    output logic       dirty,
    input  wire        dirty_clr,
    input  wire        backup_upload_active,
    output wire        hps_upload_stale,

    // Telemetry for the replay testbench. Unused in the core.
    output logic [2:0] dbg_state,
    output logic [19:0] dbg_busy,
    output logic       dbg_wen,
    output logic [7:0] dbg_cmd,
    output logic       dbg_cmd_valid
);

    localparam int unsigned US        = CLK_HZ / 1_000_000;
    localparam int unsigned T_WRITE   = WRITE_US * US;
    localparam int unsigned T_ERASE   = ERASE_US * US;
    localparam int unsigned T_ALL     = ALL_US   * US;
    localparam int unsigned BUSY_W    = $clog2(T_ALL + 1);

    // sk and cs arrive from a CPU register write, so they change at the core
    // clock rate and are edge-detected here rather than used as clocks. Using
    // them as clocks would put a CPU-write-rate signal on a clock network.
    logic backup_upload_d = 1'b0;
    logic write_during_upload = 1'b0;
    wire backup_write_window = backup_upload_active || backup_upload_d || dirty_clr;
    // HPS's current backup is stale if an arcade serial write occurs
    // after upload has begun. Preserve dirty until a later upload.
    logic sk_d;
    always_ff @(posedge clk) sk_d <= sk;
    wire sk_rise = sk && !sk_d;
    wire [7:0] serial_completed_cmd = {cmd[6:0],di};
    // A CPU program on the SAME clock as host upload completion
    // is also stale, before sticky write_during_upload updates.
    wire game_serial_writes_NOW = cs && sk_rise && wen &&
       ((state == S_WAIT_DATA && bits == 5'd15) ||
        (state == S_WAIT_CMD && bits == 5'd7 &&
         (((serial_completed_cmd & 8'hc0) == 8'hc0) ||
          ((serial_completed_cmd & 8'hf0) == 8'h20))));
    assign hps_upload_stale = write_during_upload ||
       (backup_write_window && (int_we || game_serial_writes_NOW));

    // CONTENTS COME FROM POWER-UP OR THE LOADER, NEVER FROM RESET
    //
    // A 93C46 is non-volatile. Clearing the array in the reset branch made the
    // contents depend on a reset that must not affect them: with rst tied to
    // power-on it happens to be harmless, but it is one wiring change away
    // from erasing the player's saves, and the whole point of splitting
    // rst_por from rst_sys was to stop that.
    //
    // An unprogrammed part reads as all ones, so that is the power-up state.
    // Quartus turns this into the memory's initialisation file; a reset loop
    // over all 64 words would also have prevented RAM inference outright.
    // Instant ERAL/WRAL is represented by a shared fill word and per-word
    // ownership. Each writer has a private synchronous RAM, with one read
    // replica for HPS and one for the serial interface. No bulk RAM writes.
    // Last writer priority is identical to the original NBA order.
    logic [1:0] owner[0:63];
    logic [15:0] fill_word=16'hffff;
    initial for (integer k=0;k<64;k=k+1) owner[k]=0;
    logic [15:0] host_read_q,internal_read_q,serial_read_q,host_fill_q;
    logic [15:0] host_serial_q,internal_serial_q,serial_serial_q,serial_fill_q;
    logic [1:0] host_owner_q,serial_owner_q;
    logic serial_word_pending;
    wire [15:0] serial_word=serial_owner_q==2'd1 ? host_serial_q:
        serial_owner_q==2'd2 ? internal_serial_q:
        serial_owner_q==2'd3 ? serial_serial_q:serial_fill_q;
    assign bk_q=host_owner_q==2'd1 ? host_read_q:
        host_owner_q==2'd2 ? internal_read_q:
        host_owner_q==2'd3 ? serial_read_q:host_fill_q;

    // S_WAIT_DONE is eepromser.cpp's STATE_WAIT_FOR_COMPLETION. Every command
    // except READ ends there, and it is left only by CS falling. It matters
    // because DO reads HIGH throughout it — not the ready/busy status, which
    // only applies while waiting for a start bit (eepromser.cpp:658). Sending
    // the status here instead reported busy where MAME reported 1, on every
    // programming cycle the game performed.
    typedef enum logic [2:0] {
        S_RESET, S_WAIT_START, S_WAIT_CMD, S_READING, S_WAIT_DATA, S_WAIT_DONE
    } state_t;
    state_t state;

    logic [7:0]  cmd;          // 2 opcode bits then 6 address bits
    logic [31:0] sr;
    logic [4:0]  bits;
    logic [5:0]  addr;
    logic        read_started;         // bits shifted out this read, for streaming
    logic        wen;          // EWEN seen; cleared by EWDS and by reset
    logic [BUSY_W-1:0] busy;

    wire serial_command_end=!rst && cs && sk_rise && state==S_WAIT_CMD && bits==5'd7;
    wire serial_data_end=!rst && cs && sk_rise && state==S_WAIT_DATA && bits==5'd15;
    wire serial_erase=serial_command_end && wen && serial_completed_cmd[7:6]==2'b11;
    wire serial_write=serial_data_end && wen && cmd[7:6]==2'b01;
    wire serial_all_erase=serial_command_end && wen && serial_completed_cmd[7:4]==4'h2;
    wire serial_all_write=serial_data_end && wen && cmd[7:6]!=2'b01;
    wire serial_one=serial_erase||serial_write;
    wire serial_all=serial_all_erase||serial_all_write;
    wire [5:0] serial_addr=serial_erase?serial_completed_cmd[5:0]:addr;
    wire [15:0] serial_data=serial_erase?16'hffff:{sr[14:0],di};
    wire serial_read_edge=!rst&&cs&&sk_rise&&state==S_READING&&!read_started;

    (* ramstyle="M10K" *) logic [15:0] host_h[0:63],host_s[0:63];
    (* ramstyle="M10K" *) logic [15:0] internal_h[0:63],internal_s[0:63];
    (* ramstyle="M10K" *) logic [15:0] serial_h[0:63],serial_s[0:63];
    always_ff @(posedge clk) begin
        if(bk_we) begin host_h[bk_addr]<=bk_din; host_s[bk_addr]<=bk_din; end
        if(int_we) begin internal_h[int_addr]<=int_din; internal_s[int_addr]<=int_din; end
        if(serial_one) begin serial_h[serial_addr]<=serial_data; serial_s[serial_addr]<=serial_data; end
        host_read_q<=host_h[bk_addr]; internal_read_q<=internal_h[bk_addr]; serial_read_q<=serial_h[bk_addr];
        host_owner_q<=owner[bk_addr]; host_fill_q<=fill_word;
        if(serial_read_edge) begin
            host_serial_q<=host_s[addr]; internal_serial_q<=internal_s[addr]; serial_serial_q<=serial_s[addr];
            serial_owner_q<=owner[addr]; serial_fill_q<=fill_word;
        end
        if(serial_all) begin
            fill_word<=serial_all_erase?16'hffff:{sr[14:0],di};
            for(integer k=0;k<64;k=k+1)owner[k]<=0;
        end else begin
            if(bk_we)owner[bk_addr]<=2'd1;
            if(int_we)owner[int_addr]<=2'd2;
            if(serial_one)owner[serial_addr]<=2'd3;
        end
    end

    wire ready = (busy == '0);

    assign dbg_state = state;
    assign dbg_busy  = 20'(busy);
    assign dbg_wen   = wen;
    assign dbg_cmd   = cmd;

    // eepromser.cpp:658 — a 93Cxx returns the ready/busy status while it waits
    // for a start bit, and the ordinary DO level otherwise.
    always_comb begin
        if (state == S_WAIT_START) do_out = ready;
        else                       do_out = serial_word_pending ? serial_word[15] : sr[31];
    end

    integer i;
    always_ff @(posedge clk) begin
        dbg_cmd_valid <= 1'b0;
        backup_upload_d <= backup_upload_active;
        if (backup_upload_active && !backup_upload_d)
            write_during_upload <= 1'b0;
        if (dirty_clr) write_during_upload <= 1'b0;

        // Backup port, handled BEFORE the reset branch and so ungated by it.
        // The HPS sends the save file the moment it parses <nvram> in the MRA,
        // which is before the ROM stream and can be before the core leaves
        // reset; a load dropped there would look exactly like a save that
        // never persisted.
        //
        // In this always_ff and not its own: `mem` may have exactly one driver.
        // Splitting it out reads more clearly and does not synthesise —
        // Error (10028), "can't resolve multiple constant drivers", which the
        // lint step did not object to. (Note the wording: a comment line must
        // not BEGIN with the word verilator, or it is parsed as a pragma —
        // the same trap kaneko_mixer.sv records.)
        // Storage updates are in the dedicated RAM process above.
        if (rst) begin
            dirty <= 1'b0;
            write_during_upload <= 1'b0;
            backup_upload_d <= 1'b0;
            state <= S_RESET; cmd <= 8'd0; sr <= 32'hffff_ffff;
            bits <= 5'd0; addr <= 6'd0; read_started <= 1'b0;
            wen <= 1'b0; busy <= '0; serial_word_pending<=1'b0;
        end else begin
            if (busy != '0) busy <= busy - 1'b1;
            if (dirty_clr && !write_during_upload) dirty <= 1'b0;
            if (int_we) begin
                dirty <= 1'b1;
                if (backup_write_window) write_during_upload <= 1'b1;
            end

            if (!cs) begin
                serial_word_pending<=1'b0;
                state <= S_RESET;
                sr    <= 32'hffff_ffff;   // idles high: open drain with a pull-up
                bits  <= 5'd0;
            end else if (state == S_RESET) begin
                state <= S_WAIT_START;
                sr    <= 32'hffff_ffff;
                bits  <= 5'd0;
            end else if (sk_rise) begin
                case (state)
                    S_WAIT_START: if (di && ready) begin // Original MAME0.289 eepromser.cpp ignores new start bits during busy
                        state <= S_WAIT_CMD;
                        bits  <= 5'd0;
                        sr    <= 32'hffff_ffff;
                    end

                    S_WAIT_CMD: begin
                        cmd  <= {cmd[6:0], di};
                        bits <= bits + 5'd1;
                        if (bits == 5'd7) begin
                            dbg_cmd_valid <= 1'b1;
                            // The command completes on THIS edge, so decode the
                            // value being shifted in rather than the register.
                            addr <= {cmd[4:0], di};
                            casez ({cmd[6:0], di})
                                8'b10??????: begin              // READ
                                    state <= S_READING;
                                    read_started <= 1'b0;
                                    sr    <= 32'd0;             // leading dummy 0
                                end
                                8'b01??????: begin              // WRITE
                                    state <= S_WAIT_DATA;
                                    bits  <= 5'd0;
                                    sr    <= 32'hffff_ffff;
                                end
                                8'b11??????: begin              // ERASE
                                    if (wen) begin
                                        // serial_erase commits in RAM process
                                        dirty <= 1'b1;
                                if (backup_write_window) write_during_upload <= 1'b1;
                                        busy <= BUSY_W'(T_ERASE);
                                    end
                                    state <= S_WAIT_DONE;
                                end
                                8'b0011????: begin              // EWEN
                                    wen   <= 1'b1;
                                    state <= S_WAIT_DONE;
                                end
                                8'b0000????: begin              // EWDS
                                    wen   <= 1'b0;
                                    state <= S_WAIT_DONE;
                                end
                                8'b0010????: begin              // ERAL
                                    if (wen) begin
                                        // serial_all_erase commits in RAM process
                                        dirty <= 1'b1;
                                if (backup_write_window) write_during_upload <= 1'b1;
                                        busy <= BUSY_W'(T_ALL);
                                    end
                                    state <= S_WAIT_DONE;
                                end
                                default: begin                  // WRAL
                                    state <= S_WAIT_DATA;
                                    bits  <= 5'd0;
                                    sr    <= 32'hffff_ffff;
                                end
                            endcase
                        end
                    end

                    // GP2 reads one 16-bit word per command.
                    S_READING: begin
                        // MAME 0.289 GP2: streaming DISABLE. First clock
                        // loads the addressed word. Later clocks shift in 1s,
                        // including the zero tail and eventual high output.
                        if (!read_started) begin
                            serial_word_pending<=1'b1;
                            read_started <= 1'b1;
                        end else if(serial_word_pending) begin
                            sr <= {serial_word[14:0],16'd0,1'b1};
                            serial_word_pending<=1'b0;
                        end else sr <= {sr[30:0], 1'b1};
                    end

                    S_WAIT_DATA: begin
                        sr   <= {sr[30:0], di};
                        bits <= bits + 5'd1;
                        if (bits == 5'd15) begin
                            if (wen) begin
                                if (cmd[7:6] == 2'b01) begin
                                    // serial_write commits in RAM process
                                    busy      <= BUSY_W'(T_WRITE);
                                end else begin
                                    // serial_all_write commits in RAM process
                                    busy <= BUSY_W'(T_ALL);
                                end
                                dirty <= 1'b1;
                                if (backup_write_window) write_during_upload <= 1'b1;
                                state <= S_WAIT_DONE;
                            end else begin
                                // A write attempted while locked does not wait
                                // for a completion it is never going to make;
                                // it resets (eepromser.cpp execute_write_command).
                                state <= S_RESET;
                            end
                        end
                    end

                    // Left only by CS falling, handled above.
                    S_WAIT_DONE: ;

                    default: state <= S_WAIT_START;
                endcase
            end
        end
    end

endmodule
