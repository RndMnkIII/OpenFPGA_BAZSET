// Pocket-only stereo-slot serial audio transport. Original board RTL unchanged.
// This boundary deliberately uses the existing board's proven mono duplication:
// ZeroTeam_audio assigns out_r = out_l and emits a nominal 48 kHz out_sample.
// Donor: Mr_Do_Castle_Family_Pocket/apf_project/core/transport.sv (exact copy).
// No ROM data. No new resampler, PLL or board clock generation.
// clk_sys is 96 MHz; mclk_12m288 is an independently generated 12.288 MHz clock.
// reset must assert for game/host reset or either failed clock-lock condition.
// The mailbox is a coherent latest-sample transfer, not a rate-matching FIFO.
// Equal nominal rates and suitable phase/clock margins must be qualified.
module zt_pocket_audio_transport (
    input wire clk_sys,
    input wire mclk_12m288,
    input wire reset,
    input wire audio_sample,
    input wire [15:0] pcm_l,
    input wire [15:0] pcm_r,
    output wire audio_mclk,
    output wire audio_lrck,
    output wire audio_dac
);
    // Async assert, domain-local release. The donor mailbox performs its own
    // independent reset synchronization. No asynchronous multibit sampling.
    (* async_reg="true" *) reg [1:0] src_rst = 2'b11;
    (* async_reg="true" *) reg [1:0] serial_rst = 2'b11;
    always @(posedge clk_sys or posedge reset)
        if (reset) src_rst <= 2'b11;
        else src_rst <= {src_rst[0], 1'b0};
    // Serializer changes the Pocket DAC on MCLK falling edges.
    always @(negedge mclk_12m288 or posedge reset)
        if (reset) serial_rst <= 2'b11;
        else serial_rst <= {serial_rst[0], 1'b0};

    // The source data and strobe are synchronous to clk_sys. Upstream
    // registers the PCM and strobe on the same edge; capture on the next.
    reg [15:0] sampled_pcm = 16'd0;
    always @(posedge clk_sys)
        if (src_rst[1]) sampled_pcm <= 16'd0;
        else if (audio_sample) sampled_pcm <= pcm_l;

    // Do not introduce averaging, clipping or unnecessary arithmetic.
    // The right slot is a byte/bit-exact copy of the left in the donor I2S.
    // A future truly stereo producer must get a separate qualified serializer.
`ifndef SYNTHESIS
    always @(posedge clk_sys)
        if (!src_rst[1] && audio_sample && pcm_l !== pcm_r)
            $fatal(1, "zt_pocket_audio_transport: source no longer mono duplicate");
`endif

    wire [15:0] pcm_dest;
    family_pocket_mailbox #(.W(16),.INIT(16'd0)) snd (
        .src_clk(clk_sys), .dst_clk(mclk_12m288), .reset(reset),
        .src_data(sampled_pcm), .dst_data(pcm_dest)
    );
    wire serial_lrck, serial_dac;
    family_pocket_i2s serializer (
        .mclk(mclk_12m288), .reset(serial_rst[1]), .pcm(pcm_dest),
        .lrck(serial_lrck), .dac(serial_dac)
    );

    // Never fabricate/gate the external master clock. Force safe data while
    // reset is asserted even if the audio clock has stopped; release after
    // two local falling edges. Internal serializer has deterministic reset.
    assign audio_mclk = mclk_12m288;
    assign audio_lrck = serial_rst[1] ? 1'b1 : serial_lrck;
    assign audio_dac  = serial_rst[1] ? 1'b0 : serial_dac;
endmodule
