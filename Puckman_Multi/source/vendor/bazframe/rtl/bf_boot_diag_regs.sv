// Optional boot-only diagnostic register endpoint. All bus and observed inputs
// are synchronous to clk. No path from this observer feeds boot, reset or
// memory control. Platform reset, not ordinary game reset, clears evidence.
module bf_boot_diag_regs #(
    parameter [31:0] BASE = 32'h00f11000,
    parameter bit POWER_ON_ENABLE = 1'b1,
    parameter integer COUNT_W = 32
)(
    input wire clk,rst,
    input wire bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output wire bus_selected,
    output reg [31:0] bus_rdata,
    output reg enabled,
    input wire memory_initialized,image_busy,image_ready,host_complete,initial_ready,game_rst_n,
    input wire write_accepted,
    input wire [31:0] bytes_written,
    input wire [2:0] image_error,
    input wire load_timeout,boot_fault,host_protocol_error,target_protocol_error
);
    localparam [31:0] ENABLE=BASE, CLEAR=BASE+32'h04, STATUS=BASE+32'h08,
       EVENTS=BASE+32'h0c, CYCLES=BASE+32'h10, FAULT_BYTES=BASE+32'h14,
       FAULT_CYCLE=BASE+32'h18, ABI=BASE+32'h1c;
    initial begin
        if(BASE[4:0]!=0 || BASE[31:24]==8'hf8)
            $fatal(1,"invalid boot diagnostic register window");
        if(COUNT_W<1 || COUNT_W>32)
            $fatal(1,"invalid boot diagnostic register count width");
    end
    // Only exact, word-aligned addresses decode. Writes in other windows,
    // including unaligned addresses, cannot change this endpoint.
    assign bus_selected=bus_addr[31:5]==BASE[31:5] && bus_addr[1:0]==0;
    wire clear=bus_write && bus_addr==CLEAR && bus_wdata==32'd1;
    reg write_rejected;
    wire [10:0] events_seen,first_fault_events;
    wire [COUNT_W-1:0] active_cycles,first_fault_cycle;
    wire cycle_saturated,fault_valid,first_fault_cycle_saturated;
    wire [4:0] first_fault_flags;
    wire [2:0] first_image_error;
    wire [5:0] first_fault_levels;
    wire [31:0] first_fault_bytes;

    bf_boot_observer #(.COUNT_W(COUNT_W)) observer (
        .clk(clk),.rst(rst),.enable(enabled),.clear(clear),
        .memory_initialized(memory_initialized),.image_busy(image_busy),
        .image_ready(image_ready),.host_complete(host_complete),
        .initial_ready(initial_ready),.game_rst_n(game_rst_n),
        .write_accepted(write_accepted),.bytes_written(bytes_written),
        .image_error(image_error),.load_timeout(load_timeout),.boot_fault(boot_fault),
        .host_protocol_error(host_protocol_error),.target_protocol_error(target_protocol_error),
        .events_seen(events_seen),.active_cycles(active_cycles),.cycle_saturated(cycle_saturated),
        .fault_valid(fault_valid),.first_fault_flags(first_fault_flags),
        .first_image_error(first_image_error),.first_fault_levels(first_fault_levels),
        .first_fault_events(first_fault_events),.first_fault_bytes(first_fault_bytes),
        .first_fault_cycle(first_fault_cycle),
        .first_fault_cycle_saturated(first_fault_cycle_saturated)
    );
    always @* begin
        bus_rdata=0;
        case(bus_addr)
          ENABLE:      bus_rdata={31'b0,enabled};
          STATUS:      bus_rdata={2'b0,first_fault_events,first_fault_levels,
                                  first_fault_flags,first_image_error,write_rejected,
                                  first_fault_cycle_saturated,cycle_saturated,fault_valid,enabled};
          EVENTS:      bus_rdata={21'b0,events_seen};
          CYCLES:      bus_rdata=32'(active_cycles);
          FAULT_BYTES: bus_rdata=first_fault_bytes;
          FAULT_CYCLE: bus_rdata=32'(first_fault_cycle);
          ABI:         bus_rdata=32'h42464401;
          default: begin end
        endcase
    end
    // Enable changes take effect for observation on the following clock.
    // Clear acts on its accepted write edge even when logging is disabled.
    // Disable then wait one clock before reading a stable live snapshot.
    always @(posedge clk) begin
        if(rst) begin
            enabled<=POWER_ON_ENABLE;
            write_rejected<=0;
        end else if(bus_write && bus_selected) begin
            case(bus_addr)
              ENABLE: if(bus_wdata<=1) enabled<=bus_wdata[0];
                      else write_rejected<=1;
              CLEAR:  if(bus_wdata==1) write_rejected<=0;
                      else if(bus_wdata!=0) write_rejected<=1;
              default: write_rejected<=1;
            endcase
        end
    end
endmodule
