/*  This file is part of JT6295.
    JT6295 program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    JT6295 program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with JT6295.  If not, see <http://www.gnu.org/licenses/>.

    Author: Jose Tejada Gomez. Twitter: @topapate
    Version: 1.0
    Date: 6-1-2020 */

module jt6295(
    input                  rst,
    input                  clk,
    input                  cen /* direct_enable */,
    input                  ss,        // ss pin: selects sample rate
    // CPU interface
    input                  wrn,  // active low
    input         [ 7:0]   din,
    output        [ 7:0]   dout,
    // ROM interface
    output        [17:0]   rom_addr,
    output                 rom_adpcm,
    output                 adpcm_capture,
    output        [ 1:0]   rom_voice,
    output        [17:0]   preload_addr,
    output        [ 3:0]   preload_mask,
    input                  preload_ready,
    input         [ 7:0]   rom_data,
    input                  rom_ok,
    // Sound output
    output signed [13:0]   sound,
    output signed [13:0]   sound_raw, // pre-interpolator accumulator, for B.Rap-only A/B selection
    output                 sample,  // 48 kHz for a 1.000 MHz cen
    // Observational diagnostics only; no functional feedback.
    output [3:0] dbg_busy, output [3:0] dbg_start, output [3:0] dbg_stop,
    output [17:0] dbg_start_addr, output [17:0] dbg_stop_addr, output [17:0] dbg_ch_addr,
    output [7:0] dbg_ch_data, output [3:0] dbg_nibble, output dbg_pipe_en, output dbg_sample
);

parameter INTERPOL=0; // 0 = no interpolator
                      // 1 = 4x upsampling, LPF at 0.25*pi
                      // 2 = 4x upsampling, LPF at 0.5*pi (use if there's already)
                      //     an antialising filter after JT6295
parameter SAMPLE=0;   // 0 = output 48 kHz at sample pin
                      // 1 = output actual sample rate (set by SS pin and internal interpolator)

wire        cen_sr;  // sampling rate
wire stop_late_native_phase; // BW628 TEST ONLY
wire        adpcm_capture_raw;
wire        cen_sr4, cen_sr4b; // 4x sampling rate
wire        cen_sr32, // 32x sampling rate
            cen_48k,  // 48 kHz
            cen_eff;  // effective sound sampling rate after optional interpolator

wire [ 3:0] busy, ack, start_raw, start, stop;
wire [3:0] bw830_direct_start_mask;
wire [17:0] bw830_direct_start_addr,bw830_direct_stop_addr;
wire [3:0] bw830_direct_start_att;

wire [3:0] early_stop_mask; // BW646 original CPU stop phase
// A start-pending voice is not yet consuming ADPCM: the first ROM rotation
// primes jt6295_serial while pipe_en is still low. Count only established
// BUSY voices here so BAD means a missing byte that can actually feed decode.
wire [ 3:0] active_voice = busy & ~start_raw;
wire [17:0] start_addr, stop_addr ,
            ch_addr;
wire [ 9:0] ctrl_addr;
wire [ 7:0] ch_data, ctrl_data;
wire [ 3:0] data0, data1, data2, data3, pipe_data;
wire [ 3:0] att, pipe_att;
wire        ctrl_ok, ctrl_cs, zero;
wire        pipe_en;
wire signed [11:0] pipe_snd;

