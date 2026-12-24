// Single-image boot service with a shareable target command port.
// The target command is always 0140 with four zero parameters.
// Board-specific transport and memory writes remain outside this module.
// The expected image length/CRC must be trusted, fixed for the load session.
module bf_pocket_boot_service #(
    parameter integer ADDR_W=20,
    parameter [15:0] PRIMARY_SLOT=0,
    parameter [31:0] HOST_PARAM=32'h00f40000, HOST_RESP=32'h00f40010,
    parameter integer LOAD_TIMEOUT_CYCLES=480000000,
    parameter integer READY_TIMEOUT_CYCLES=48000000
) (
    input wire clk,rst,memory_initialized,memory_accept_start,
    input wire bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output wire [31:0] bus_rdata,
    output wire bus_selected,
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
    // The exact accepted start edge and independent registered watchdog abort.
    output wire image_session_begin,
    output reg watchdog_abort,
    output wire [2:0] image_error,
    output wire [31:0] bytes_written,
    output wire host_complete,initial_ready,boot_fault,host_protocol_error,
    output wire target_cmd_valid, target_rsp_ready,
    input wire target_cmd_ready, target_rsp_valid,
    input wire [15:0] target_rsp_code,
    output reg load_timeout,
    output wire rtc_valid,in_menu,docked,
    output wire [31:0] rtc_epoch,rtc_date,rtc_time,cartridge_info,display_info
);
    localparam [31:0] CAPACITY=32'd1<<ADDR_W;
    localparam integer TW=LOAD_TIMEOUT_CYCLES<=1?1:$clog2(LOAD_TIMEOUT_CYCLES);
    localparam [TW-1:0] TIMER_LAST=TW'(LOAD_TIMEOUT_CYCLES-1);
    reg [TW-1:0] timer;
    wire h_valid,h_ready,h_rsp_valid,h_rsp_ready;
    wire [15:0] h_code,h_result;
    wire [31:0] p0,p1,p2,r0,r1,r2;
    wire load_start,loader_ready,image_release,run_allowed;
    assign reset_entry_accepted=h_valid && h_ready && h_code==16'h0010;
    wire [31:0] admissible_bytes=expected_bytes<=CAPACITY ? expected_bytes : 0;
    initial if(LOAD_TIMEOUT_CYCLES<1 || ADDR_W<1 || ADDR_W>31) $fatal(1,"invalid boot endpoint parameters");
    always @(posedge clk) begin
        if(rst) begin timer<=0;watchdog_abort<=0;load_timeout<=0;end
        else begin
            watchdog_abort<=0;
            if(image_session_begin) begin timer<=0;load_timeout<=0;end
            else if(!image_busy || (wr_valid && wr_ready) || (commit_valid && commit_ready)) timer<=0;
            else if(timer==TIMER_LAST && !watchdog_abort) begin
                load_timeout<=1;watchdog_abort<=1;timer<=0;
            end else timer<=timer+1'b1;
        end
    end
    bf_apf_host_mailbox #(.PARAM_BASE(HOST_PARAM),.RESP_BASE(HOST_RESP)) host_mailbox(
      .clk(clk),.rst(rst),.bus_write(bus_write),.bus_addr(bus_addr),.bus_wdata(bus_wdata),
      .bus_rdata(bus_rdata),.bus_selected(bus_selected),.cmd_valid(h_valid),.cmd_ready(h_ready),
      .cmd_code(h_code),.cmd_p0(p0),.cmd_p1(p1),.cmd_p2(p2),
      .rsp_valid(h_rsp_valid),.rsp_ready(h_rsp_ready),.rsp_code(h_result),
      .rsp_p0(r0),.rsp_p1(r1),.rsp_p2(r2),.protocol_error(host_protocol_error));
    bf_pocket_boot #(.PRIMARY_SLOT(PRIMARY_SLOT),.READY_TIMEOUT_CYCLES(READY_TIMEOUT_CYCLES)) boot(
     .clk(clk),.rst(rst),.memory_ready(memory_initialized),.cmd_valid(h_valid),.cmd_ready(h_ready),
     .cmd_code(h_code),.p0(p0),.p1(p1),.p2(p2),.rsp_valid(h_rsp_valid),.rsp_ready(h_rsp_ready),
     .rsp_code(h_result),.rsp_p0(r0),.rsp_p1(r1),.rsp_p2(r2),.expected_bytes(admissible_bytes),
     .loader_ready(loader_ready),.image_ready(image_ready),.image_busy(image_busy),
     .loader_fault(image_error!=0),.game_running(game_rst_n),.load_start(load_start),.run_allowed(run_allowed),
     .ready_valid(target_cmd_valid),.ready_accepted(target_cmd_ready),.ready_rsp_valid(target_rsp_valid),
     .ready_rsp_code(target_rsp_code),.ready_rsp_ready(target_rsp_ready),.host_complete(host_complete),
     .initial_ready(initial_ready),.boot_fault(boot_fault),.rtc_epoch(rtc_epoch),
     .rtc_date(rtc_date),.rtc_time(rtc_time),.rtc_valid(rtc_valid),.in_menu(in_menu),
     .docked(docked),.cartridge_info(cartridge_info),.display_info(display_info));
    bf_image_session #(.ADDR_W(ADDR_W)) image(
      .clk(clk),.rst(rst),.memory_initialized(memory_initialized),.memory_accept_start(memory_accept_start),
      .start_valid(load_start),.start_ready(loader_ready),.session_begin(image_session_begin),
      .image_bytes(admissible_bytes),.image_crc32(expected_crc),.abort_load(abort_load || watchdog_abort),
      .byte_valid(byte_valid),.byte_ready(byte_ready),.byte_data(byte_data),.byte_last(byte_last),
      .wr_valid(wr_valid),.wr_ready(wr_ready),.wr_addr(wr_addr),.wr_data(wr_data),
      .commit_valid(commit_valid),.commit_ready(commit_ready),.board_rst_n(image_release),
      .image_ready(image_ready),.busy(image_busy),.error_code(image_error),.bytes_written(bytes_written));
    // The upstream image guard retains asynchronous invalidation capture,
    // including a warm image-loss pulse that occurs between bridge edges.
    // Other run-qualification changes originate in the registered host
    // command/lifecycle state.  Keep the raw permission gate for immediate
    // fail-closed effects; only the cold reset may clear these two flops
    // asynchronously. Warm qualification is sampled at the bridge edge.
    wire run_qualified = !rst && image_release && run_allowed;
    reg [1:0] run_release_q;
    always @(posedge clk or posedge rst) begin
        if(rst) run_release_q<=2'b00;
        else if(!run_qualified) run_release_q<=2'b00;
        else run_release_q<={run_release_q[0],1'b1};
    end
    assign game_rst_n=run_qualified && run_release_q[1];
endmodule
