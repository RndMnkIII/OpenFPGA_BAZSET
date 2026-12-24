// Common logical control contract shared by Pocket and MiSTer wrappers.
// Physical/platform control mapping is external: both present active-high
// vectors [0]=up [1]=down [2]=left [3]=right, remaining bits core-defined.
// No input buffering; optional opposing-direction suppression. DIPs use
// one shadow and active register, compiling away unsupported bits.
module bf_portable_controls #(
    parameter integer PAD_W=16,
    parameter integer FILTER_OPPOSITES=0,
    parameter [31:0] DIP_MASK=0, DIP_DEFAULT=0
) (
    input wire clk,platform_rst,safe_boundary,
    input wire p1_valid,p2_valid,
    input wire [PAD_W-1:0] p1_host,p2_host,
    input wire pause_requested,
    input wire cfg_valid,
    input wire [31:0] cfg_dips,
    output wire [PAD_W-1:0] p1_core,p2_core,
    output wire pause_core,
    output wire [31:0] desired_dips,active_dips,
    output wire settings_pending
);
    function automatic [PAD_W-1:0] filter(input [PAD_W-1:0] buttons);
        reg [PAD_W-1:0] filtered;
        begin
            filtered=buttons;
            if(FILTER_OPPOSITES!=0) begin
                if(buttons[0]&&buttons[1]) filtered[1:0]=0;
                if(buttons[2]&&buttons[3]) filtered[3:2]=0;
            end
            filter=filtered;
        end
    endfunction
    assign p1_core=(!platform_rst&&p1_valid)?filter(p1_host):0;
    assign p2_core=(!platform_rst&&p2_valid)?filter(p2_host):0;
    // Request a core-owned qualified pause; never gate a physical clock.
    assign pause_core=!platform_rst&&pause_requested;
    generate if(DIP_MASK!=0) begin : g_dips
        reg [31:0] desired,active;
        wire [31:0] next_desired=cfg_valid?((cfg_dips&DIP_MASK)|(DIP_DEFAULT&~DIP_MASK)):desired;
        assign desired_dips=desired;assign active_dips=active;
        assign settings_pending=desired!=active;
        always @(posedge clk) begin
            if(platform_rst)begin desired<=DIP_DEFAULT;active<=DIP_DEFAULT;end
            else begin desired<=next_desired;if(safe_boundary)active<=next_desired;end
        end
    end else begin : g_no_dips
        // DIP controls are intentionally not instantiated in a zero-mask
        // profile. Explicit unused net keeps selected-profile lint honest.
        wire _unused_no_dips = &{1'b0,clk,safe_boundary,cfg_valid,cfg_dips};
        assign desired_dips=DIP_DEFAULT;assign active_dips=DIP_DEFAULT;
        assign settings_pending=0;
    end endgenerate
    initial if(PAD_W<4)$fatal(1,"PAD_W must be >=4");
endmodule
