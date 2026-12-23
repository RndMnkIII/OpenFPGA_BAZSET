// Target side of APF command/status mailbox (Pocket reads parameters,
// writes progress and completion). Decoded synchronous 32-bit BRIDGE words.
// Does not own host-command registers, slot table, physical bus, CDC, or reset.
// Integrator must reserve PARAM_BASE through PARAM_BASE+15 in its bridge map.
module bf_apf_target_mailbox #(
    parameter [31:0] PARAM_BASE=32'h00f30000
) (
    input wire clk,rst,
    input wire bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output reg [31:0] bus_rdata,
    output wire bus_selected,
    input wire cmd_valid,
    output wire cmd_ready,
    input wire [15:0] cmd_code,
    input wire [31:0] param0,param1,param2,param3,
    output wire rsp_valid,
    input wire rsp_ready,
    output reg [15:0] rsp_code,
    output reg protocol_error
);
    localparam [31:0] STATUS=32'hf8001000, PARAM_PTR=32'hf8001004, RESP_PTR=32'hf8001008;
    localparam [1:0] IDLE=0, LAUNCHED=1, HOST_BUSY=2, RESPONSE=3;
    reg [1:0] state;
    reg [31:0] status_word, saved0,saved1,saved2,saved3;
    // Only 0-response-data commands supported by this mailbox variant.
    wire supported=cmd_code==16'h0140 || cmd_code==16'h0180 || cmd_code==16'h0184 || cmd_code==16'h0188;
    assign cmd_ready=!rst && state==IDLE;
    assign rsp_valid=!rst && state==RESPONSE;
    assign bus_selected=bus_addr==STATUS || bus_addr==PARAM_PTR || bus_addr==RESP_PTR ||
      bus_addr==PARAM_BASE || bus_addr==PARAM_BASE+32'h4 ||
      bus_addr==PARAM_BASE+32'h8 || bus_addr==PARAM_BASE+32'hc;
    always @* begin
        bus_rdata=0;
        case(bus_addr)
          STATUS: bus_rdata=status_word;
          PARAM_PTR: bus_rdata=PARAM_BASE;
          RESP_PTR: bus_rdata=0;
          PARAM_BASE: bus_rdata=saved0;
          PARAM_BASE+32'h4: bus_rdata=saved1;
          PARAM_BASE+32'h8: bus_rdata=saved2;
          PARAM_BASE+32'hc: bus_rdata=saved3;
          default: begin end
        endcase
    end
    always @(posedge clk) begin
        if(rst) begin
            state<=IDLE; status_word<=0; saved0<=0; saved1<=0; saved2<=0; saved3<=0;
            rsp_code<=0; protocol_error<=0;
        end else begin
            // A new transaction can begin only after the previous response was accepted.
            if(cmd_valid && cmd_ready) begin
                protocol_error<=!supported;
                if(supported) begin
                    saved0<=param0; saved1<=param1; saved2<=param2; saved3<=param3;
                    status_word<={16'h636d,cmd_code}; state<=LAUNCHED;
                end else begin
                    rsp_code<=16'hffff; state<=RESPONSE;
                end
            end else if(rsp_valid && rsp_ready) begin
                state<=IDLE;
                // Preserve last completion word until next request.
            end
            if(bus_write && bus_addr==STATUS) begin
                if(state==LAUNCHED || state==HOST_BUSY) begin
                    case(bus_wdata[31:16])
                      16'h6275: begin status_word<=bus_wdata; state<=HOST_BUSY; end
                      16'h6f6b: begin status_word<=bus_wdata; rsp_code<=bus_wdata[15:0]; state<=RESPONSE; end
                      default: protocol_error<=1;
                    endcase
                end else protocol_error<=1; // stale/unexpected host status ignored.
            end
        end
    end
endmodule
