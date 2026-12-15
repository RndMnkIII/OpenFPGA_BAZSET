// Diagnostic-only coherent source snapshot crossing. One outstanding mailbox.
//
// Reset contract: a single epoch reset asserts both src_rst and dst_rst before
// either is released; each may deassert synchronously in its own clock domain.
// Independent one-sided reset during an active epoch is unsupported.
// Producer holds src_valid + src_data until accepted (src_valid && src_ready).
// Consumer receives a persistent coherent snapshot and a one-cycle dst_update.
// The bundled payload travels directly from src_hold to dst_data, whose
// capture is delayed by two control synchronizer stages and an extra settle
// cycle. Physically constrain that routed path as a bundled-data CDC; do not
// rely on independent per-bit synchronizers or on blanket false paths.
module generic_diag_snapshot_cdc #(
  parameter integer WIDTH = 256
) (
  input  wire             src_clk,
  input  wire             src_rst,
  input  wire             src_valid,
  input  wire [WIDTH-1:0] src_data,
  output wire             src_ready,
  input  wire             dst_clk,
  input  wire             dst_rst,
  output reg  [WIDTH-1:0] dst_data,
  output reg              dst_valid,
  output reg              dst_update
);
  reg [WIDTH-1:0] src_hold;
  reg src_req;
  reg dst_ack;
  (* async_reg = "true", altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) reg [1:0] req_sync;
  (* async_reg = "true", altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) reg [1:0] ack_sync;
  reg dst_pending;

  assign src_ready = !src_rst && (src_req == ack_sync[1]);
  always @(posedge src_clk or posedge src_rst) begin
    if (src_rst) begin
      src_hold <= {WIDTH{1'b0}};
      src_req <= 1'b0;
      ack_sync <= 2'b00;
    end else begin
      ack_sync <= {ack_sync[0], dst_ack};
      if (src_ready && src_valid) begin
        src_hold <= src_data;
        src_req <= ~src_req;
      end
    end
  end

  always @(posedge dst_clk or posedge dst_rst) begin
    if (dst_rst) begin
      dst_data <= {WIDTH{1'b0}};
      dst_valid <= 1'b0;
      dst_update <= 1'b0;
      dst_ack <= 1'b0;
      req_sync <= 2'b00;
      dst_pending <= 1'b0;
    end else begin
      req_sync <= {req_sync[0], src_req};
      dst_update <= 1'b0;
      if (dst_pending) begin
        dst_data <= src_hold;
        dst_valid <= 1'b1;
        dst_update <= 1'b1;
        dst_ack <= req_sync[1];
        dst_pending <= 1'b0;
      end else if (req_sync[1] != dst_ack) begin
        dst_pending <= 1'b1;
      end
    end
  end
  initial if (WIDTH < 1) $fatal(1,"WIDTH must be positive");
endmodule
