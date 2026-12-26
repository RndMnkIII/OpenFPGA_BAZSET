// Optional, passive board diagnostic aperture. The external decoded host mux
// MUST route this aperture exclusively and return bus_rdata before the read
// strobe. Do not forward selected accesses to the boot/pilot decoder.
// No output from this module is intended to change reset/boot/controller/AV.
// Bit indexes are fixed ABI, see docs/BOARD_STATUS_REGS.md.
// Bridge fault pulse inputs are synchronous; auxiliary faults must be stable
// sticky levels (not narrow pulses, not atomic multi-bit fault codes).
module bf_board_status_regs #(
    parameter [31:0] BASE=32'h00f12000,
    parameter bit POWER_ON_ENABLE=1
)(
    input wire clk,rst,bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output wire bus_selected,
    output reg [31:0] bus_rdata,
    input wire [11:0] bridge_faults,
    input wire [3:0] aux_faults_async,
    input wire [11:0] bridge_state,
    input wire [3:0] aux_state_async,
    output reg enabled,
    output reg [15:0] fault_seen,
    output reg write_rejected
);
    initial if(BASE[3:0]!=0 || BASE[31:24]==8'hf8)
        $fatal(1,"Invalid board status register window");
    // Independent Boolean states, NOT an atomic bus transfer. Each bit
    // passes two stages; the source guarantees sticky fault retention.
    (* async_reg = "true" *) reg [3:0] fault_s1,fault_s2,state_s1,state_s2;
    wire [15:0] live_faults={fault_s2,bridge_faults};
    wire [15:0] live_state={state_s2,bridge_state};
    assign bus_selected=bus_addr[31:4]==BASE[31:4] && bus_addr[1:0]==0;
    wire selected_write=bus_write && bus_selected;
    wire valid_clear=selected_write && bus_addr==BASE+4 && bus_wdata==1;
    always @(posedge clk) begin
        if(rst) begin
            fault_s1<=0;fault_s2<=0;state_s1<=0;state_s2<=0;
            enabled<=POWER_ON_ENABLE;fault_seen<=0;write_rejected<=0;
        end else begin
            fault_s1<=aux_faults_async;fault_s2<=fault_s1;
            state_s1<=aux_state_async;state_s2<=state_s1;
            // Clear suppresses capture only on this edge. A currently
            // asserted fault will reappear on the next enabled edge.
            if(valid_clear)begin fault_seen<=0;write_rejected<=0;end
            else if(enabled) fault_seen<=fault_seen|live_faults;
            if(selected_write) begin
                case(bus_addr)
                    BASE: if(bus_wdata<=1) enabled<=bus_wdata[0];
                          else write_rejected<=1;
                    BASE+4: if(bus_wdata!=0 && bus_wdata!=1)write_rejected<=1;
                    default:write_rejected<=1;
                endcase
            end
        end
    end
    always @* begin
        bus_rdata=0;
        if(!rst) case(bus_addr)
            BASE: bus_rdata={30'b0,write_rejected,enabled};
            BASE+4: bus_rdata={16'b0,fault_seen};
            BASE+8: bus_rdata={live_state,live_faults};
            BASE+12:bus_rdata=32'h42465301; // BFS ABI v1
            default:begin end
        endcase
    end
endmodule
