// Optional single-image Pocket composition. Uses the same decoded synchronous
// bus and memory contract as bf_pocket_boot_endpoint; no board bus/CDC added.
// Diagnostic outputs cannot influence boot qualification or reset.
module bf_pocket_boot_diag_endpoint #(
    parameter integer ADDR_W=20,
    parameter [15:0] PRIMARY_SLOT=0,
    parameter [31:0] HOST_PARAM=32'h00f40000, HOST_RESP=32'h00f40010,
    parameter [31:0] TARGET_PARAM=32'h00f30000,
    parameter integer LOAD_TIMEOUT_CYCLES=480000000,
    parameter integer READY_TIMEOUT_CYCLES=48000000,
    parameter [31:0] TRACE_BASE=32'h00f11000,
    parameter bit TRACE_POWER_ON_ENABLE=1'b1
) (
    input wire clk,rst,memory_initialized,memory_accept_start,
    input wire bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output wire [31:0] bus_rdata,
    output wire bus_selected,map_conflict,
    input wire [31:0] expected_bytes,expected_crc,
    input wire abort_load,byte_valid,byte_last,
    input wire [7:0] byte_data,
    output wire byte_ready,wr_valid,
    input wire wr_ready,
    output wire [ADDR_W-1:0] wr_addr,
    output wire [7:0] wr_data,
    output wire commit_valid,
    input wire commit_ready,
    output wire game_rst_n,image_ready,image_busy,
    // Exact accepted host Reset Entry edge, not raw bus write.
    output wire reset_entry_accepted,
    // Exact accepted image start (same edge as loader) and watchdog abort.
    output wire image_session_begin,watchdog_abort,
    output wire [2:0] image_error,
    output wire [31:0] bytes_written,
    output wire host_complete,initial_ready,boot_fault,host_protocol_error,target_protocol_error,
    output wire load_timeout,
    output wire rtc_valid,in_menu,docked,
    output wire [31:0] rtc_epoch,rtc_date,rtc_time,cartridge_info,display_info
);
    function automatic bit overlaps(input [31:0] a,n,b,m);
        overlaps=({1'b0,a}<{1'b0,b}+{1'b0,m}) &&
                 ({1'b0,b}<{1'b0,a}+{1'b0,n});
    endfunction
    // Child endpoints validate their own maps; this guard rejects overlap
    // across them. The rest of a board's map is checked by the integrator.
    initial begin
        if(overlaps(TRACE_BASE,32,HOST_PARAM,12) ||
           overlaps(TRACE_BASE,32,HOST_RESP,12) ||
           overlaps(TRACE_BASE,32,TARGET_PARAM,16))
            $fatal(1,"Invalid Pocket boot diagnostic map overlap");
    end
    wire boot_selected,trace_selected,boot_map_conflict;
    wire [31:0] boot_data,trace_data;
    wire _unused_trace_enabled;
    assign map_conflict=boot_map_conflict || (boot_selected && trace_selected);
    assign bus_selected=boot_selected || trace_selected;
    assign bus_rdata=map_conflict ? 32'b0 :
                     boot_selected ? boot_data : trace_selected ? trace_data : 32'b0;
    // Gate writes on *unique* decode, so an integration mistake cannot
    // propagate one bus operation to more than one endpoint.
    bf_pocket_boot_endpoint #(.ADDR_W(ADDR_W),.PRIMARY_SLOT(PRIMARY_SLOT),
        .HOST_PARAM(HOST_PARAM),.HOST_RESP(HOST_RESP),.TARGET_PARAM(TARGET_PARAM),
        .LOAD_TIMEOUT_CYCLES(LOAD_TIMEOUT_CYCLES),.READY_TIMEOUT_CYCLES(READY_TIMEOUT_CYCLES)) boot(
        .bus_write(bus_write && boot_selected && !map_conflict),
        .bus_selected(boot_selected),.bus_rdata(boot_data),.map_conflict(boot_map_conflict),.*);
    bf_boot_diag_regs #(.BASE(TRACE_BASE),.POWER_ON_ENABLE(TRACE_POWER_ON_ENABLE)) trace(
        .bus_write(bus_write && trace_selected && !map_conflict),
        .bus_selected(trace_selected),.bus_rdata(trace_data),.enabled(_unused_trace_enabled),
        .write_accepted(wr_valid && wr_ready),.*);
endmodule
