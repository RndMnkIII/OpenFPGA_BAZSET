// fantasia_fb_init.sv — one-shot zero-fill for the two SDRAM bitmap RAMs.
// Real SDRAM powers up undefined.  The unified family MRA image occupies
// MR_MAIN..MR_GFX and ends immediately before MR_FGFB.  Clear the actual
// MR_FGFB/MR_BGFB words before releasing the 68000 so untouched/reveal pixels
// cannot expose random power-up contents on hardware.  Keep these defaults
// tied to fantasia_pkg rather than duplicating layout addresses here.
module fantasia_fb_init #(
  parameter logic [22:0] FIRST_ADDR = fantasia_pkg::MR_FGFB,
  parameter logic [22:0] LAST_ADDR  = fantasia_pkg::MR_END - 23'd1
)(
  input  logic        clk,
  input  logic        reset,
  input  logic        start,
  input  logic        ack,
  output logic [22:0] addr,
  output logic        req,
  output logic        txn_new,
  output logic        busy,
  output logic        done
);

  always_ff @(posedge clk) begin
    if (reset) begin
      addr    <= FIRST_ADDR;
      req     <= 1'b0;
      txn_new <= 1'b0;
      busy    <= 1'b0;
      done    <= 1'b0;
    end else begin
      txn_new <= 1'b0;
      if (start && !busy) begin
        addr    <= FIRST_ADDR;
        req     <= 1'b1;
        txn_new <= 1'b1;
        busy    <= 1'b1;
        done    <= 1'b0;
      end else if (busy && ack) begin
        if (addr == LAST_ADDR) begin
          req  <= 1'b0;
          busy <= 1'b0;
          done <= 1'b1;
        end else begin
          addr    <= addr + 23'd1;
          req     <= 1'b1;
          txn_new <= 1'b1;
        end
      end
    end
  end
endmodule
