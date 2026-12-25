// Controller-independent, same-clock ownership of a shared image memory.
// The boot writer owns masked 32-bit writes; the running client owns reads
// only. All addresses are aligned image-relative BYTE offsets. Mask bit n
// applies to data[8*n +: 8] and address+n.
//
// Exactly one registered request may be offered/accepted downstream. Its
// response must arrive after the acceptance edge, exactly once. A success
// response to a boot write MUST mean durable and ordered before reads, not
// merely enqueued. Controller pins/timing/CDC remain outside this module.
//
// Joint cold_rst resets the controller too. A warm reset/reload or loss of
// initialization closes new game reads, drains already offered/accepted
// game requests and discards their replies. An accepted boot request is
// ALWAYS completed to the boot writer, even during warm cancellation,
// because that writer itself owns abort/drain accounting. Do not reset
// either side in isolation.
//
// A stray response quarantines new commands until a joint cold reset.
// During an existing offer the downstream valid/payload must remain stable;
// a later completion in quarantine is an error, never proven durable.
// Untagged duplicates arriving while a legitimate response is expected are
// inherently indistinguishable: the controller contract is mandatory.
module bf_boot_game_mem #(
    parameter integer ADDR_W=20
)(
    input wire clk,cold_rst,memory_initialized,boot_session_active,game_run,
    input wire boot_valid,
    output wire boot_ready,
    input wire [ADDR_W-1:0] boot_addr,
    input wire [31:0] boot_data,
    input wire [3:0] boot_mask,
    output wire boot_rsp_valid,
    input wire boot_rsp_ready,
    output wire boot_rsp_error,
    input wire game_valid,
    output wire game_ready,
    input wire [ADDR_W-1:0] game_addr,
    output wire game_rsp_valid,
    input wire game_rsp_ready,
    output wire [31:0] game_rsp_data,
    output wire game_rsp_error,
    output wire mem_valid,
    input wire mem_ready,
    output reg [ADDR_W-1:0] mem_addr,
    output wire mem_write,
    output reg [31:0] mem_wdata,
    output reg [3:0] mem_wmask,
    input wire mem_rsp_valid,
    output wire mem_rsp_ready,
    input wire [31:0] mem_rsp_rdata,
    input wire mem_rsp_error,
    output wire quiescent,game_draining,quarantined,
    output reg fault_event,
    output reg [2:0] fault_code
);
    localparam [1:0] EMPTY=0,SEND=1,WAIT_RSP=2,LOCAL_ERROR=3;
    localparam [2:0] BAD_BOOT=1,BAD_GAME=2,STRAY_RESPONSE=3,CONTROLLER_ERROR=4;
    reg [1:0] state;
    reg owner_boot,discard_game,quarantine;

    // A boot session has priority even while its writer is staging bytes.
    // Also gate the read path with boot_valid: a newly offered boot command
    // cannot accidentally race a new game grant at the ownership boundary.
    wire game_allowed=memory_initialized && game_run &&
                      !boot_session_active && !boot_valid;
    wire suppress_game=!game_allowed || discard_game;
    wire stray=mem_rsp_valid && state!=WAIT_RSP;
    wire response_retire=mem_rsp_valid && mem_rsp_ready;
    wire response_offer=(state==WAIT_RSP && mem_rsp_valid) || state==LOCAL_ERROR;
    // Reuse the command register on a successful retirement edge, just as
    // the guarded arbiter does. No additional physical request is in flight.
    wire grant_open=!cold_rst && !quarantine && !stray &&
        (state==EMPTY || (state==WAIT_RSP && response_retire && !mem_rsp_error));
    // The upstream boot writer never withdraws an already offered request on
    // warm abort or loss of initialization. Keep its ready independent of init
    // so an old offer can be accepted/drained once the controller responds.
    assign boot_ready=grant_open;
    assign game_ready=grant_open && game_allowed;
    wire boot_grant=boot_valid && boot_ready;
    wire game_grant=game_valid && game_ready;
    wire grant=boot_grant || game_grant;
    wire invalid_boot=boot_grant && (boot_addr[1:0]!=0 || boot_mask==0);
    wire invalid_game=game_grant && game_addr[1:0]!=0;
    wire invalid_req=invalid_boot || invalid_game;

    assign quarantined=quarantine;
    assign quiescent=!cold_rst && state==EMPTY && !mem_rsp_valid;
    assign game_draining=!cold_rst && state!=EMPTY && !owner_boot && suppress_game;
    assign mem_valid=!cold_rst && state==SEND;
    assign mem_write=owner_boot;
    assign mem_rsp_ready=!cold_rst && state==WAIT_RSP &&
                         (owner_boot ? boot_rsp_ready : (suppress_game || game_rsp_ready));
    assign boot_rsp_valid=!cold_rst && owner_boot && response_offer;
    assign game_rsp_valid=!cold_rst && !owner_boot && !suppress_game && response_offer;
    wire bad_response=state==LOCAL_ERROR || mem_rsp_error || quarantine;
    assign boot_rsp_error=boot_rsp_valid && bad_response;
    assign game_rsp_error=game_rsp_valid && bad_response;
    assign game_rsp_data=game_rsp_valid && !bad_response ? mem_rsp_rdata : 32'b0;
    wire local_retire=state==LOCAL_ERROR &&
        (owner_boot ? boot_rsp_ready : (suppress_game || game_rsp_ready));

    initial if(ADDR_W<2 || ADDR_W>31)
        $fatal(1,"Invalid boot/game shared memory address width");

    always @(posedge clk) begin
        if(cold_rst) begin
            state<=EMPTY;owner_boot<=0;discard_game<=0;quarantine<=0;
            mem_addr<=0;mem_wdata<=0;mem_wmask<=0;
            fault_event<=0;fault_code<=0;
        end else begin
            fault_event<=0;
            if(stray && !quarantine) begin
                quarantine<=1;fault_event<=1;fault_code<=STRAY_RESPONSE;
            end else if(invalid_req) begin
                fault_event<=1;fault_code<=invalid_boot ? BAD_BOOT : BAD_GAME;
            end else if(response_retire && mem_rsp_error) begin
                fault_event<=1;fault_code<=CONTROLLER_ERROR;
            end

            if(grant) begin
                owner_boot<=boot_grant;discard_game<=0;
                mem_addr<=boot_grant ? boot_addr : game_addr;
                mem_wdata<=boot_grant ? boot_data : 32'b0;
                mem_wmask<=boot_grant ? boot_mask : 4'b0;
                state<=invalid_req ? LOCAL_ERROR : SEND;
            end else case(state)
                EMPTY:discard_game<=0;
                SEND:begin
                    if(!owner_boot && !game_allowed) discard_game<=1;
                    if(mem_ready) state<=WAIT_RSP;
                end
                WAIT_RSP,LOCAL_ERROR:begin
                    if(response_retire || local_retire) begin
                        state<=EMPTY;discard_game<=0;
                    end else if(!owner_boot && !game_allowed) discard_game<=1;
                end
                default:begin state<=EMPTY;discard_game<=0;end
            endcase
        end
    end
endmodule
