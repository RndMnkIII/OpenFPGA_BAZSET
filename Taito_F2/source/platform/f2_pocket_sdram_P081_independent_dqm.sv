// P002 isolated copy: deterministic init of request/ack and pipeline. Original license retained.
//
// sdram
// Copyright (c) 2015-2019 Sorgelig
//
// Some parts of SDRAM code used from project:
// http://hamsterworks.co.nz/mediawiki/index.php/Simple_SDRAM_Controller
//
// This source file is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published
// by the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This source file is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <http://www.gnu.org/licenses/>.

module f2_pocket_sdram
(
    input             init,        // reset to initialize RAM
    input             clk,         // clock 64MHz

    input             doRefresh,
    input             finalb_sprite_late, // stable for admitted game session
    input       [1:0] finalb_fb_phase,    // 0 early, 1 native low, 2 following high
    input       [1:0] finalb_rom_phase,

    inout wire [15:0] SDRAM_DQ,    // 16 bit bidirectional data bus
    output reg [12:0] SDRAM_A,     // 13 bit multiplexed address bus
    output            SDRAM_DQML,  // two byte masks
    output            SDRAM_DQMH,  //
    output reg  [1:0] SDRAM_BA,    // two banks
    output            SDRAM_nCS,   // a single chip select
    output            SDRAM_nWE,   // write enable
    output            SDRAM_nRAS,  // row address select
    output            SDRAM_nCAS,  // columns address select
    output            SDRAM_CKE,   // clock enable
    output            SDRAM_CLK,   // clock for chip

    input      [26:0] ch1_addr,    // 25 bit address for 8bit mode. addr[0] = 0 for 16bit mode for correct operations.
    output reg [31:0] ch1_dout,    // data output to cpu
    input             ch1_req,     // request
    output reg        ch1_ack,

    input      [26:0] ch2_addr,
    output reg [15:0] ch2_dout,
    input             ch2_req,
    output reg        ch2_ack,

    input      [26:0] ch3_addr,
    output reg [63:0] ch3_dout,
    input      [63:0] ch3_din,
    input      [ 7:0] ch3_be,
    input             ch3_req,
    input             ch3_rnw,     // 1 - read, 0 - write
    output reg        ch3_ack,

    input      [26:0] ch4_addr,
    output reg [63:0] ch4_dout,
    input             ch4_req,
    output reg        ch4_ack
);

reg [15:0] dq_out;
(* preserve, dont_merge *) reg [15:0] dq_oe; // one independent IO-enable lane per pin
(* preserve *) reg [15:0] dq_reg; // require physical IOE input FF via QSF
reg ch3_late_capture;
reg ch3_next_capture;
// Both native outputs are registered. Choose source at request acceptance.
wire [15:0] late_stage = dq_reg;
reg late_done;
// P079: same rising-edge capture as P078; no unused DDR sampler.
always @(posedge clk) dq_reg <= SDRAM_DQ;
genvar dq_lane;
generate for(dq_lane=0;dq_lane<16;dq_lane=dq_lane+1) begin : dq_io
    assign SDRAM_DQ[dq_lane] = dq_oe[dq_lane] ? dq_out[dq_lane] : 1'bz;
end endgenerate
// Pocket exposes a single, permanently selected SDRAM device.
assign SDRAM_nCS  = 1'b0;
assign SDRAM_nRAS = command[2];
assign SDRAM_nCAS = command[1];
assign SDRAM_nWE  = command[0];
assign SDRAM_CKE  = 1;
(* preserve, dont_merge *) reg [1:0] dqm_pin; // independent physical DQM IOE flops
assign {SDRAM_DQMH,SDRAM_DQML} = dqm_pin;


