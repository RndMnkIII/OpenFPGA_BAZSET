// Ordered sprite-line subsystem, integrating record-wide prefilter,
// row graphics fetch and transparent painter. No duplicated line RAM.
// All clocks/interfaces synchronous to clk. The caller owns line banks.
module mug_sprite_line #(
    parameter integer RECORDS=1024,
    parameter integer VISIBLE_W=320,
    parameter bit PROFILE=1'b0
)(
    input logic clk,
    input logic reset,
    input logic line_start,
    input logic line_cancel,
    input logic [8:0] line_y,
    input logic line_bank,
    output logic line_ready,
    output logic busy,
    output logic line_done,
    output logic line_aborted,
    output logic [8:0] done_y,
    output logic done_bank,

    // One-cycle synchronous, record-wide descriptor read port.
    // Data holds when desc_req=0, word i at bits16*i+:16.
    output wire desc_req,
    output wire [9:0] desc_record,
    input logic [127:0] desc_rdata,

    // 16-bit sprite graphics byte address, region-relative, even-aligned.
    output wire rom_req,
    output wire [21:0] rom_addr,
    input logic rom_ack,
    input logic [15:0] rom_rdata,

    // Merge into the already composed background line bank. The sink
    // writes only on valid && ready; later records overwrite earlier ones.
    output wire write_valid,
    input logic write_ready,
    output wire [8:0] write_x,
    output wire [9:0] write_palette,
    output wire [9:0] write_index,
    output logic write_bank,

    // Disabled by default; counts last/in-progress accepted line only.
    output wire [31:0] profile_cycles,
    output wire [31:0] profile_records,
    output wire [31:0] profile_candidates,
    output wire [31:0] profile_candidate_stalls,
    output wire [31:0] profile_rom_words,
    output wire [31:0] profile_writes,
    output wire [31:0] profile_write_stalls
);
    logic active,scan_completed_q,failed_q;
    logic [8:0] latched_y;
    logic latched_bank;
    wire scan_busy,scan_done,scan_aborted;
    wire row_busy,row_done,row_aborted;
    wire candidate_valid,candidate_ready,candidate_flipx;
    wire [9:0] candidate_index;
    wire signed [9:0] candidate_x;
    wire [3:0] candidate_row,candidate_color,gfx_row;
    wire [15:0] candidate_code,gfx_code;
    wire gfx_req,gfx_ready,gfx_rsp_valid;
    wire [63:0] gfx_pixels;
    wire start_scan=line_start&&line_ready;
    wire cancel_children=active&&(line_cancel||failed_q);
    wire failed_now=failed_q||line_cancel||scan_aborted||row_aborted;
    wire scan_complete_now=scan_completed_q||scan_done;

    assign line_ready=!active&&!scan_busy&&!row_busy&&!candidate_valid&&!reset&&!line_cancel;
    assign busy=active||scan_busy||row_busy||candidate_valid;
    assign write_bank=latched_bank;

    wire scan_candidate_valid,scan_candidate_ready,scan_candidate_flipx;
    wire [9:0] scan_candidate_index;
    wire signed [9:0] scan_candidate_x;
    wire [3:0] scan_candidate_row,scan_candidate_color;
    wire [15:0] scan_candidate_code;
    wire [44:0] queue_data;
    assign {candidate_index,candidate_x,candidate_row,candidate_code,candidate_color,candidate_flipx}=queue_data;
    B54_elastic_fifo #(.WIDTH(45),.DEPTH(4)) candidate_queue(
      .clk(clk),.rst(reset),.flush(cancel_children),
      .in_valid(scan_candidate_valid),.in_ready(scan_candidate_ready),
      .in_data({scan_candidate_index,scan_candidate_x,scan_candidate_row,scan_candidate_code,scan_candidate_color,scan_candidate_flipx}),
      .out_valid(candidate_valid),.out_ready(candidate_ready),.out_data(queue_data)
    );
    mug_sprite_scan_wide #(.RECORDS(RECORDS),.VISIBLE_W(VISIBLE_W)) scan(
        .clk(clk),.reset(reset),.start(start_scan),.line_cancel(cancel_children),.line_y(line_y),
        .busy(scan_busy),.done(scan_done),.aborted(scan_aborted),
        .ram_req(desc_req),.ram_record(desc_record),.ram_rdata(desc_rdata),
        .candidate_valid(scan_candidate_valid),.candidate_ready(scan_candidate_ready),
        .candidate_index(scan_candidate_index),.candidate_x(scan_candidate_x),
        .candidate_row(scan_candidate_row),.candidate_code(scan_candidate_code),
        .candidate_color(scan_candidate_color),.candidate_flipx(scan_candidate_flipx)
    );
    mug_sprite_row #(.VISIBLE_W(VISIBLE_W)) painter(
        .clk(clk),.reset(reset),.line_cancel(cancel_children),.busy(row_busy),
        .candidate_done(row_done),.aborted(row_aborted),
        .candidate_valid(candidate_valid),.candidate_ready(candidate_ready),
        .candidate_index(candidate_index),.candidate_x(candidate_x),
        .candidate_row(candidate_row),.candidate_code(candidate_code),
        .candidate_color(candidate_color),.candidate_flipx(candidate_flipx),
        .gfx_req(gfx_req),.gfx_ready(gfx_ready),.gfx_code(gfx_code),
        .gfx_row(gfx_row),.gfx_rsp_valid(gfx_rsp_valid),.gfx_pixels(gfx_pixels),
        .write_valid(write_valid),.write_ready(write_ready),.write_x(write_x),
        .write_palette(write_palette),.write_index(write_index)
    );
    wire d_gfx_req,d_gfx_ready,d_gfx_rsp;
    wire [19:0] d_gfx_tag;
    wire [63:0] d_gfx_data;
    b23_immutable_row_cache #(.TAG_W(20)) row_cache(
        .clk(clk),.rst(reset),.flush(1'b0),
        .u_req_valid(gfx_req),.u_req_tag({gfx_code,gfx_row}),.u_req_ready(gfx_ready),
        .u_rsp_valid(gfx_rsp_valid),.u_rsp_data(gfx_pixels),.u_rsp_ready(1'b1),
        .d_req_valid(d_gfx_req),.d_req_tag(d_gfx_tag),.d_req_ready(d_gfx_ready),
        .d_rsp_valid(d_gfx_rsp),.d_rsp_data(d_gfx_data),.d_rsp_ready());
    mug_sprite_fetch fetch(
        .clk(clk),.rst(reset),.gfx_req(d_gfx_req),.gfx_ready(d_gfx_ready),
        .gfx_code(d_gfx_tag[19:4]),.gfx_row(d_gfx_tag[3:0]),.gfx_rsp_valid(d_gfx_rsp),.gfx_pixels(d_gfx_data),
        .rom_req(rom_req),.rom_addr(rom_addr),.rom_ack(rom_ack),.rom_rdata(rom_rdata)
    );

    always_ff @(posedge clk) begin
        if(reset) begin
            active<=1'b0;scan_completed_q<=1'b0;failed_q<=1'b0;
            latched_y<='0;latched_bank<=1'b0;
            line_done<=1'b0;line_aborted<=1'b0;done_y<='0;done_bank<=1'b0;
        end else begin
            line_done<=1'b0;line_aborted<=1'b0;
            if(start_scan) begin
                active<=1'b1;
                scan_completed_q<=1'b0;failed_q<=1'b0;
                latched_y<=line_y;latched_bank<=line_bank;
            end else if(active) begin
                if(scan_done) scan_completed_q<=1'b1;
                if(failed_now) failed_q<=1'b1;
                // The final scan record may have just handed off a candidate.
                // Wait for the painter (and therefore any accepted fetch)
                // to become idle before exposing a complete or cancelled bank.
                if(!scan_busy&&!row_busy&&!candidate_valid&&(scan_complete_now||failed_now)) begin
                    active<=1'b0;line_done<=1'b1;line_aborted<=failed_now;
                    done_y<=latched_y;done_bank<=latched_bank;
                end
            end
        end
    end

    generate if(PROFILE) begin: counters
        logic [31:0] cyc,records,accepted,blocked,words,writes,write_blocked;
        always_ff @(posedge clk) begin
            if(reset||start_scan) begin
                cyc<=0;records<=start_scan&&desc_req?32'd1:32'd0;
                accepted<=0;blocked<=0;words<=0;writes<=0;write_blocked<=0;
            end else if(active) begin
                cyc<=cyc+32'd1;
                if(desc_req) records<=records+32'd1;
                if(candidate_valid&&candidate_ready) accepted<=accepted+32'd1;
                if(candidate_valid&&!candidate_ready) blocked<=blocked+32'd1;
                if(rom_req&&rom_ack) words<=words+32'd1;
                if(write_valid&&write_ready) writes<=writes+32'd1;
                if(write_valid&&!write_ready) write_blocked<=write_blocked+32'd1;
            end
        end
        assign profile_cycles=cyc;
        assign profile_records=records;
        assign profile_candidates=accepted;
        assign profile_candidate_stalls=blocked;
        assign profile_rom_words=words;
        assign profile_writes=writes;
        assign profile_write_stalls=write_blocked;
    end else begin: no_counters
        assign profile_cycles=32'd0;
        assign profile_records=32'd0;
        assign profile_candidates=32'd0;
        assign profile_candidate_stalls=32'd0;
        assign profile_rom_words=32'd0;
        assign profile_writes=32'd0;
        assign profile_write_stalls=32'd0;
    end endgenerate
endmodule
