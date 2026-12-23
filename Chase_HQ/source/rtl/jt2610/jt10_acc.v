/* This file is part of JT12.

 
    JT12 program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    JT12 program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with JT12.  If not, see <http://www.gnu.org/licenses/>.

    Author: Jose Tejada Gomez. Twitter: @topapate
    Version: 1.0
    Date: 21-03-2019
    
    Each channel can use the full range of the DAC as they do not
    get summed in the real chip.

    Operator data is summed up without adding extra bits. This is
    the case of real YM3438, which was used on Megadrive 2 models.


*/

// YM2610
// ADPCM inputs
// Full OP resolution
// No PCM
// 4 OP channels

// ADPCM-A input is added for the time assigned to FM channel 0_10 (i.e. 3)

module jt10_acc(
    input               clk,
    input               clk_en /* synthesis direct_enable */,
    input signed [13:0] op_result,
    input        [ 1:0] rl,
    input               zero,
    input               s1_enters,
    input               s2_enters,
    input               s3_enters,
    input               s4_enters,
    input       [2:0]   cur_ch,
    input       [1:0]   cur_op,
    input   [2:0]       alg,
    input signed [15:0] adpcmA_l,
    input signed [15:0] adpcmA_r,
    input signed [15:0] adpcmB_l,
    input signed [15:0] adpcmB_r,
    // b02 core-local category gains. The Taito board's E400-E403 front/rear
    // speaker controls are NOT wired here. These existing ports are reused only
    // by Chase H.Q.'s user volume controls:
    //   A pair = ADPCM-A + ADPCM-B sound effects
    //   B pair = FM music (PSG is scaled separately in jt12_top.v)
    // 0xff is exact unity. Lower values only attenuate.
    input [7:0] pan_gain_a_l, pan_gain_a_r,
    input [7:0] pan_gain_b_l, pan_gain_b_r,
    // combined output
    output signed [15:0] left,
    output signed [15:0] right
);

// b02 fixed-step user attenuation. The OSD exposes only
// 100/75/50/25/mute, so a general 16x8 multiplier is unnecessary here.
// Keep 0xff bit-identical to the native mix and implement the other menu
// steps with signed shifts/adds. This removes a DSP/multiplier from the
// 96 MHz YM2610 accumulator cone without changing audio/sample cadence.
function signed [15:0] scale_sample;
    input signed [15:0] sample;
    input        [7:0]  gain;
    reg signed [17:0] sample3;
    begin
        sample3 = $signed(sample) + ($signed(sample) <<< 1);
        case (gain)
            8'hff: scale_sample = sample;             // 100%
            8'hc0: scale_sample = sample3 >>> 2;      // 75%
            8'h80: scale_sample = $signed(sample) >>> 1; // 50%
            8'h40: scale_sample = $signed(sample) >>> 2; // 25%
            8'h00: scale_sample = 16'sd0;             // mute
            default: scale_sample = sample;            // fail-safe unity
        endcase
    end
endfunction

reg sum_en;

always @(*) begin
    case ( alg )
        default: sum_en = s4_enters;
        3'd4: sum_en = s2_enters | s4_enters;
        3'd5,3'd6: sum_en = ~s1_enters;        
        3'd7: sum_en = 1'b1;
    endcase
end

wire left_en = rl[1];
wire right_en= rl[0];
wire signed [15:0] opext = { {2{op_result[13]}}, op_result };
wire signed [15:0] adpcmA_user_l = scale_sample(adpcmA_l, pan_gain_a_l);
wire signed [15:0] adpcmA_user_r = scale_sample(adpcmA_r, pan_gain_a_r);
wire signed [15:0] adpcmB_user_l = scale_sample(adpcmB_l, pan_gain_a_l);
wire signed [15:0] adpcmB_user_r = scale_sample(adpcmB_r, pan_gain_a_r);
wire signed [15:0] fm_user_l     = scale_sample(opext,    pan_gain_b_l);
wire signed [15:0] fm_user_r     = scale_sample(opext,    pan_gain_b_r);
reg  signed [15:0] acc_input_l, acc_input_r;
reg acc_en_l, acc_en_r;

