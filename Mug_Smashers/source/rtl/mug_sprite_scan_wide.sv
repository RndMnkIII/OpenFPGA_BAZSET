// Sprite prefilter for a synchronous record-wide RAM port.
// Exactly the same candidate interface/record order as mug_sprite_scan,
// replacing the serial word port with a 128-bit, eight-word descriptor port.
// Data returns one clock after accepted ram_req and holds when ram_req=0.
module mug_sprite_scan_wide #(
    parameter integer RECORDS = 1024,
    parameter integer VISIBLE_W = 320,
    parameter integer X_OFFSET = 28,
    parameter integer Y_OFFSET = 16
)(
    input  logic clk,
    input  logic reset,
    input  logic start,
    input  logic line_cancel,
    input  logic [8:0] line_y,
    output logic busy,
    output logic done,
    output logic aborted,
    output logic ram_req,
    output logic [9:0] ram_record,
    input  logic [127:0] ram_rdata,
    output logic candidate_valid,
    input  logic candidate_ready,
    output logic [9:0] candidate_index,
    output logic signed [9:0] candidate_x,
    output logic [3:0] candidate_row,
    output logic [15:0] candidate_code,
    output logic [3:0] candidate_color,
    output logic candidate_flipx
);
    localparam logic [9:0] LAST_RECORD=RECORDS-1;
    localparam logic [9:0] Y_BIAS=Y_OFFSET;
    localparam logic [9:0] X_BIAS=X_OFFSET;
    localparam logic [9:0] X_MIN_RAW=(X_OFFSET>=15)?X_OFFSET-15:0;
    localparam logic [9:0] X_MAX_RAW=X_OFFSET+VISIBLE_W-1;

    logic [9:0] rec_idx;
    logic [8:0] scan_y;
    wire [7:0] lo_x=ram_rdata[0+:8];
    wire [7:0] attr=ram_rdata[16+:8];
    wire [7:0] code_hi=ram_rdata[32+:8];
    wire [7:0] code_lo=ram_rdata[48+:8];
    wire [7:0] lo_y=ram_rdata[64+:8];
    wire [9:0] row_delta={1'b0,scan_y}+Y_BIAS-{1'b0,attr[4],lo_y};
    wire [9:0] raw_x={1'b0,attr[5],lo_x};
    wire record_matches=(row_delta<=10'd15)&&(raw_x>=X_MIN_RAW)&&(raw_x<=X_MAX_RAW);
    wire advance=(!record_matches)||candidate_ready;
    wire last=(rec_idx==LAST_RECORD);

    assign candidate_valid=busy && record_matches && !line_cancel && !reset;
    assign candidate_index=rec_idx;
    assign candidate_x=$signed(raw_x-X_BIAS);
    assign candidate_row=row_delta[3:0];
    assign candidate_code={code_hi,code_lo};
    assign candidate_color=attr[3:0];
    assign candidate_flipx=attr[7];

    // Consume/reject record N while issuing N+1. A stalled candidate
    // suppresses the scan RAM request and holds rec_idx, preserving its data.
    // Cancel/reset suppress both the RAM request and unaccepted candidate.
    always_comb begin
        ram_req=1'b0;
        ram_record=10'd0;
        if(!reset && !line_cancel) begin
            if(!busy && start) begin
                ram_req=1'b1;
                ram_record=10'd0;
            end else if(busy && advance && !last) begin
                ram_req=1'b1;
                ram_record=rec_idx+10'd1;
            end
        end
    end

    always_ff @(posedge clk) begin
        if(reset) begin
            busy<=1'b0;
            done<=1'b0;
            aborted<=1'b0;
            rec_idx<=10'd0;
            scan_y<=9'd0;
        end else begin
            done<=1'b0;
            aborted<=1'b0;
            if(line_cancel && busy) begin
                busy<=1'b0;
                done<=1'b1;
                aborted<=1'b1;
            end else if(!busy) begin
                if(start && !line_cancel) begin
                    busy<=1'b1;
                    rec_idx<=10'd0;
                    scan_y<=line_y;
                end
            end else if(advance) begin
                if(last) begin
                    busy<=1'b0;
                    done<=1'b1;
                end else rec_idx<=rec_idx+10'd1;
            end
        end
    end
endmodule
