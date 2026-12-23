// Single-clock composed decoded Pocket boot/trace and nonstallable word ingress.
// The board-facing decoder must deliver one qualified word_write pulse per
// image beat with byte-relative offset, contiguous low-address valid mask and
// explicit lane ordering. word_accepted is telemetry, not host flow control.
// Host length+CRC must remain trusted and fixed through the accepted start.
// Physical memory write, durable commit, CDC, host pacing and draining remain
// outside this module. memory_accept_start must describe true controller drain.
module bf_pocket_word_endpoint #(
    parameter integer ADDR_W=20,
    parameter [15:0] PRIMARY_SLOT=0,
    parameter [31:0] HOST_PARAM=32'h00f40000, HOST_RESP=32'h00f40010,
    parameter [31:0] TARGET_PARAM=32'h00f30000,
    parameter integer LOAD_TIMEOUT_CYCLES=480000000,
    parameter integer READY_TIMEOUT_CYCLES=48000000,
    parameter [31:0] TRACE_BASE=32'h00f11000,
    parameter bit TRACE_POWER_ON_ENABLE=1'b1,
    parameter integer FIFO_WORDS=4,
    parameter bit MSB_FIRST=0
) (
    input wire clk,rst,memory_initialized,memory_accept_start,
    input wire bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output wire [31:0] bus_rdata,
    output wire bus_selected,map_conflict,
    input wire [31:0] expected_bytes,expected_crc,
    input wire abort_load,word_write,
    input wire [31:0] word_offset,word_data,
    input wire [3:0] word_mask,
    output wire word_accepted,ingress_active,ingress_done,ingress_fault_event,
    output wire [2:0] ingress_fault_code,
    output wire [31:0] ingress_bytes_captured,ingress_bytes_emitted,
    output wire wr_valid,
    input wire wr_ready,
    output wire [ADDR_W-1:0] wr_addr,
    output wire [7:0] wr_data,
    output wire commit_valid,
    input wire commit_ready,
    output wire game_rst_n,image_ready,image_busy,
    // Exact accepted host Reset Entry edge, not raw bus write.
    output wire reset_entry_accepted,
    output wire image_session_begin,watchdog_abort,load_abort_active,
    output wire [2:0] image_error,
    output wire [31:0] bytes_written,
    output wire host_complete,initial_ready,boot_fault,host_protocol_error,target_protocol_error,
    output wire load_timeout,
    output wire rtc_valid,in_menu,docked,
    output wire [31:0] rtc_epoch,rtc_date,rtc_time,cartridge_info,display_info
);
    wire byte_valid,byte_last,byte_ready;
    wire [7:0] byte_data;
    wire [7:0] raw_wr_data;
    // Keep the original public payload even when no byte is accepted.
    // Loader CRC updates are still owned by the unchanged byte handshake.
    assign wr_data=byte_valid ? raw_wr_data : 8'd0;
    wire ingress_ready,ingress_write_abort;
    reg image_error_reported;
    // CRC and length failures are reported by the byte loader after an edge;
    // an error from an old, discarded image cannot prevent a later grant.
    wire new_image_error=image_error!=0 && !image_error_reported;
    always @(posedge clk) begin
        if(rst || image_session_begin) image_error_reported<=0;
        else if(image_error!=0) image_error_reported<=1;
    end
    wire cancel_capture=(abort_load || watchdog_abort || !memory_initialized ||
                         (new_image_error && ingress_active)) &&
                         (ingress_active || ingress_done);
    // Report actual invalidation or new failure to the controller, never a
    // stale sticky error. Overflow becomes a registered event; framing faults
    // invalidate qualification immediately, even after final byte or commit.
    assign load_abort_active=abort_load || watchdog_abort || !memory_initialized ||
                             ingress_write_abort || new_image_error;

    bf_word_ingress #(.ADDR_W(ADDR_W),.FIFO_WORDS(FIFO_WORDS),.MSB_FIRST(MSB_FIRST),.MASK_INVALID_DATA(1'b0)) capture(
        .clk(clk),.rst(rst),.session_start(image_session_begin),.session_abort(cancel_capture),
        .expected_bytes(expected_bytes),.session_ready(ingress_ready),
        .session_active(ingress_active),.session_done(ingress_done),
        .write_strobe(word_write),.write_offset(word_offset),.write_data(word_data),.write_mask(word_mask),
        .write_accepted(word_accepted),.byte_valid(byte_valid),.byte_ready(byte_ready),
        .byte_last(byte_last),.byte_data(byte_data),.fault_event(ingress_fault_event),
        .write_abort(ingress_write_abort),.fault_code(ingress_fault_code),
        .bytes_captured(ingress_bytes_captured),.bytes_emitted(ingress_bytes_emitted));
    // The same accepted start edge arms both layers. No word may overlap the
    // grant, and the ingress must be ready, so BAD_START cannot be generated
    // by any accepted command. Do not route its broader fault_event back into
    // start_ready: write_abort is independent of session_start.
    bf_pocket_boot_diag_endpoint #(.ADDR_W(ADDR_W),.PRIMARY_SLOT(PRIMARY_SLOT),
        .HOST_PARAM(HOST_PARAM),.HOST_RESP(HOST_RESP),.TARGET_PARAM(TARGET_PARAM),
        .LOAD_TIMEOUT_CYCLES(LOAD_TIMEOUT_CYCLES),.READY_TIMEOUT_CYCLES(READY_TIMEOUT_CYCLES),
        .TRACE_BASE(TRACE_BASE),.TRACE_POWER_ON_ENABLE(TRACE_POWER_ON_ENABLE)) boot(
        .memory_accept_start(memory_accept_start && ingress_ready && !word_write),
        .abort_load(abort_load || ingress_write_abort),.wr_data(raw_wr_data),.*);
endmodule
