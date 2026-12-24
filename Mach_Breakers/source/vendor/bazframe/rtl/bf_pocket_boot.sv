// Single required-image boot lifecycle. No game-specific content or slot maps.
// Expected length and CRC come from integrator's validated manifest.
// Non-primary slots and file setup require an explicit future extension.
module bf_pocket_boot #(
    parameter [15:0] PRIMARY_SLOT=0,
    parameter integer READY_TIMEOUT_CYCLES=48000000
) (
    input wire clk,rst,memory_ready,
    input wire cmd_valid,
    output wire cmd_ready,
    input wire [15:0] cmd_code,
    input wire [31:0] p0,p1,p2,
    output reg rsp_valid,
    input wire rsp_ready,
    output reg [15:0] rsp_code,
    output reg [31:0] rsp_p0,rsp_p1,rsp_p2,
    input wire [31:0] expected_bytes,
    input wire loader_ready,image_ready,image_busy,loader_fault,game_running,
    output wire load_start,
    output wire run_allowed,
    output wire ready_valid,
    input wire ready_accepted,ready_rsp_valid,
    input wire [15:0] ready_rsp_code,
    output wire ready_rsp_ready,
    output reg host_complete,initial_ready,boot_fault,
    output reg [31:0] rtc_epoch,rtc_date,rtc_time,
    output reg rtc_valid,in_menu,docked,
    output reg [31:0] cartridge_info,display_info
);
    localparam integer TW=READY_TIMEOUT_CYCLES<=1?1:$clog2(READY_TIMEOUT_CYCLES);
    localparam [TW-1:0] TIMEOUT_LAST=TW'(READY_TIMEOUT_CYCLES-1);
    reg [TW-1:0] ready_timer;
    reg loaded_session,run_requested,ready_inflight,ready_failed,ready_pending;
    wire slot_valid=p0[15:0]==PRIMARY_SLOT && p0[31:16]==0 && p1==expected_bytes && expected_bytes!=0;
    assign cmd_ready=!rst && !rsp_valid;
    wire accept=cmd_valid && cmd_ready;
    // A failed session cannot be revived by stale image_ready, a late completion
    // notice, or Reset Exit. Only an accepted new primary load clears boot_fault.
    wire session_usable=memory_ready && loaded_session && !loader_fault && !boot_fault;
    wire reset_exit_ok=session_usable && host_complete;
    reg fatal_code;
    always @* begin
        case(cmd_code)
          16'h0011:fatal_code=!reset_exit_ok;
          16'h008f:fatal_code=!session_usable;
          16'h0000,16'h0010,16'h0080,16'h0082,16'h0090,
          16'h00b0,16'h00b1,16'h00b2,16'h00b8,16'h00a0,16'h00a4:fatal_code=0;
          // Deferred/user reload and unknown operations are not supported.
          default:fatal_code=1;
        endcase
    end
    wire fatal_cmd=accept && fatal_code;
    // Reject an ACK coincident with the fault even before its sticky bit latches.
    wire qualified=session_usable && host_complete && image_ready && !image_busy && !fatal_cmd;
    wire grant=slot_valid && memory_ready && loader_ready && !image_busy && !run_requested && !ready_inflight && !ready_pending;
    assign load_start=accept && cmd_code==16'h0082 && grant;
    assign run_allowed=!rst && qualified && initial_ready && run_requested && !load_start;
    assign ready_valid=!rst && ready_pending && qualified;
    assign ready_rsp_ready=!rst && ready_inflight;
    initial if(READY_TIMEOUT_CYCLES<1) $fatal(1,"READY_TIMEOUT_CYCLES must be positive");
    always @(posedge clk) begin
        if(rst) begin
            rsp_valid<=0;rsp_code<=0;rsp_p0<=0;rsp_p1<=0;rsp_p2<=0;
            loaded_session<=0;run_requested<=0;host_complete<=0;initial_ready<=0;
            boot_fault<=0;ready_pending<=0;ready_inflight<=0;ready_failed<=0;ready_timer<=0;
            rtc_epoch<=0;rtc_date<=0;rtc_time<=0;rtc_valid<=0;in_menu<=0;docked<=0;
            cartridge_info<=0;display_info<=0;
        end else begin
            if(rsp_valid && rsp_ready) rsp_valid<=0;
            if(accept) begin
                rsp_valid<=1; rsp_code<=0; rsp_p0<=0; rsp_p1<=0; rsp_p2<=0;
                case(cmd_code)
                  16'h0000: begin
                    if(!memory_ready) rsp_code<=1;
                    else if(game_running && run_allowed) rsp_code<=4;
                    else if(qualified && (initial_ready || (ready_inflight && !ready_failed))) rsp_code<=3;
                    else rsp_code<=2;
                  end
                  16'h0010:run_requested<=0;
                  16'h0011:begin
                    // A valid complete notice may precede memory drain/0140 ACK.
                    // Latch the request, never release the game prematurely.
                    if(reset_exit_ok) run_requested<=1;
                  end
                  16'h0082:begin
                    // Multi-game cores: slot 0 is the game's instance JSON, not the image. Accept and ignore it.
                    if(PRIMARY_SLOT!=0 && p0==0) rsp_code<=0;
                    else if(!slot_valid) rsp_code<=1;
                    else if(!grant) rsp_code<=2;
                    else begin
                        loaded_session<=1;host_complete<=0;run_requested<=0;boot_fault<=0;
                        ready_failed<=0;ready_pending<=0;
                    end
                  end
                  16'h0080:rsp_code<=1; // no nonvolatile slot exported by this endpoint
                  16'h008a:begin end // deferred updates not supported; documented result is zero
                  16'h008f:begin
                    if(session_usable) host_complete<=1;
                  end
                  16'h0090:begin rtc_epoch<=p0;rtc_date<=p1;rtc_time<=p2;rtc_valid<=1;end
                  16'h00b0:in_menu<=p0[0];
                  16'h00b1:cartridge_info<=p0;
                  16'h00b2:docked<=p0[0];
                  16'h00b8:display_info<=p0; // no grayscale affirmation unless implemented
                  16'h00a0,16'h00a4:if(p0[0]) rsp_code<=3; // unsupported savestate
                  default:rsp_code<=16'hffff;
                endcase
            end
            if(!memory_ready) begin
                run_requested<=0;host_complete<=0;loaded_session<=0;
                if(ready_pending && !ready_accepted) ready_pending<=0;
            end
            if(loader_fault && loaded_session && !load_start) begin
                boot_fault<=1;run_requested<=0;host_complete<=0;loaded_session<=0;
            end
            if(!qualified && ready_pending) ready_pending<=0;
            if(qualified && !initial_ready && !ready_inflight && !ready_failed &&
              !ready_pending && !load_start) ready_pending<=1;
            if(ready_valid && ready_accepted) begin
                ready_pending<=0;ready_inflight<=1;ready_timer<=0;
                if(!qualified) begin ready_failed<=1;boot_fault<=1;end
            end
            if(ready_inflight) begin
                if(ready_rsp_valid) begin
                    ready_inflight<=0;
                    if(ready_rsp_code==0 && !ready_failed && qualified) initial_ready<=1;
                    else begin ready_failed<=1;boot_fault<=1;run_requested<=0;end
                end else if(!ready_failed) begin
                    if(ready_timer==TIMEOUT_LAST || !qualified) begin
                        ready_failed<=1;boot_fault<=1;run_requested<=0;
                    end else ready_timer<=ready_timer+1'b1;
                end
            end
            if(fatal_cmd) begin
                loaded_session<=0;host_complete<=0;run_requested<=0;boot_fault<=1;
                ready_pending<=0;
                // Do not abandon an accepted 0140 transaction: its response must
                // still drain before the next load can be granted. qualified is
                // low immediately so the existing response path rejects it.
            end
        end
    end
endmodule
