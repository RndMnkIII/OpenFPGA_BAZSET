// Single-port round-robin ownership for independent SDRAM clients.
// A grant is held for the entire request/ack transaction; the controller's
// ack is returned only to the owner that issued the active request.
module othunder_sdram_arbiter #(
    parameter integer CLIENTS = 7
)(
    input  logic                   clk,
    input  logic                   reset,
    input  logic [CLIENTS-1:0]     client_req,
    output logic [CLIENTS-1:0]     client_ack,
    input  logic [CLIENTS-1:0][24:1] client_addr,
    input  logic [CLIENTS-1:0]     client_wrl,
    input  logic [CLIENTS-1:0]     client_wrh,
    input  logic [CLIENTS-1:0][15:0] client_din,
    output logic [24:1]            sdram_addr,
    output logic                   sdram_wrl,
    output logic                   sdram_wrh,
    output logic [15:0]            sdram_din,
    output logic                   sdram_req,
    input  logic                   sdram_ack
);
    logic busy;
    logic ack_start;
    logic req_drive;
    logic [CLIENTS-1:0] ack_state;
    localparam integer LAST_OWNER = CLIENTS-1;
    logic [$clog2(CLIENTS)-1:0] owner;
    integer k;

    always_comb begin
        client_ack = ack_state;
        sdram_addr = '0; sdram_wrl = 1'b0; sdram_wrh = 1'b0;
        sdram_din = 16'h0000; sdram_req = sdram_ack;
        if (busy) begin
            sdram_addr = client_addr[owner];
            sdram_wrl = client_wrl[owner];
            sdram_wrh = client_wrh[owner];
            sdram_din = client_din[owner];
            sdram_req = req_drive;
        end
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            busy <= 1'b0;
            owner <= '0;
            ack_start <= 1'b0;
            req_drive <= 1'b0;
            ack_state <= '0;
        end else if (busy) begin
            if (sdram_ack != ack_start) begin
                busy <= 1'b0;
                owner <= (owner == LAST_OWNER) ? '0 : owner + 1'b1;
                ack_state[owner] <= client_req[owner];
            end
        end else begin
            for (k = CLIENTS-1; k >= 0; k = k - 1) begin
                if (client_req[k] != ack_state[k]) begin
                    owner <= k[$clog2(CLIENTS)-1:0];
                    ack_start <= sdram_ack;
                    req_drive <= ~sdram_ack;
                    busy <= 1'b1;
                end
            end
        end
    end
endmodule
