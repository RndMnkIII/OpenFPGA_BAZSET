// Standalone generic XS shared-address/DQM candidate; no board qualification.
// Scheduler MUST supply read_mask_window for every cycle affecting returned DQ,
// including the part's two-clock DQM latency. This is not a burst scheduler.
module b31_xs_shared_mask_adapter #(
    parameter longint unsigned MEM_HZ = 125_760_000
) (
    input  logic        cs_n,
    input  logic [2:0]  cmd_n,       // {RAS_n,CAS_n,WE_n}
    input  logic [12:0] addr,
    input  logic        read_mask_window,
    input  logic        write_data_window,
    input  logic [1:0]  write_dqm,   // 1 = suppress byte
    output logic        pin_cs_n,
    output logic [2:0]  pin_cmd_n,
    output logic [12:0] pin_addr,
    output logic        valid
);
    // Round up, never down. 64-bit arithmetic avoids 32-bit product overflow.
    localparam longint unsigned STARTUP_CYCLES =
        (MEM_HZ * 64'd200 + 64'd999_999) / 64'd1_000_000;
    localparam logic [2:0] CMD_MRS = 3'b000, CMD_REF = 3'b001,
        CMD_PRE = 3'b010, CMD_ACT = 3'b011, CMD_WR = 3'b100,
        CMD_RD = 3'b101, CMD_NOP = 3'b111;
    wire act=cmd_n==CMD_ACT, rd=cmd_n==CMD_RD, wr=cmd_n==CMD_WR, nop=cmd_n==CMD_NOP;
    wire other=cmd_n==CMD_MRS||cmd_n==CMD_REF||cmd_n==CMD_PRE;
    wire rw=read_mask_window, ww=write_data_window;
    wire clean=addr[12:11]==0;
    wire no_overlap=!(rw&&ww);
    assign valid=no_overlap&&(!cs_n||nop)&&
        ((act&&!rw&&!ww)||(clean&&((rd&&rw&&!ww)||(wr&&ww&&!rw)||nop||(other&&!rw&&!ww))));
    assign pin_cs_n=cs_n;
    assign pin_cmd_n=cmd_n|{3{!valid}};
    // Low address is ignored when invalid: the XS profile inhibits CS.
    // Keep validity on command and shared A12/A11-DQM, not A10:A0.
    assign pin_addr[10:0]=addr[10:0];
    assign pin_addr[12:11]=(addr[12:11]&{2{valid&&act}})|(write_dqm&{2{valid&&(wr||nop)&&ww}});

endmodule