assign start = start_raw; // regression recovery: never gate voice start on preload
// Diagnostic consume edge: only count ROM capture slots that belong to a
// voice which is actually playing or is being started. The raw ROM engine
// visits all four voice slots even while idle, which made the old BAD counter
// saturate in ~1.35 s at B.Rap's 2 MHz clock and falsely look like audio loss.
assign adpcm_capture = adpcm_capture_raw && active_voice[rom_voice];
assign preload_addr = start_addr;
assign preload_mask = start_raw;
assign dout   = { 4'hf, busy | start_raw };
assign sample = SAMPLE==0 ? cen_48k : cen_eff;
assign dbg_busy=busy; assign dbg_start=start_raw; assign dbg_stop=stop;
assign dbg_start_addr=start_addr; assign dbg_stop_addr=stop_addr; assign dbg_ch_addr=ch_addr;
assign dbg_ch_data=ch_data; assign dbg_nibble=pipe_data; assign dbg_pipe_en=pipe_en; assign dbg_sample=sample;

jt6295_timing u_timing(
    .clk        ( clk       ),
    .cen        ( cen       ),
    .ss         ( ss        ),
    .cen_sr     ( cen_sr    ),
    .cen_sr4    ( cen_sr4   ),
    .cen_sr4b   ( cen_sr4b  ),
    .cen_sr32   ( cen_sr32  ),
    .cen_48k    ( cen_48k   ),
    .stop_late_native_phase(stop_late_native_phase)
);

// ROM interface

jt6295_rom u_rom(
    .rst        ( rst           ),
    .clk        ( clk           ),
    .cen4       ( cen_sr4       ),
    .cen32      ( cen_sr32      ),
    // Each parallel accessing device
    .adpcm_addr ( ch_addr       ),
    .ctrl_addr  ( { 8'd0, ctrl_addr } ),
    // Data
    .adpcm_dout ( ch_data       ),
    .ctrl_dout  ( ctrl_data     ),
    // Ok
    .ctrl_ok    ( ctrl_ok       ),
    // ROM interface
    .rom_addr   ( rom_addr      ),
    .rom_adpcm  ( rom_adpcm     ),
    .adpcm_capture( adpcm_capture_raw ),
    .rom_data   ( rom_data      ),
    .rom_ok     ( rom_ok        )
);

// CPU interface

jt6295_ctrl u_ctrl(
    .rst        ( rst           ),
    .stop_late_native_phase ( stop_late_native_phase ),
    .clk        ( clk           ),
    .cen1       ( cen_sr        ),
    .cen4       ( cen_sr4       ),
    // CPU
    .wrn        ( wrn           ),
    .din        ( din           ),
    // Channel address
    .start_addr ( start_addr    ),
    .stop_addr  ( stop_addr     ),
    // Attenuation
    .att        ( att           ),
    // ROM interface
    .rom_addr   ( ctrl_addr     ),
    .rom_data   ( ctrl_data     ),
    .rom_ok     ( ctrl_ok       ),

    .start      ( start_raw     ),
    .stop       ( stop          ),
    .early_stop_mask( early_stop_mask ),
    .direct_start_mask(bw830_direct_start_mask),
    .direct_start_addr(bw830_direct_start_addr),
    .direct_stop_addr(bw830_direct_stop_addr),
    .direct_start_att(bw830_direct_start_att),
    .busy       ( busy          ),
    .ack        ( ack           ),
    .zero       ( zero          )
);

jt6295_serial u_serial(
    .rst        ( rst           ),
    
    .clk        ( clk           ),
    .cen        ( cen_sr        ),
    .cen4       ( cen_sr4       ),
    // Flow
    .start_addr ( start_addr    ),
    .stop_addr  ( stop_addr     ),
    .att        ( att           ),
    .start      ( start         ),
    .stop       ( stop          ),
    .early_stop_mask ( early_stop_mask ),
    .direct_start_mask(bw830_direct_start_mask),
    .direct_start_addr(bw830_direct_start_addr),
    .direct_stop_addr(bw830_direct_stop_addr),
    .direct_start_att(bw830_direct_start_att),
    .busy       ( busy          ),
    .ack        ( ack           ),
    .zero       ( zero          ),
    // ADPCM data feed
    .rom_addr   ( ch_addr       ),
    .rom_data   ( ch_data       ),
    // serialized data
    .pipe_en    ( pipe_en       ),
    .voice_id   ( rom_voice     ),
    .pipe_att   ( pipe_att      ),
    .pipe_data  ( pipe_data     )
);

jt6295_adpcm u_adpcm(
    .rst        ( rst           ),
    .clk        ( clk           ),
    .cen        ( cen_sr4       ),
    // serialized data
    .en         ( pipe_en       ),
    .att        ( pipe_att      ),
    .data       ( pipe_data     ),
    .sound      ( pipe_snd      )
);

jt6295_acc #(.INTERPOL(INTERPOL)) u_acc(
    .rst        ( rst           ),
    .clk        ( clk           ),
    .cen        ( cen_sr        ),
    .cen4       ( cen_sr4       ),
    // serialized data
    .sound_in   ( pipe_snd      ),
    .sound_out  ( sound         ),
    .sound_raw  ( sound_raw     ),
    .sample     ( cen_eff       )
);

`ifdef SIMULATION
integer fsnd;
initial begin
    fsnd=$fopen("jt6295.raw","wb");
end
wire signed [15:0] snd_log = { sound, 2'b0 };
always @(posedge cen_sr) begin
    $fwrite(fsnd,"%u", {snd_log, snd_log});
end
`endif
endmodule