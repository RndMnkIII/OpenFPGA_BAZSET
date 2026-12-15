// Generic blank-time lookahead scheduler for two scanline buffers. No game data.
// Logical visible lines 8..247. Prepare frame before line 8 with sufficient
// time to finish first row, then line_begin before the first pixel request.
// Missing or late rows are never reused; underflow causes black/gated output.
module mug_line_scheduler_abort #(
    parameter logic [8:0] FIRST_LINE = 9'd8,
    parameter logic [8:0] LAST_LINE = 9'd247
)(
    input logic clk,rst,
    input logic prepare_frame,
    input logic line_begin,
    input logic [8:0] active_y,

    output logic render_start,
    output logic [8:0] render_y,
    output logic render_bank,
    input logic render_busy,
    input logic render_done,render_aborted,
    input logic [8:0] completed_y,
    input logic completed_bank,

    input logic pixel_request,
    input logic [8:0] pixel_x,
    output logic render_read_en,
    output logic render_read_bank,
    output logic [8:0] render_read_x,
    output logic display_valid,
    output logic underflow,
    output logic [31:0] underflow_count,
    output logic protocol_error
);
    // Two existing banks, no extra pixels or frame RAM. Once the final
    // visible pixel is accepted, its display bank is free on the next edge.
    // Use otherwise idle horizontal blank time to start the following row.
    logic next_valid, inflight, stale, inflight_bank;
    logic [8:0] next_y,inflight_y;
    logic [1:0] ready;
    logic [8:0] ready_y0,ready_y1;
    logic display_bank,display_busy;
    logic free0,free1,complete_match,complete_current,has0,has1,line_visible;
    always_comb begin
        free0=!ready[0]&&!(display_busy&&!display_bank);
        free1=!ready[1]&&!(display_busy&&display_bank);
        render_start=next_valid&&!inflight&&!render_busy&&(free0||free1)&&!prepare_frame&&!line_begin&&!rst;
        render_y=next_y;
        render_bank=!free0;
        complete_match=render_done&&inflight&&completed_y==inflight_y&&completed_bank==inflight_bank;
        complete_current=complete_match&&!stale&&!render_aborted;
        has0=(ready[0]&&ready_y0==active_y)||(complete_current&&!completed_bank&&completed_y==active_y);
        has1=(ready[1]&&ready_y1==active_y)||(complete_current&&completed_bank&&completed_y==active_y);
        line_visible=(active_y>=FIRST_LINE)&&(active_y<=LAST_LINE);
        render_read_bank=display_bank;render_read_x=pixel_x;
        render_read_en=!rst&&!prepare_frame&&!line_begin&&pixel_request&&display_valid&&display_busy&&pixel_x<320;
    end
    always_ff @(posedge clk)begin
        if(rst)begin
            next_valid<=0;next_y<=0;inflight<=0;stale<=0;inflight_y<=0;inflight_bank<=0;
            ready<=0;ready_y0<=0;ready_y1<=0;display_bank<=0;display_busy<=0;display_valid<=0;
            underflow<=0;underflow_count<=0;protocol_error<=0;
        end else begin
            underflow<=0;
            if(render_read_en&&pixel_x==319)display_busy<=0;
            if(render_done)begin
                if(!complete_match)protocol_error<=1;
                inflight<=0;
                if(complete_current)begin
                    ready[completed_bank]<=1;
                    if(completed_bank)ready_y1<=completed_y;else ready_y0<=completed_y;
                end
            end
            if(render_start)begin
                inflight<=1;stale<=0;inflight_y<=next_y;inflight_bank<=render_bank;
                if(next_y==LAST_LINE)next_valid<=0;else next_y<=next_y+1'b1;
            end
            if(prepare_frame)begin
                if(inflight&&!render_done)stale<=1;
                ready<=0;display_busy<=0;display_valid<=0;
                next_valid<=1;next_y<=FIRST_LINE;
            end else if(line_begin)begin
                // Keep an already-completed future row. Drop only consumed
                // or expired tags; missed rows are never silently reused.
                if(ready[0]&&ready_y0<=active_y)ready[0]<=0;
                if(ready[1]&&ready_y1<=active_y)ready[1]<=0;
                if(complete_current&&completed_y<=active_y)ready[completed_bank]<=0;
                if(inflight&&!render_done&&inflight_y<=active_y)stale<=1;
                display_valid<=line_visible&&(has0||has1);
                display_busy<=line_visible&&(has0||has1);
                if(has0)display_bank<=0;else if(has1)display_bank<=1;
                if(has0&&has1)protocol_error<=1;
                if(line_visible&&!(has0||has1))begin
                    underflow<=1;if(underflow_count!=32'hffffffff)underflow_count<=underflow_count+1'b1;
                end
                // If the render pointer never reached the expired row,
                // skip it; keep a legitimate next/future row intact.
                if(line_visible&&next_valid&&next_y<=active_y)begin
                    if(active_y==LAST_LINE)next_valid<=0;else next_y<=active_y+1'b1;
                end
            end
        end
    end
endmodule
