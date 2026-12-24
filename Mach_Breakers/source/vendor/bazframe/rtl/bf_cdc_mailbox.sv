// One-entry bundled-data CDC mailbox, with common asynchronous reset.
//
// src_valid and src_data must obey ready/valid: held stable until src_ready.
// dst_valid and dst_data are held stable until dst_ready. Only after the
// destination accepts the word does the source get acknowledgement.
//
// RESET CONTRACT: assert the SAME arst_n to both domains, long enough to
// reset all flops; any in-flight word is discarded. Release is synchronized
// independently. A domain is not enabled until the other domain's local
// release has traversed a synchronizer. Independent domain reset is NOT safe:
// it can lose a toggle or make an old toggle look like a new transaction.
//
// TIMING CONTRACT: only request/ack/release controls cross via 2-flop
// synchronizers; src_hold is a bundled-data bus held throughout the round
// trip. It is sampled into dst_data only after the synchronized request is
// seen. The integrator must constrain and verify the src_hold -> dst_data
// path (data settles before the earliest capture edge, e.g. max delay no more
// than one destination period, plus appropriate skew checks) and preserve
// request/ack/release synchronizer stages. Do not simply false-path the
// entire crossing. RTL simulation cannot validate physical CDC/MTBF.
module bf_cdc_mailbox #(
    parameter integer WIDTH=32
) (
    input wire arst_n,
    input wire src_clk,
    input wire src_valid,
    input wire [WIDTH-1:0] src_data,
    output wire src_ready,
    input wire dst_clk,
    output wire dst_valid,
    output reg [WIDTH-1:0] dst_data,
    input wire dst_ready
);
    wire src_rst_n,dst_rst_n;
    bf_reset_sync #(.STAGES(2)) src_release(.clk(src_clk),.arst_n(arst_n),.rst_n(src_rst_n));
    bf_reset_sync #(.STAGES(2)) dst_release(.clk(dst_clk),.arst_n(arst_n),.rst_n(dst_rst_n));

    reg [WIDTH-1:0] src_hold;
    reg req_toggle,ack_toggle;
    reg src_up,dst_up;
    reg dst_pending;

    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg ack_src1,ack_src2;
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg dst_up_src1,dst_up_src2;
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg req_dst1,req_dst2;
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg src_up_dst1,src_up_dst2;

    assign src_ready=src_rst_n && dst_up_src2 && req_toggle==ack_src2;
    assign dst_valid=dst_rst_n && src_up_dst2 && dst_pending;

    always @(posedge src_clk or negedge src_rst_n) begin
        if(!src_rst_n) begin
            src_hold<=0; req_toggle<=0; ack_src1<=0; ack_src2<=0;
            dst_up_src1<=0; dst_up_src2<=0; src_up<=0;
        end else begin
            ack_src1<=ack_toggle; ack_src2<=ack_src1;
            src_up<=1; dst_up_src1<=dst_up; dst_up_src2<=dst_up_src1;
            if(src_valid && dst_up_src2 && req_toggle==ack_src2) begin
                src_hold<=src_data;
                req_toggle<=~req_toggle;
            end
        end
    end

    always @(posedge dst_clk or negedge dst_rst_n) begin
        if(!dst_rst_n) begin
            req_dst1<=0; req_dst2<=0; src_up_dst1<=0; src_up_dst2<=0;
            ack_toggle<=0; dst_data<=0; dst_pending<=0;dst_up<=0;
        end else begin
            req_dst1<=req_toggle; req_dst2<=req_dst1;
            dst_up<=1; src_up_dst1<=src_up; src_up_dst2<=src_up_dst1;
            if(src_up_dst2) begin
                if(!dst_pending && req_dst2!=ack_toggle) begin
                    dst_data<=src_hold;
                    dst_pending<=1;
                end else if(dst_pending && dst_ready) begin
                    ack_toggle<=req_dst2;
                    dst_pending<=0;
                end
            end
        end
    end
endmodule
