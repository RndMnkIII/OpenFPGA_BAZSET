// Optional low-area PCM pair crossing for a non-stallable sample producer.
// One source staging register plus one bundled-data mailbox; no resampling.
// A full stage keeps its old coherent pair and records sticky overrun if a
// newer source pulse cannot be accepted. Physical clock/rate/CDC constraints
// and sink pacing must be qualified; this is not an arbitrary async FIFO.
// Common reset is required for both domains. The independent mute level is
// synchronized to the sink and must be applied at sample accept, not mid-bit.
// With FLUSH_ON_MUTE, mute is a coordinated session fence: stop accepting
// source pairs, synchronize mute to the sink, drain queued pairs, wait for
// acknowledged mute and an empty mailbox, then reopen. Both endpoints keep
// their cold reset; no asynchronous mid-session data reset at the serializer.
// A pair accepted before destination mute becomes visible may finish its
// serial frame. New unmuted pairs start only after destination acknowledgement.
// Optional STARTUP_GUARD_CYCLES delays the very first unmuted ready/valid
// acceptance until a candidate is stable for this many destination clocks.
// For a periodic frame sink with matched mean rates, this can avoid launching
// off a marginally early initial sample and underrunning on the next frame.
// It does not resample, guarantee arbitrary clock ratios, or mask a missing
// frame after the first delivery. Muting drains regardless of startup guard.
module bf_pcm_cdc #(
    parameter bit FLUSH_ON_MUTE=0,
    parameter integer STARTUP_GUARD_CYCLES=0
) (
    input wire arst_n,src_clk,src_valid,src_mute,
    input wire signed [15:0] src_left,src_right,
    output wire src_accepted,
    output reg src_overrun,
    input wire dst_clk,dst_ready,
    output wire dst_valid,dst_mute,
    output wire signed [15:0] dst_left,dst_right
);
    wire src_rst_n,dst_rst_n;
    bf_reset_sync #(.STAGES(2)) src_release(.clk(src_clk),.arst_n(arst_n),.rst_n(src_rst_n));
    bf_reset_sync #(.STAGES(2)) dst_release(.clk(dst_clk),.arst_n(arst_n),.rst_n(dst_rst_n));
    reg pending;
    reg [31:0] held;
    wire mb_ready, mb_valid, mb_dst_ready;
    wire source_enabled, mute_request;
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg mute1,mute2;
    assign dst_mute=mute2;
    generate
    if(FLUSH_ON_MUTE) begin : g_session
        reg source_live;
        (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg live_ack1,live_ack2;
        always @(posedge src_clk or negedge src_rst_n) begin
            if(!src_rst_n)begin source_live<=0;live_ack1<=0;live_ack2<=0;end
            else begin
                live_ack1<=!mute2;live_ack2<=live_ack1;
                if(src_mute)source_live<=0;
                else if(!source_live && !live_ack2 && !pending && mb_ready)
                    source_live<=1;
            end
        end
        assign source_enabled=source_live && live_ack2 && !src_mute;
        assign mute_request=!source_live;
    end else begin : g_continuous
        assign source_enabled=1;
        assign mute_request=src_mute;
    end
    endgenerate
    initial if(STARTUP_GUARD_CYCLES<0 || STARTUP_GUARD_CYCLES>255 ||
               (STARTUP_GUARD_CYCLES!=0 && !FLUSH_ON_MUTE))
        $fatal(1,"PCM startup guard requires 0..255 clocks and coordinated mute");
    wire prime_ready;
    generate
    if(STARTUP_GUARD_CYCLES!=0)begin : g_prime
        localparam integer AW=$clog2(STARTUP_GUARD_CYCLES+1);
        localparam [AW-1:0] MATURE=AW'(STARTUP_GUARD_CYCLES);
        reg [AW-1:0] age;
        reg primed;
        assign prime_ready=primed || age==MATURE;
        always @(posedge dst_clk or negedge dst_rst_n)begin
            if(!dst_rst_n)begin age<=0;primed<=0;end
            else if(dst_mute)begin age<=0;primed<=0;end
            else if(!primed)begin
                if(!mb_valid) age<=0;
                else if(age!=MATURE) age<=age+1'b1;
                else if(dst_ready) primed<=1;
            end
        end
    end else begin : g_no_prime
        assign prime_ready=1'b1;
    end
    endgenerate
    assign mb_dst_ready=(dst_ready && prime_ready) || (FLUSH_ON_MUTE && dst_mute);
    assign dst_valid=mb_valid && prime_ready && (!FLUSH_ON_MUTE || !dst_mute);
    wire [31:0] mb_data;
    assign src_accepted=src_rst_n && src_valid && source_enabled && (!pending || mb_ready);
    always @(posedge src_clk or negedge src_rst_n) begin
        if(!src_rst_n) begin pending<=0;held<=0;src_overrun<=0;end
        else begin
            if(src_accepted) begin
                held<=src_mute ? 32'b0 : {src_left,src_right};
                pending<=1;
            end else if(pending && mb_ready) pending<=0;
            if(src_valid && source_enabled && !src_accepted) src_overrun<=1;
        end
    end
    bf_cdc_mailbox #(.WIDTH(32)) sample_mailbox(
        .arst_n(arst_n),.src_clk(src_clk),.src_valid(pending),.src_data(held),.src_ready(mb_ready),
        .dst_clk(dst_clk),.dst_valid(mb_valid),.dst_data(mb_data),.dst_ready(mb_dst_ready));
    assign dst_left=mb_data[31:16];
    assign dst_right=mb_data[15:0];
    always @(posedge dst_clk or negedge dst_rst_n) begin
        if(!dst_rst_n)begin mute1<=1;mute2<=1;end
        else begin mute1<=mute_request;mute2<=mute1;end
    end
endmodule
