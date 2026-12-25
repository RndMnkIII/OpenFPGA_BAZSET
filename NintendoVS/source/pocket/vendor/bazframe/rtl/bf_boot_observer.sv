// Optional passive boot observer. No feedback to boot/reset or memory control.
// All inputs must be synchronous to clk. rst is platform reset, never game reset.
// Only the first sampled fault is frozen; live observations may continue.
module bf_boot_observer #(
    parameter integer COUNT_W=32
)(
    input wire clk,rst,enable,clear,
    input wire memory_initialized,image_busy,image_ready,host_complete,initial_ready,game_rst_n,
    input wire write_accepted,
    input wire [31:0] bytes_written,
    input wire [2:0] image_error,
    input wire load_timeout,boot_fault,host_protocol_error,target_protocol_error,
    output reg [10:0] events_seen,
    output reg [COUNT_W-1:0] active_cycles,
    output wire cycle_saturated,
    output reg fault_valid,
    output reg [4:0] first_fault_flags,
    output reg [2:0] first_image_error,
    output reg [5:0] first_fault_levels,
    output reg [10:0] first_fault_events,
    output reg [31:0] first_fault_bytes,
    output reg [COUNT_W-1:0] first_fault_cycle,
    output reg first_fault_cycle_saturated
);
    wire [5:0] levels={game_rst_n,initial_ready,host_complete,image_ready,image_busy,memory_initialized};
    wire [4:0] faults={target_protocol_error,host_protocol_error,boot_fault,load_timeout,image_error!=0};
    // Track falling edges only across consecutive ENABLED samples. A disabled
    // interval must not be misrepresented as a precisely observed transition.
    reg sampled;
    reg last_memory,last_busy,last_running;
    wire [10:0] observed={sampled && last_busy && !image_busy,(|faults),write_accepted,
                         sampled && last_running && !game_rst_n,
                         sampled && last_memory && !memory_initialized,levels};
    wire [10:0] seen_next=events_seen|observed;
    assign cycle_saturated=&active_cycles;
    initial begin
        if(COUNT_W<1 || COUNT_W>64) $fatal(1,"invalid boot observer counter width");
    end
    always @(posedge clk) begin
        if(rst || clear) begin
            events_seen<=0;active_cycles<=0;sampled<=0;
            last_memory<=0;last_busy<=0;last_running<=0;
            fault_valid<=0;first_fault_flags<=0;first_image_error<=0;
            first_fault_levels<=0;first_fault_events<=0;first_fault_bytes<=0;
            first_fault_cycle<=0;first_fault_cycle_saturated<=0;
        end else if(enable) begin
            sampled<=1;last_memory<=memory_initialized;last_busy<=image_busy;last_running<=game_rst_n;
            events_seen<=seen_next;
            if(!cycle_saturated) active_cycles<=active_cycles+1'b1;
            if(!fault_valid && (|faults)) begin
                fault_valid<=1;first_fault_flags<=faults;first_image_error<=image_error;
                first_fault_levels<=levels;first_fault_events<=seen_next;
                first_fault_bytes<=bytes_written;first_fault_cycle<=active_cycles;
                first_fault_cycle_saturated<=cycle_saturated;
            end
        end else sampled<=0;
    end
endmodule
