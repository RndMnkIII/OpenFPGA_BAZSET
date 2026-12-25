// Single-image framework endpoint, decoded synchronous Bridge bus.
// Board-specific transport and memory writes remain outside this module.
// The expected image length/CRC must be trusted, fixed for the load session.
module bf_pocket_boot_endpoint #(
    parameter integer ADDR_W=20,
    parameter [15:0] PRIMARY_SLOT=0,
    parameter [31:0] HOST_PARAM=32'h00f40000, HOST_RESP=32'h00f40010,
    parameter [31:0] TARGET_PARAM=32'h00f30000,
    parameter integer LOAD_TIMEOUT_CYCLES=480000000,
    parameter integer READY_TIMEOUT_CYCLES=48000000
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
    output reg load_timeout,
    output wire rtc_valid,in_menu,docked,
    output wire [31:0] rtc_epoch,rtc_date,rtc_time,cartridge_info,display_info
);
    // Match the shared/multislot endpoint's fail-closed parameter contract.
    // 33-bit arithmetic detects arithmetic wrap even at the end of the
    // 32-bit address space. The APF aperture is exclusively reserved for its
    // fixed registers, not any configurable parameter/response bank.
    function automatic bit overlaps(input [31:0] a, n, b, m);
        overlaps=({1'b0,a}<{1'b0,b}+{1'b0,m}) &&
                 ({1'b0,b}<{1'b0,a}+{1'b0,n});
    endfunction
    function automatic bit region_ok(input [31:0] a,n);
        region_ok=a[1:0]==0 && n!=0 &&
            ({1'b0,a}+{1'b0,n}<=33'h100000000) &&
            !overlaps(a,n,32'hf8000000,32'h01000000);
    endfunction
    initial begin
        if(!region_ok(HOST_PARAM,12) || !region_ok(HOST_RESP,12) || !region_ok(TARGET_PARAM,16) ||
           overlaps(HOST_PARAM,12,HOST_RESP,12) || overlaps(HOST_PARAM,12,TARGET_PARAM,16) ||
           overlaps(HOST_RESP,12,TARGET_PARAM,16) || PRIMARY_SLOT==16'hffff)
           $fatal(1,"Invalid lean Pocket mailbox map");
    end
    wire host_selected,target_selected;
    wire [31:0] host_data,target_data;
    wire target_cmd_valid,target_cmd_ready,target_rsp_valid,target_rsp_ready;
    wire [15:0] target_rsp_code;
    assign map_conflict=host_selected && target_selected;
    assign bus_selected=host_selected || target_selected;
    assign bus_rdata=map_conflict?0:host_selected?host_data:target_selected?target_data:0;
    bf_pocket_boot_service #(.ADDR_W(ADDR_W),.PRIMARY_SLOT(PRIMARY_SLOT),
        .HOST_PARAM(HOST_PARAM),.HOST_RESP(HOST_RESP),
        .LOAD_TIMEOUT_CYCLES(LOAD_TIMEOUT_CYCLES),.READY_TIMEOUT_CYCLES(READY_TIMEOUT_CYCLES)) boot(
        .bus_write(bus_write && !map_conflict),.bus_rdata(host_data),.bus_selected(host_selected),.*);
    bf_apf_target_mailbox #(.PARAM_BASE(TARGET_PARAM)) target_mailbox(
        .clk(clk),.rst(rst),.bus_write(bus_write && !map_conflict),.bus_addr(bus_addr),.bus_wdata(bus_wdata),
        .bus_rdata(target_data),.bus_selected(target_selected),
        .cmd_valid(target_cmd_valid),.cmd_ready(target_cmd_ready),.cmd_code(16'h0140),
        .param0(32'b0),.param1(32'b0),.param2(32'b0),.param3(32'b0),
        .rsp_valid(target_rsp_valid),.rsp_ready(target_rsp_ready),.rsp_code(target_rsp_code),
        .protocol_error(target_protocol_error));
endmodule
