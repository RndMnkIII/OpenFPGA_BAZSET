// Isolated P002 experiment, not integrated. GPL-3.0-or-later.
// Logical 2 banks * 1024 4-word records, preserving all three read lanes.
// Lane 3 is never requested by the unchanged CPS3 rbwalk reader.
module p002_graphics_snapshot_compact #(parameter PACK_XY=0) (
    input wire clk,
    input wire we,
    input wire [12:0] waddr,
    input wire [31:0] wdata,
    input wire [12:0] raddr,
    output reg [31:0] q
);
    (* ramstyle = "no_rw_check" *) reg [30:0] lane0 [0:2047];
    localparam XYW=PACK_XY ? 20 : 32;
    (* ramstyle = "no_rw_check" *) reg [XYW-1:0] lane1 [0:2047];
    (* ramstyle = "no_rw_check" *) reg [20:0] lane2 [0:2047];
    reg [30:0] q0;
    reg [20:0] q2;
    reg [XYW-1:0] q1;
    reg [1:0] select_q;
    always @(posedge clk) begin
        if(we && waddr[1:0]==2'd0) lane0[waddr[12:2]] <= {wdata[31:16],wdata[14:0]};
        if(we && waddr[1:0]==2'd1) lane1[waddr[12:2]] <= PACK_XY ? XYW'({wdata[25:16],wdata[9:0]}) : XYW'(wdata);
        if(we && waddr[1:0]==2'd2) lane2[waddr[12:2]] <= {wdata[30:16],wdata[5:0]};
        q0 <= lane0[raddr[12:2]];
        q1 <= lane1[raddr[12:2]];
        q2 <= lane2[raddr[12:2]];
        select_q <= raddr[1:0];
    end
    always @* begin
        case(select_q)
            2'd0: q={q0[30:15],1'b0,q0[14:0]};
            2'd1: q=PACK_XY ? {6'd0,q1[19:10],6'd0,q1[9:0]} : 32'(q1);
            2'd2: q={1'b0,q2[20:6],10'b0,q2[5:0]};
            default: q=32'h0; // Out-of-contract lane.
        endcase
    end
endmodule
