// SPDX-License-Identifier: GPL-3.0-or-later
// P005 isolated Pocket host -> system image-word FIFO. No game-specific logic.
// Common cold_reset is a single epoch event; never reset one side alone.
// Source uses valid/ready (holds valid/address/data until accepted). A device
// with non-stallable writes must fault on an unaccepted write before the FIFO.
// The head register is a RAM read port, not additional FIFO capacity.
// host_empty means all accepted words have crossed to the loader, not that
// its native memory writes have retired. Begin/finish CDC lives outside here.
// The dual-port inferred RAM has unreset contents; pointer/valid reset makes
// every stale word inaccessible. Physically constrain Gray pointer bus skew
// and synchronizer placement in the target shell (not tested by RTL sim).
module zt_pocket_async_ingress_p005 #(
    parameter integer ADDR_BITS = 27,
    parameter integer DEPTH_LOG2 = 4
) (
    input  wire cold_reset,
    input  wire clk_host,
    input  wire in_valid,
    output wire in_ready,
    input  wire [ADDR_BITS-1:0] in_addr,
    input  wire [15:0] in_data,
    output wire host_empty,
    output wire host_epoch_up,
    input  wire clk_sys,
    output wire out_valid,
    input  wire out_ready,
    output wire [ADDR_BITS-1:0] out_addr,
    output wire [15:0] out_data,
    output wire sys_epoch_up
);
    localparam integer PTR_BITS = DEPTH_LOG2+1;
    localparam [PTR_BITS-1:0] FULL_MASK = {2'b11,{(DEPTH_LOG2-1){1'b0}}};
    reg [ADDR_BITS+15:0] mem [0:(1<<DEPTH_LOG2)-1];
    (* async_reg = "true" *) reg [1:0] host_release=2'b00, sys_release=2'b00;
    (* async_reg = "true" *) reg [PTR_BITS-1:0] rgray_host_m, rgray_host_s;
    (* async_reg = "true" *) reg [PTR_BITS-1:0] wgray_sys_m, wgray_sys_s;

    reg [PTR_BITS-1:0] wbin, wgray, rbin, rgray;
    reg [ADDR_BITS+15:0] head;
    reg head_valid;
    wire reset_host = !host_release[1];
    wire reset_sys = !sys_release[1];
    wire full = (wgray == (rgray_host_s ^ FULL_MASK));
    assign host_epoch_up = !cold_reset && host_release[1];
    // SYS reset must enter functional data logic only through local release.
    assign sys_epoch_up = sys_release[1];
    assign in_ready = host_epoch_up && !full;
    assign host_empty = host_epoch_up && (wgray == rgray_host_s);
    assign out_valid = sys_epoch_up && head_valid;
    assign {out_addr,out_data} = head;
    wire wr_fire = in_valid && in_ready;
    wire rd_fire = out_valid && out_ready;
    wire [PTR_BITS-1:0] w_next = wbin + {{(PTR_BITS-1){1'b0}},1'b1};
    wire [PTR_BITS-1:0] r_next = rbin + {{(PTR_BITS-1){1'b0}},rd_fire};
    wire [PTR_BITS-1:0] r_gray_next = (r_next>>1)^r_next;
    wire next_available = (r_gray_next != wgray_sys_s);
    wire rd_prefetch = sys_epoch_up && (!head_valid || rd_fire) && next_available;
    // Independent asynchronous assertion, synchronized local deassertion.
    always @(posedge clk_host or posedge cold_reset) begin
        if(cold_reset) host_release <= 2'b00;
        else host_release <= {host_release[0],1'b1};
    end
    always @(posedge clk_sys or posedge cold_reset) begin
        if(cold_reset) sys_release <= 2'b00;
        else sys_release <= {sys_release[0],1'b1};
    end
    always @(posedge clk_host or posedge reset_host) begin
        if(reset_host) begin
            rgray_host_m<=0; rgray_host_s<=0; wbin<=0; wgray<=0;
        end else begin
            rgray_host_m<=rgray;
            rgray_host_s<=rgray_host_m;
            if(wr_fire) begin
                wbin<=w_next;
                wgray<=(w_next>>1)^w_next;
            end
        end
    end
    always @(posedge clk_sys or posedge reset_sys) begin
        if(reset_sys) begin
            wgray_sys_m<=0; wgray_sys_s<=0; rbin<=0; rgray<=0; head_valid<=0;
        end else begin
            wgray_sys_m<=wgray;
            wgray_sys_s<=wgray_sys_m;
            if(rd_fire) begin
                rbin<=r_next; rgray<=r_gray_next;
            end
            if(!head_valid || rd_fire) head_valid<=next_available;
        end
    end
    // Split write/read processes, no array reset, registered output:
    // standard simple dual-port mixed-clock memory inference pattern.
    always @(posedge clk_host)
        if(wr_fire) mem[wbin[DEPTH_LOG2-1:0]] <= {in_addr,in_data};
    always @(posedge clk_sys)
        if(rd_prefetch) head <= mem[r_next[DEPTH_LOG2-1:0]];
`ifndef SYNTHESIS
    initial if(DEPTH_LOG2<1 || DEPTH_LOG2>12 || ADDR_BITS<1)
        $fatal(1,"unsupported ingress FIFO parameter");
`endif
endmodule