// YM2610 mode:
// uses channels 0 and 4 for ADPCM data, throwing away FM data for those channels
// reference: YM2610 Application Notes.
always @(*)
    case( {cur_op,cur_ch} )
        {2'd0,3'd0}: begin // ADPCM-A:
            // amplify by 7.25x to match AES channel balance (upstream JT12 /
            // Superman form -- see the PAN GAIN note at the top of the file)
            acc_input_l = (adpcmA_user_l <<< 2) + (adpcmA_user_l <<< 1) + adpcmA_user_l + (adpcmA_user_l >>> 2);
            acc_input_r = (adpcmA_user_r <<< 2) + (adpcmA_user_r <<< 1) + adpcmA_user_r + (adpcmA_user_r >>> 2);
            `ifndef NOMIX
            acc_en_l    = 1'b1;
            acc_en_r    = 1'b1;
            `else 
            acc_en_l    = 1'b0;
            acc_en_r    = 1'b0;
            `endif
        end
        {2'd0,3'd4}: begin // ADPCM-B:
            acc_input_l = adpcmB_user_l >>> 1;
            acc_input_r = adpcmB_user_r >>> 1;
            `ifndef NOMIX
            acc_en_l    = 1'b1;
            acc_en_r    = 1'b1;
            `else 
            acc_en_l    = 1'b0;
            acc_en_r    = 1'b0;
            `endif
        end
        default: begin
            // Note by Jose Tejada:
            // I don't think we should divide down the FM output
            // but someone was looking at the balance of the different
            // channels and made this arrangement
            // I suppose ADPCM-A would saturate if taken up a factor of 8 instead of 4
            // I'll leave it as it is but I think it is worth revisiting this:
            acc_input_l = fm_user_l >>> 1;
            acc_input_r = fm_user_r >>> 1;
            acc_en_l    = sum_en & left_en;
            acc_en_r    = sum_en & right_en;
        end
    endcase

// Continuous output

jt12_single_acc #(.win(16),.wout(16)) u_left(
    .clk        ( clk            ),
    .clk_en     ( clk_en         ),
    .op_result  ( acc_input_l    ),
    .sum_en     ( acc_en_l       ),
    .zero       ( zero           ),
    .snd        ( left           )
);

jt12_single_acc #(.win(16),.wout(16)) u_right(
    .clk        ( clk            ),
    .clk_en     ( clk_en         ),
    .op_result  ( acc_input_r    ),
    .sum_en     ( acc_en_r       ),
    .zero       ( zero           ),
    .snd        ( right          )
);

`ifdef SIMULATION
// Dump each channel independently
// It dumps values in decimal, left and right
integer f0,f1,f2,f4,f5,f6;
reg signed [15:0] sum_l[0:7], sum_r[0:7];

initial begin
    f0=$fopen("fm0.raw","w");
    f1=$fopen("fm1.raw","w");
    f2=$fopen("fm2.raw","w");
    f4=$fopen("fm4.raw","w");
    f5=$fopen("fm5.raw","w");
    f6=$fopen("fm6.raw","w");
end

always @(posedge clk) begin
    if(cur_op==2'b0) begin
        sum_l[cur_ch] <= acc_en_l ? acc_input_l : 16'd0;
        sum_r[cur_ch] <= acc_en_r ? acc_input_r : 16'd0;
    end else begin
        sum_l[cur_ch] <= sum_l[cur_ch] + (acc_en_l ? acc_input_l : 16'd0);
        sum_r[cur_ch] <= sum_r[cur_ch] + (acc_en_r ? acc_input_r : 16'd0);
    end
end

always @(posedge zero) begin
    $fwrite(f0,"%d,%d\n", sum_l[0], sum_r[0]);
    $fwrite(f1,"%d,%d\n", sum_l[1], sum_r[1]);
    $fwrite(f2,"%d,%d\n", sum_l[2], sum_r[2]);
    $fwrite(f4,"%d,%d\n", sum_l[4], sum_r[4]);
    $fwrite(f5,"%d,%d\n", sum_l[5], sum_r[5]);
    $fwrite(f6,"%d,%d\n", sum_l[6], sum_r[6]);
end
`endif

endmodule