// Burst length = 4
localparam BURST_LENGTH        = 4;
localparam BURST_CODE          = (BURST_LENGTH == 8) ? 3'b011 : (BURST_LENGTH == 4) ? 3'b010 : (BURST_LENGTH == 2) ? 3'b001 : 3'b000;  // 000=1, 001=2, 010=4, 011=8
localparam ACCESS_TYPE         = 1'b0;     // 0=sequential, 1=interleaved
localparam CAS_LATENCY         = 3'd3;     // 2 for < 100MHz, 3 for >100MHz
localparam OP_MODE             = 2'b00;    // only 00 (standard operation) allowed
localparam NO_WRITE_BURST      = 1'b0;     // 0= write burst enabled, 1=only single access write
localparam MODE                = {3'b000, NO_WRITE_BURST, OP_MODE, CAS_LATENCY, ACCESS_TYPE, BURST_CODE};

localparam sdram_startup_cycles= 15'd23000;// >214us at 106.77MHz before startup commands
localparam cycles_per_refresh  = 14'd500;  // (64000*64)/8192-1 Calc'd as (64ms @ 64MHz)/8192 rose
localparam startup_refresh_max = 15'h7fff;

// SDRAM commands
wire [2:0] CMD_NOP             = 3'b111;
wire [2:0] CMD_ACTIVE          = 3'b011;
wire [2:0] CMD_READ            = 3'b101;
wire [2:0] CMD_WRITE           = 3'b100;
wire [2:0] CMD_PRECHARGE       = 3'b010;
wire [2:0] CMD_AUTO_REFRESH    = 3'b001;
wire [2:0] CMD_LOAD_MODE       = 3'b000;

reg [14:0] refresh_count = startup_refresh_max - sdram_startup_cycles;
reg  [2:0] command;


localparam STATE_STARTUP = 0;
localparam STATE_WAIT    = 1;
localparam STATE_RW1     = 2;
localparam STATE_IDLE    = 4;
localparam STATE_IDLE_1  = 5;
localparam STATE_IDLE_2  = 6;
localparam STATE_IDLE_3  = 7;
localparam STATE_IDLE_4  = 8;
localparam STATE_IDLE_5  = 9;
localparam STATE_RFSH    = 10;
localparam STATE_RFSH_2  = 11;
localparam STATE_RFSH_3  = 12;
localparam STATE_WRITE_2=13, STATE_WRITE_3=14, STATE_WRITE_4=15;


always @(posedge clk) begin
    reg [CAS_LATENCY+BURST_LENGTH+1:0] data_ready_delay1, data_ready_delay2, data_ready_delay3, data_ready_delay4;

    reg        saved_wr;
    reg [12:0] cas_addr;
    reg [63:0] saved_data;
    reg [7:0] saved_be;
    reg  [3:0] state = STATE_STARTUP;

    reg       ch1_req_1, ch2_req_1, ch3_req_1, ch4_req_1;
    reg       ch1_rq, ch2_rq, ch3_rq, ch4_rq;
    reg [1:0] ch;

    reg [26:1] ch1_addr_1, ch2_addr_1, ch3_addr_1, ch4_addr_1;

    reg        ch3_rnw_1;
    reg [63:0] ch3_din_1;
    reg [ 7:0] ch3_be_1;

    reg        doRefresh_1;

    ch1_req_1 <= ch1_req;
    ch2_req_1 <= ch2_req;
    ch3_req_1 <= ch3_req;
    ch4_req_1 <= ch4_req;

    ch3_rnw_1  <= ch3_rnw;
    ch3_addr_1 <= ch3_addr[26:1];
    ch3_din_1  <= ch3_din;
    ch3_be_1   <= ch3_be;

    ch1_addr_1 <= ch1_addr[26:1];
    ch2_addr_1 <= ch2_addr[26:1];
    ch4_addr_1 <= ch4_addr[26:1];

    doRefresh_1 <= doRefresh;

    if (ch1_req != ch1_req_1) ch1_rq <= 1;
    if (ch2_req != ch2_req_1) ch2_rq <= 1;
    if (ch3_req != ch3_req_1) ch3_rq <= 1;
    if (ch4_req != ch4_req_1) ch4_rq <= 1;

    refresh_count <= refresh_count+1'b1;

    data_ready_delay1 <= data_ready_delay1>>1;
    data_ready_delay2 <= data_ready_delay2>>1;
    data_ready_delay3 <= data_ready_delay3>>1;
    data_ready_delay4 <= data_ready_delay4>>1;


    if(data_ready_delay1[4]) ch1_dout[15:00] <= dq_reg;
    if(data_ready_delay1[3]) ch1_dout[31:16] <= dq_reg;
    if(data_ready_delay1[3]) ch1_ack <= ch1_req;

    if(data_ready_delay2[4]) ch2_dout[15:00] <= dq_reg;
    if(data_ready_delay2[4]) ch2_ack <= ch2_req;

    // P068: one registered output bank for early and late bursts.
    // All 64 bits are stable for a full memory cycle before a late ACK.
    // No combinational last-beat bypass or early/late 64-bit output mux.
    if(data_ready_delay3[4] && !ch3_late_capture) ch3_dout[15:0] <= dq_reg;
    if(data_ready_delay3[3] && !ch3_late_capture) ch3_dout[31:16] <= dq_reg;
    if(data_ready_delay3[2] && !ch3_late_capture) ch3_dout[47:32] <= dq_reg;
    if(data_ready_delay3[1] && !ch3_late_capture) ch3_dout[63:48] <= dq_reg;
    if(data_ready_delay3[4] && ch3_late_capture) ch3_dout[15:0] <= late_stage;
    if(data_ready_delay3[3] && ch3_late_capture) ch3_dout[31:16] <= late_stage;
    if(data_ready_delay3[2] && ch3_late_capture) ch3_dout[47:32] <= late_stage;
    if(data_ready_delay3[1] && ch3_late_capture) ch3_dout[63:48] <= late_stage;
    late_done <= data_ready_delay3[0] && ch3_late_capture;
    if(data_ready_delay3[1] && !ch3_late_capture) ch3_ack <= ch3_req;
    if(late_done) ch3_ack <= ch3_req;

    if(data_ready_delay4[4]) ch4_dout[15:00] <= dq_reg;
    if(data_ready_delay4[3]) ch4_dout[31:16] <= dq_reg;
    if(data_ready_delay4[2]) ch4_dout[47:32] <= dq_reg;
    if(data_ready_delay4[1]) ch4_dout[63:48] <= dq_reg;
    if(data_ready_delay4[1]) ch4_ack <= ch4_req;

    dq_oe <= 16'h0000;

    command <= CMD_NOP;
    case (state)
        STATE_STARTUP: begin
            SDRAM_A    <= 13'h1800; dqm_pin <= 2'b11; // mask DQ during startup NOPs
            SDRAM_BA   <= 0;

            // All the commands during the startup are NOPS, except these
            if (refresh_count == startup_refresh_max-80) begin
                // ensure all rows are closed
                command     <= CMD_PRECHARGE;
                SDRAM_A[10] <= 1;  // all banks
                SDRAM_BA    <= 2'b00;
            end
            if (refresh_count == startup_refresh_max-70) begin
                // these refreshes need to be at least tRFC (80ns) apart
                command     <= CMD_AUTO_REFRESH;
            end
            if (refresh_count == startup_refresh_max-60) begin
                command     <= CMD_AUTO_REFRESH;
            end
            if (refresh_count == startup_refresh_max-50) begin
                // Now load the mode register
                command     <= CMD_LOAD_MODE;
                SDRAM_A     <= MODE; dqm_pin <= MODE[12:11];
            end
            if (refresh_count == startup_refresh_max-46) begin
                command <= CMD_LOAD_MODE;
                SDRAM_BA <= 2'b10;
                SDRAM_A <= 0; dqm_pin <= 0; // full array self-refresh, full drive strength
            end

            if (refresh_count==0) begin
                state   <= STATE_IDLE;
                refresh_count <= 0;
            end
        end

        STATE_IDLE_5: state <= STATE_IDLE_4;
        STATE_IDLE_4: state <= STATE_IDLE_3;
        STATE_IDLE_3: state <= STATE_IDLE_2;
        STATE_IDLE_2: state <= STATE_IDLE_1;
        STATE_IDLE_1: state <= STATE_IDLE;

        STATE_RFSH: state <= STATE_RFSH_2;
        STATE_RFSH_2: state <= STATE_RFSH_3;
        STATE_RFSH_3: state <= STATE_IDLE_5;

        STATE_IDLE: begin
            if (refresh_count > cycles_per_refresh) begin // emergency refresh, mainly for downloading rom/paused core
                state         <= STATE_RFSH;
                command       <= CMD_AUTO_REFRESH;
                refresh_count <= refresh_count - cycles_per_refresh + 1'd1;
            end
            else if(ch2_rq) begin
                {cas_addr[12:9],SDRAM_BA,SDRAM_A,cas_addr[8:0]} <= {2'b00, 1'b1, ch2_addr_1[25:1]}; dqm_pin <= ch2_addr_1[22:21];
                saved_wr   <= 0;
                ch         <= 1;
                ch2_rq     <= 0;
                command    <= CMD_ACTIVE;
                state      <= STATE_WAIT;
            end
            else if(ch1_rq) begin
                {cas_addr[12:9],SDRAM_BA,SDRAM_A,cas_addr[8:0]} <= {2'b00, 1'b1, ch1_addr_1[25:1]}; dqm_pin <= ch1_addr_1[22:21];
                saved_wr   <= 0;
                ch         <= 0;
                ch1_rq     <= 0;
                command    <= CMD_ACTIVE;
                state      <= STATE_WAIT;
            end
            else if(ch4_rq) begin
                {cas_addr[12:9],SDRAM_BA,SDRAM_A,cas_addr[8:0]} <= {2'b00, 1'b1, ch4_addr_1[25:1]}; dqm_pin <= ch4_addr_1[22:21];
                saved_wr   <= 0;
                ch         <= 3;
                ch4_rq     <= 0;
                command    <= CMD_ACTIVE;
                state      <= STATE_WAIT;
            end
            else if(ch3_rq) begin
                // Byte range 0x1500000..0x1D7FFFF: sprite framebuffer and graphics only.
                ch3_late_capture <= finalb_sprite_late && ch3_rnw_1 &&
                    ch3_addr_1 >= 26'h0A80000 && ch3_addr_1 < 26'h0EC0000 &&
                    ((ch3_addr_1 < 26'h0AC0000 ? finalb_fb_phase : finalb_rom_phase) != 0);
                ch3_next_capture <= (ch3_addr_1 < 26'h0AC0000 ? finalb_fb_phase : finalb_rom_phase) == 2;
                saved_data <= ch3_din_1;
                saved_be <= ch3_be_1;
                saved_wr   <= ~ch3_rnw_1;
                ch         <= 2;
                ch3_rq     <= 0;
                if (ch3_rnw_1) begin
                    {cas_addr[12:9],SDRAM_BA,SDRAM_A,cas_addr[8:0]} <= {2'b00, 1'b1, ch3_addr_1[25:1]}; dqm_pin <= ch3_addr_1[22:21];
                end else begin
                    {cas_addr[12:9],SDRAM_BA,SDRAM_A,cas_addr[8:0]} <= {~ch3_be_1[1:0], 1'b1, ch3_addr_1[25:1]}; dqm_pin <= ch3_addr_1[22:21];
                end
                command    <= CMD_ACTIVE;
                state      <= STATE_WAIT;
            end
            else if (doRefresh_1) begin
                state         <= STATE_RFSH;
                command       <= CMD_AUTO_REFRESH;
                refresh_count <= 0;
            end
        end

        STATE_WAIT: state <= STATE_RW1;
        STATE_RW1: begin
            SDRAM_A <= cas_addr; dqm_pin <= cas_addr[12:11];
            if(saved_wr) begin
                command  <= CMD_WRITE;
                dq_out <= saved_data[15:0]; dq_oe <= 16'hffff;
                state <= STATE_WRITE_2;
            end
            else begin
                command <= CMD_READ;
                state   <= STATE_IDLE_5;
                     if(ch == 0) data_ready_delay1[CAS_LATENCY+BURST_LENGTH+1] <= 1;
                else if(ch == 1) data_ready_delay2[CAS_LATENCY+BURST_LENGTH+1] <= 1;
                else if(ch == 2) data_ready_delay3[CAS_LATENCY+BURST_LENGTH+1] <= 1;
                else             data_ready_delay4[CAS_LATENCY+BURST_LENGTH+1] <= 1;
            end
        end

        // SDRAM captures DQ and DQM on every beat of the BL4 WRITE.
        // CPU and loader retain their original first-word-only mask, including unaligned columns.
        STATE_WRITE_2: begin
            SDRAM_A[12:11] <= ~saved_be[3:2]; dqm_pin <= ~saved_be[3:2];
            dq_out <= saved_data[31:16]; dq_oe <= 16'hffff;
            state <= STATE_WRITE_3;
        end
        STATE_WRITE_3: begin
            SDRAM_A[12:11] <= ~saved_be[5:4]; dqm_pin <= ~saved_be[5:4];
            dq_out <= saved_data[47:32]; dq_oe <= 16'hffff;
            state <= STATE_WRITE_4;
        end
        STATE_WRITE_4: begin
            SDRAM_A[12:11] <= ~saved_be[7:6]; dqm_pin <= ~saved_be[7:6];
            dq_out <= saved_data[63:48]; dq_oe <= 16'hffff;
            ch3_ack <= ch3_req;
            // Five clocks to next command, satisfying tDAL (write recovery + precharge).
            state <= STATE_IDLE_4;
        end
    endcase

    if (init) begin
        ch3_late_capture <= 0; ch3_next_capture <= 0;
        state <= STATE_STARTUP;
        command <= CMD_NOP;
        data_ready_delay1 <= 0; data_ready_delay2 <= 0;
        data_ready_delay3 <= 0; data_ready_delay4 <= 0;
        ch1_rq <= 0; ch2_rq <= 0; ch3_rq <= 0; ch4_rq <= 0;
        ch1_req_1 <= ch1_req; ch2_req_1 <= ch2_req;
        ch3_req_1 <= ch3_req; ch4_req_1 <= ch4_req;
        ch1_ack <= ch1_req; ch2_ack <= ch2_req;
        ch3_ack <= ch3_req; ch4_ack <= ch4_req;
        ch1_dout <= 0; ch2_dout <= 0; ch3_dout <= 0; ch4_dout <= 0;
        late_done <= 0;
        SDRAM_A <= 0; dqm_pin <= 0; SDRAM_BA <= 0;
        refresh_count <= startup_refresh_max - sdram_startup_cycles;
    end
end

altddio_out
#(
    .extend_oe_disable("OFF"),
    .intended_device_family("Cyclone V"),
    .invert_output("OFF"),
    .lpm_hint("UNUSED"),
    .lpm_type("altddio_out"),
    .oe_reg("UNREGISTERED"),
    .power_up_high("OFF"),
    .width(1)
)
sdramclk_ddr
(
    .datain_h(1'b0),
    .datain_l(1'b1),
    .outclock(clk),
    .dataout(SDRAM_CLK),
    .aclr(1'b0),
    .aset(1'b0),
    .oe(1'b1),
    .outclocken(1'b1),
    .sclr(1'b0),
    .sset(1'b0)
);

endmodule


