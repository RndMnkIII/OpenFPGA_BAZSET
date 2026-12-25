// APF Host -> Target register endpoint, synchronous decoded word bus.
// Separate from target command mailbox. Host writes parameters before CM.
// A pending command's parameters are snapshotted; busy writes cannot mutate it.
module bf_apf_host_mailbox #(
    parameter [31:0] PARAM_BASE=32'h00f40000, RESP_BASE=32'h00f40010
) (
    input wire clk,rst,bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output reg [31:0] bus_rdata,
    output wire bus_selected,
    output wire cmd_valid,
    input wire cmd_ready,
    output reg [15:0] cmd_code,
    output wire [31:0] cmd_p0,cmd_p1,cmd_p2,
    input wire rsp_valid,
    output wire rsp_ready,
    input wire [15:0] rsp_code,
    input wire [31:0] rsp_p0,rsp_p1,rsp_p2,
    output reg protocol_error
);
    localparam [31:0] STATUS=32'hf8000000, PARAM_PTR=32'hf8000004, RESP_PTR=32'hf8000008;
    localparam [1:0] IDLE=0, PENDING=1, WAIT_RSP=2;
    reg [1:0] state;
    reg [31:0] status_word, p0,p1,p2,r0,r1,r2;
    // Reuse immutable parameter bank, no duplicate 96-bit payload.
    assign cmd_p0=p0;assign cmd_p1=p1;assign cmd_p2=p2;
    assign cmd_valid=!rst && state==PENDING;
    assign rsp_ready=!rst && state==WAIT_RSP;
    assign bus_selected=bus_addr==STATUS || bus_addr==PARAM_PTR || bus_addr==RESP_PTR ||
      bus_addr==PARAM_BASE || bus_addr==PARAM_BASE+4 || bus_addr==PARAM_BASE+8 ||
      bus_addr==RESP_BASE || bus_addr==RESP_BASE+4 || bus_addr==RESP_BASE+8;
    always @* begin
        bus_rdata=0;
        case(bus_addr)
          STATUS:bus_rdata=status_word;
          PARAM_PTR:bus_rdata=PARAM_BASE;
          RESP_PTR:bus_rdata=RESP_BASE;
          PARAM_BASE:bus_rdata=p0;
          PARAM_BASE+4:bus_rdata=p1;
          PARAM_BASE+8:bus_rdata=p2;
          RESP_BASE:bus_rdata=r0;
          RESP_BASE+4:bus_rdata=r1;
          RESP_BASE+8:bus_rdata=r2;
          default:begin end
        endcase
    end
    always @(posedge clk) begin
        if(rst) begin
            state<=IDLE;status_word<=0;cmd_code<=0;
            p0<=0;p1<=0;p2<=0;r0<=0;r1<=0;r2<=0;protocol_error<=0;
        end else begin
            if(cmd_valid && cmd_ready) state<=WAIT_RSP;
            if(rsp_valid && rsp_ready) begin
                r0<=rsp_p0;r1<=rsp_p1;r2<=rsp_p2;
                p0<=0;p1<=0;p2<=0;
                status_word<={16'h4f4b,rsp_code}; state<=IDLE;
            end
            if(bus_write && bus_selected) begin
                if(state!=IDLE) protocol_error<=1;
                else case(bus_addr)
                  PARAM_BASE:p0<=bus_wdata;
                  PARAM_BASE+4:p1<=bus_wdata;
                  PARAM_BASE+8:p2<=bus_wdata;
                  STATUS:if(bus_wdata[31:16]==16'h434d) begin
                      cmd_code<=bus_wdata[15:0];
                      // Bank frozen until response; cleared on completion.
                      r0<=0;r1<=0;r2<=0;
                      status_word<=32'h42550000;state<=PENDING;protocol_error<=0;
                  end else protocol_error<=1;
                  default:protocol_error<=1;
                endcase
            end
        end
    end
endmodule
