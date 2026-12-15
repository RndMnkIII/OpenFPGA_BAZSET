// On-chip sprite evidence page.  This module is deliberately observational:
// it never gates a renderer request, cache response, or video timing signal.
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off WIDTHTRUNC */
module sprite_diag(
    input clk, input reset,
    input [1:0] page,
    input arm, input capture, input clear, input memcheck,
    input [8:0] hpos, input [8:0] vpos,
    input req_event, input hit_event, input miss_event,
    input resp_event, input publish_event,
    input [23:1] event_addr, input [63:0] event_data,
    input row_event, input [63:0] row_words, input [15:0] row_meta,
    input commit_event, input [8:0] commit_x, input [3:0] commit_pen,
    input [15:0] build_id,
    output reg overlay_on, output reg [23:0] overlay_rgb
);
    reg armed, frozen, memcheck_seen;
    reg arm_d, capture_d, clear_d, memcheck_d, page_d;
    reg [31:0] reqs, hits, misses, responses, publishes, rows, commits;
    reg [23:1] snap_addr;
    reg [63:0] snap_data;
    reg [31:0] snap_id;
    reg [15:0] snap_meta;
    reg [8:0] snap_commit_x;
    reg [3:0] snap_commit_pen;
    reg [23:1] live_addr;
    reg [63:0] live_data;
    reg [31:0] live_id;
    reg [15:0] live_meta;
    reg [8:0] live_commit_x;
    reg [3:0] live_commit_pen;
    reg [7:0] snap_reason;
    reg [7:0] trace_wr, trace_count;
    // Compact trace: event bitmap, low address and low data are enough to
    // identify the transaction; the full row is retained in snap_data.
    reg [15:0] trace [0:127];
    integer i;

    function automatic [3:0] glyph_row(input [3:0] n, input [2:0] y);
        begin case(n)
            4'h0: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b1010;2:glyph_row=4'b1010;3:glyph_row=4'b1010;default:glyph_row=4'b1110; endcase
            4'h1: case(y) 0:glyph_row=4'b0100;1:glyph_row=4'b1100;2:glyph_row=4'b0100;3:glyph_row=4'b0100;default:glyph_row=4'b1110; endcase
            4'h2: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b0010;2:glyph_row=4'b1110;3:glyph_row=4'b1000;default:glyph_row=4'b1110; endcase
            4'h3: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b0010;2:glyph_row=4'b0110;3:glyph_row=4'b0010;default:glyph_row=4'b1110; endcase
            4'h4: case(y) 0:glyph_row=4'b1010;1:glyph_row=4'b1010;2:glyph_row=4'b1110;3:glyph_row=4'b0010;default:glyph_row=4'b0010; endcase
            4'h5: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b1000;2:glyph_row=4'b1110;3:glyph_row=4'b0010;default:glyph_row=4'b1110; endcase
            4'h6: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b1000;2:glyph_row=4'b1110;3:glyph_row=4'b1010;default:glyph_row=4'b1110; endcase
            4'h7: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b0010;2:glyph_row=4'b0010;3:glyph_row=4'b0010;default:glyph_row=4'b0010; endcase
            4'h8: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b1010;2:glyph_row=4'b1110;3:glyph_row=4'b1010;default:glyph_row=4'b1110; endcase
            4'h9: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b1010;2:glyph_row=4'b1110;3:glyph_row=4'b0010;default:glyph_row=4'b1110; endcase
            4'ha: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b1010;2:glyph_row=4'b1110;3:glyph_row=4'b1010;default:glyph_row=4'b1010; endcase
            4'hb: case(y) 0:glyph_row=4'b1100;1:glyph_row=4'b1010;2:glyph_row=4'b1100;3:glyph_row=4'b1010;default:glyph_row=4'b1100; endcase
            4'hc: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b1000;2:glyph_row=4'b1000;3:glyph_row=4'b1000;default:glyph_row=4'b1110; endcase
            4'hd: case(y) 0:glyph_row=4'b1100;1:glyph_row=4'b1010;2:glyph_row=4'b1010;3:glyph_row=4'b1010;default:glyph_row=4'b1100; endcase
            4'he: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b1000;2:glyph_row=4'b1110;3:glyph_row=4'b1000;default:glyph_row=4'b1110; endcase
            default: case(y) 0:glyph_row=4'b1110;1:glyph_row=4'b1000;2:glyph_row=4'b1110;3:glyph_row=4'b1000;default:glyph_row=4'b1000; endcase
        endcase end
    endfunction

    function automatic [3:0] shown_nibble(input [31:0] value, input [2:0] pos);
        begin case(pos)
            0: shown_nibble=value[31:28]; 1: shown_nibble=value[27:24];
            2: shown_nibble=value[23:20]; 3: shown_nibble=value[19:16];
            4: shown_nibble=value[15:12]; 5: shown_nibble=value[11:8];
            6: shown_nibble=value[7:4]; default: shown_nibble=value[3:0];
        endcase end
    endfunction

    reg [3:0] seg;
    reg [3:0] nib;
    reg [31:0] display_value;
    reg [7:0] trace_view;
    integer col, row;
    always @* begin
        overlay_on=0; overlay_rgb=24'h000000; display_value=32'd0; trace_view=8'd0;
        if(page!=0 && hpos<9'd320 && vpos<9'd96) begin
            overlay_on=1; overlay_rgb=24'h101020;
            // Summary: eight stable, complete fields. Values are frozen after capture.
            row = vpos[7:3]; col = hpos[8:2];
            if(hpos[1:0]!=2'b11 && col<8 && row<8) begin
                case(row)
                  0: display_value={16'h0000,build_id};
                  1: display_value={armed,frozen,memcheck_seen,snap_reason,5'd0};
                  2: display_value=frozen ? snap_id : live_id;
                  3: display_value=frozen ? {8'h00,snap_addr[23:1]} : {8'h00,live_addr[23:1]};
                  4: display_value=frozen ? snap_data[63:32] : live_data[63:32];
                  5: display_value=frozen ? snap_data[31:0] : live_data[31:0];
                  6: display_value={rows[15:0],commits[15:0]};
                  default: display_value={reqs[15:0],trace_count[7:0],8'h00};
                endcase
                nib=shown_nibble(display_value,col[2:0]);
                seg=glyph_row(nib,vpos[2:0]-1'b1);
                if(vpos[2:0]>=1 && vpos[2:0]<=5 && seg[3-hpos[1:0]] && hpos[1:0]!=2'b11)
                    overlay_rgb=24'h40ff40;
            end
            // Row page: metadata, full address and the complete four-word row.
            if(page==2 && vpos<9'd64) begin
                row=vpos[7:3];
                case(row)
                  0: display_value=snap_id;
                  1: display_value={8'h00,snap_addr[23:1]};
                  2: display_value={16'h0000,snap_meta};
                  3: display_value=snap_data[63:32];
                  4: display_value=snap_data[31:0];
                  5: display_value={19'd0,snap_commit_x,snap_commit_pen};
                  default: display_value={responses[15:0],publishes[15:0]};
                endcase
                col=hpos[8:2];
                if(col<8 && hpos[1:0]!=2'b11) begin
                    nib=shown_nibble(display_value,col[2:0]); seg=glyph_row(nib,vpos[2:0]-1'b1);
                    if(vpos[2:0]>=1 && vpos[2:0]<=5 && seg[3-hpos[1:0]]) overlay_rgb=24'hffff40;
                end
            end
            // Trace page: eight newest compact event records, oldest first.
            if(page==3 && vpos<9'd64) begin
                row=vpos[7:3]; display_value={16'h0000,trace[row[6:0]]};
                col=hpos[8:2];
                if(col<8 && hpos[1:0]!=2'b11) begin
                    nib=shown_nibble(display_value,col[2:0]); seg=glyph_row(nib,vpos[2:0]-1'b1);
                    if(vpos[2:0]>=1 && vpos[2:0]<=5 && seg[3-hpos[1:0]]) overlay_rgb=24'h40c0ff;
                end
            end
        end
    end

    always @(posedge clk) begin
        if(reset) begin
            armed<=0; frozen<=0; memcheck_seen<=0; reqs<=0; hits<=0; misses<=0;
            responses<=0; publishes<=0; rows<=0; commits<=0; snap_addr<=0; snap_data<=0; snap_id<=0;
            live_addr<=0; live_data<=0; live_id<=0; snap_reason<=0;
            snap_meta<=0; snap_commit_x<=0; snap_commit_pen<=0;
            live_meta<=0; live_commit_x<=0; live_commit_pen<=0;
            arm_d<=0; capture_d<=0; clear_d<=0; memcheck_d<=0; page_d<=0;
            trace_wr<=0; trace_count<=0;
            for(i=0;i<128;i=i+1) trace[i]<=0;
        end else begin
            arm_d<=arm; capture_d<=capture; clear_d<=clear; memcheck_d<=memcheck; page_d<=page;
            if(arm && !arm_d) begin armed<=1; frozen<=0; trace_wr<=0; trace_count<=0; end
            if(clear && !clear_d) begin frozen<=0; memcheck_seen<=0; reqs<=0; hits<=0; misses<=0; responses<=0; publishes<=0; rows<=0; commits<=0; trace_count<=0; end
            if(memcheck && !memcheck_d) memcheck_seen<=1;
            if(req_event) begin reqs<=reqs+1'b1; live_addr<=event_addr; live_data<=event_data; live_id<=live_id+1'b1; end
            if(hit_event) hits<=hits+1'b1;
            if(miss_event) misses<=misses+1'b1;
            if(resp_event) begin responses<=responses+1'b1; live_addr<=event_addr; live_data<=event_data; live_id<=live_id+1'b1; end
            if(publish_event) publishes<=publishes+1'b1;
            if(row_event) begin rows<=rows+1'b1; live_addr<=event_addr; live_data<=row_words; live_meta<=row_meta; live_id<=live_id+1'b1; end
            if(commit_event) begin commits<=commits+1'b1; live_commit_x<=commit_x; live_commit_pen<=commit_pen; end
            // One trace record per clock; event bits preserve simultaneous events.
            if(req_event || hit_event || miss_event || resp_event || publish_event) begin
                trace[trace_wr[6:0]]<={{req_event,hit_event,miss_event,resp_event,publish_event},event_addr[8:1]};
                trace_wr<=trace_wr+1'b1; if(trace_count!=8'hff) trace_count<=trace_count+1'b1;
            end
            if(armed && capture && !capture_d) begin
                frozen<=1; snap_addr<=live_addr; snap_data<=live_data; snap_id<=live_id; snap_meta<=live_meta; snap_commit_x<=live_commit_x; snap_commit_pen<=live_commit_pen; snap_reason<=8'h01;
            end else if(page!=0 && page_d==0 && !frozen && live_id!=0) begin
                frozen<=1; snap_addr<=live_addr; snap_data<=live_data; snap_id<=live_id; snap_meta<=live_meta; snap_commit_x<=live_commit_x; snap_commit_pen<=live_commit_pen; snap_reason<=8'h02;
            end
        end
    end
endmodule
/* verilator lint_on WIDTHTRUNC */
/* verilator lint_on WIDTHEXPAND */
