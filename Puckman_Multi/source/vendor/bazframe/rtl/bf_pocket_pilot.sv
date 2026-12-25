// Single-clock generic Pocket PILOT composition, NOT a pin-level board top.
// BRIDGE/PAD/VIDEO/AUDIO physical shells, CDC, memory reads and durable response
// generation are external. No game implementation, image payload or ROM here.
module bf_pocket_pilot #(
    parameter integer ADDR_W=20, FIFO_WORDS=4, PAD_W=16,
    parameter bit MSB_FIRST=0,
    parameter [15:0] PRIMARY_SLOT=0,
    parameter [31:0] IMAGE_BASE=32'h10000000, WINDOW_BYTES=32'h00100000,
    parameter [31:0] EXPECTED_BYTES=16, EXPECTED_CRC32=32'hcecee288,
    parameter [31:0] HOST_PARAM=32'h00f40000, HOST_RESP=32'h00f40010,
    parameter [31:0] TARGET_PARAM=32'h00f30000, TRACE_BASE=32'h00f11000,
    parameter bit TRACE_POWER_ON_ENABLE=1,
    parameter integer LOAD_TIMEOUT_CYCLES=480000000, READY_TIMEOUT_CYCLES=48000000,
    parameter integer PIXEL_CE_NUM=1, PIXEL_CE_DEN=8, FILTER_OPPOSITES=0,
    parameter [31:0] DIP_MASK=0, DIP_DEFAULT=0,
    parameter [31:0] BUILD_DATE=0, BUILD_TIME=0, BUILD_ID=0
)(
    input wire clk,rst,memory_initialized,abort_load,
    input wire bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output wire [31:0] bus_rdata,
    output wire bus_selected,map_conflict,blocked_access,
    input wire [4:0] slot_index,
    output wire slot_valid,
    output wire [15:0] slot_id,
    output wire [47:0] slot_bytes,
    output wire slot_write_rejected,
    output wire mem_valid,
    input wire mem_ready,
    output wire [ADDR_W-1:0] mem_addr,
    output wire [31:0] mem_data,
    output wire [3:0] mem_mask,
    input wire mem_rsp_valid,mem_rsp_error,
    output wire mem_rsp_ready,mem_session_active,mem_draining,mem_quarantined,mem_fault_event,
    output wire [2:0] mem_fault_code,
    output wire game_rst_n,image_ready,image_busy,
    // Exact accepted host Reset Entry edge, not raw bus write.
    output wire reset_entry_accepted,
    output wire [2:0] image_error,
    output wire [31:0] bytes_written,
    output wire host_complete,initial_ready,boot_fault,host_protocol_error,target_protocol_error,load_timeout,
    output wire rtc_valid,in_menu,docked,
    output wire [31:0] rtc_epoch,rtc_date,rtc_time,cartridge_info,display_info,
    output wire word_accepted,ingress_active,ingress_done,ingress_fault_event,
    output wire [2:0] ingress_fault_code,
    output wire [31:0] ingress_bytes_captured,ingress_bytes_emitted,
    output wire image_session_begin,watchdog_abort,load_abort_active,
    output wire pixel_ce,
    input wire frame_start,raster_qualified,
    input wire [7:0] rgb_r,rgb_g,rgb_b,
    input wire hs,vs,hblank,vblank,
    input wire sample_valid,
    input wire signed [15:0] left,right,
    input wire mute,safe_boundary,p1_valid,p2_valid,
    input wire [PAD_W-1:0] p1_host,p2_host,
    input wire pause_requested,cfg_valid,
    input wire [31:0] cfg_dips,
    output wire native_ce,
    output wire [23:0] native_rgb,
    output wire native_hs,native_vs,native_de,pcm_valid,
    output wire signed [15:0] pcm_l,pcm_r,
    output wire [PAD_W-1:0] p1_core,p2_core,
    output wire pause_core,
    output wire [31:0] desired_dips,active_dips,
    output wire settings_pending,av_active,waiting_frame
);
    function automatic bit overlaps(input [31:0] a,n,b,m);
        overlaps=({1'b0,a}<{1'b0,b}+{1'b0,m}) &&
                 ({1'b0,b}<{1'b0,a}+{1'b0,n});
    endfunction
    // Child modules additionally reject internal bank overlap and invalid
    // alignment/bounds. These checks bind the image window to all other
    // selected apertures (including the hidden synthetic mailbox banks).
    initial begin
        if(ADDR_W<2 || ADDR_W>31 || EXPECTED_BYTES==0 ||
           EXPECTED_BYTES>(32'd1<<ADDR_W) || EXPECTED_BYTES>WINDOW_BYTES ||
           WINDOW_BYTES==0 || WINDOW_BYTES>(32'd1<<ADDR_W) ||
           overlaps(IMAGE_BASE,WINDOW_BYTES,32'hf8000000,32'h01000000) ||
           overlaps(IMAGE_BASE,WINDOW_BYTES,HOST_PARAM,12) ||
           overlaps(IMAGE_BASE,WINDOW_BYTES,HOST_RESP,12) ||
           overlaps(IMAGE_BASE,WINDOW_BYTES,TARGET_PARAM,16) ||
           overlaps(IMAGE_BASE,WINDOW_BYTES,TRACE_BASE,32))
            $fatal(1,"Invalid Pocket pilot image map");
    end
    wire shim_selected,table_selected,window_selected,boot_selected,boot_conflict;
    wire [31:0] shim_data,table_data,boot_data,decoded_addr,decoded_wdata;
    wire decoded_write,word_write;
    wire [31:0] word_offset,word_data;
    wire [3:0] word_mask;
    wire gate_write=bus_write && !map_conflict;
    // Decode ownership depends only on configuration/address, not write enable.
    assign map_conflict=boot_conflict ||
        (shim_selected && table_selected) || (shim_selected && window_selected) ||
        (table_selected && window_selected);
    assign bus_selected=shim_selected || table_selected || window_selected;
    // Binary ownership combinations directly select a complete word.
    // Keep the original ternary's bitwise X/Z merge semantics otherwise.
    function automatic [31:0] select_pilot_readback(
        input logic map_conflict, shim_selected, table_selected,
        input logic [31:0] shim_data, table_data
    );
        case ({map_conflict, shim_selected, table_selected})
            3'b000: select_pilot_readback=32'b0;
            3'b001: select_pilot_readback=table_data;
            3'b010, 3'b011: select_pilot_readback=shim_data;
            3'b100, 3'b101, 3'b110, 3'b111: select_pilot_readback=32'b0;
            default: select_pilot_readback=map_conflict ? 32'b0 :
                shim_selected ? shim_data : table_selected ? table_data : 32'b0;
        endcase
    endfunction
    assign bus_rdata=select_pilot_readback(map_conflict, shim_selected,
        table_selected, shim_data, table_data);
    bf_apf_relative_map #(.HOST_PARAM(HOST_PARAM),.HOST_RESP(HOST_RESP),
        .TARGET_PARAM(TARGET_PARAM)) map(
        .host_write(gate_write),.host_addr(bus_addr),.host_wdata(bus_wdata),
        .host_rdata(shim_data),.host_selected(shim_selected),.blocked_access(blocked_access),
        .bus_write(decoded_write),.bus_addr(decoded_addr),.bus_wdata(decoded_wdata),
        .bus_rdata(boot_data),.bus_selected(boot_selected));
    bf_apf_slot_table #(.BUILD_DATE(BUILD_DATE),.BUILD_TIME(BUILD_TIME),.BUILD_ID(BUILD_ID)) slots(
        .clk(clk),.rst(rst),.bus_write(gate_write),.bus_addr(bus_addr),.bus_wdata(bus_wdata),
        .bus_selected(table_selected),.bus_rdata(table_data),.slot_index(slot_index),
        .slot_valid(slot_valid),.slot_id(slot_id),.slot_bytes(slot_bytes),
        .write_rejected(slot_write_rejected));
    // Host-written slot metadata is observation only; trusted manifest constants
    // below are independent of those mutable table values.
    bf_pocket_slot_window #(.IMAGE_BASE(IMAGE_BASE),.WINDOW_BYTES(WINDOW_BYTES)) window(
        .bus_write(gate_write),.bus_addr(bus_addr),.bus_wdata(bus_wdata),
        .expected_bytes(EXPECTED_BYTES),.bus_selected(window_selected),
        .word_write(word_write),.word_offset(word_offset),.word_data(word_data),.word_mask(word_mask));
    wire memory_accept_start,wr_valid,wr_ready,commit_valid,commit_ready;
    wire [ADDR_W-1:0] wr_addr;
    wire [7:0] wr_data;
    bf_pocket_word_endpoint #(.ADDR_W(ADDR_W),.FIFO_WORDS(FIFO_WORDS),.MSB_FIRST(MSB_FIRST),
        .PRIMARY_SLOT(PRIMARY_SLOT),.HOST_PARAM(HOST_PARAM),.HOST_RESP(HOST_RESP),
        .TARGET_PARAM(TARGET_PARAM),.TRACE_BASE(TRACE_BASE),
        .TRACE_POWER_ON_ENABLE(TRACE_POWER_ON_ENABLE),.LOAD_TIMEOUT_CYCLES(LOAD_TIMEOUT_CYCLES),
        .READY_TIMEOUT_CYCLES(READY_TIMEOUT_CYCLES)) boot(
        .bus_write(decoded_write),.bus_addr(decoded_addr),.bus_wdata(decoded_wdata),
        .bus_selected(boot_selected),.bus_rdata(boot_data),.map_conflict(boot_conflict),
        .expected_bytes(EXPECTED_BYTES),.expected_crc(EXPECTED_CRC32),
        .abort_load(abort_load || mem_fault_event),.*);
    bf_boot_write_drain #(.ADDR_W(ADDR_W)) memory(
        .cold_rst(rst),.session_begin(image_session_begin),.image_bytes(EXPECTED_BYTES),
        .abort_load(load_abort_active),.session_active(mem_session_active),
        .draining(mem_draining),.quarantined(mem_quarantined),.fault_event(mem_fault_event),
        .fault_code(mem_fault_code),.*);
    // Raster phase continues independently of game reset. The consumer uses
    // CE as an enable, never as a generated clock. Native sync/DE cadence is
    // preserved even when AV content and controller input are suppressed.
    bf_clock_enable #(.NUM(PIXEL_CE_NUM),.DEN(PIXEL_CE_DEN)) pixel_rate(
        .clk(clk),.rst(rst),.run(1'b1),.tick(pixel_ce));
    bf_native_session_guard #(.PAD_W(PAD_W),.FILTER_OPPOSITES(FILTER_OPPOSITES),
        .DIP_MASK(DIP_MASK),.DIP_DEFAULT(DIP_DEFAULT)) native_guard(
        .platform_rst(rst),.r(rgb_r),.g(rgb_g),.b(rgb_b),.*);
endmodule
