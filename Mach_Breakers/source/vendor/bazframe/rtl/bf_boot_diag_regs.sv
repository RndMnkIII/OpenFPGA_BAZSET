// Release build: the boot trace recorder is removed. Ports kept so the endpoint above needs no change.
module bf_boot_diag_regs #(parameter [31:0] BASE=32'h00f11000,parameter bit POWER_ON_ENABLE=1'b0,parameter integer COUNT_W=32)(
    input wire clk,rst,bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output wire bus_selected,output wire [31:0] bus_rdata,output wire enabled,
    input wire memory_initialized,image_busy,image_ready,host_complete,initial_ready,game_rst_n,write_accepted,
    input wire [31:0] bytes_written,input wire [2:0] image_error,
    input wire load_timeout,boot_fault,host_protocol_error,target_protocol_error
);
    assign bus_selected=0;assign bus_rdata=0;assign enabled=0;
endmodule
