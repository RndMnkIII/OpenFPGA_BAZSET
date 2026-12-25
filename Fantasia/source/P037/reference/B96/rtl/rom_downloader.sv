// Production MRA byte stream to SDRAM word writer.
// The same module is used by emu.sv and the download integration test.
module rom_downloader #(
  parameter integer DEPTH = 256,
  // Zero keeps the module generic for ad-hoc tests. Production Fantasia
  // supplies the exact MRA image length so an interrupted transfer can
  // never be mistaken for a valid ROM image.
  parameter integer EXPECTED_WORDS = 0
)(
  input  logic        clk,
  input  logic        reset,
  input  logic        ioctl_download,
  input  logic [15:0] ioctl_index,
  input  logic [26:0] ioctl_addr,
  input  logic [15:0] ioctl_dout,
  input  logic        ioctl_wr,
  output logic        ioctl_wait,
  input  logic        sd_ack,
  output logic [22:0] pa_addr,
  output logic        pa_we,
  output logic [1:0]  pa_be,
  output logic [15:0] pa_din,
  output logic        pa_req,
  output logic        pa_new,       // pulse when a fresh FIFO head becomes active
  output logic        busy,
  output logic        complete,
  output logic        overflow,
  output logic [31:0] words_written,
  output logic [31:0] words_accepted
);
  logic [15:0] data_q [0:DEPTH-1];
  logic [$clog2(DEPTH):0] wp, rp;
  logic                    download_d;
  wire  [$clog2(DEPTH):0] count = wp - rp;
  wire                     selected = ioctl_download && (ioctl_index == 16'd0);
   wire valid_first_address = (EXPECTED_WORDS == 0) || (ioctl_addr == 27'd0);
   wire valid_next_address = (EXPECTED_WORDS == 0) ||
                 (words_written < EXPECTED_WORDS && {5'd0,ioctl_addr} == (words_written << 1));

  // Strict MRA streams accept only contiguous zero-based word addresses.
  // Every ACK retires exactly one head; its address is words_accepted.
  // The generic stream may be nonsequential and still needs the FIFO.
  generate
    if (EXPECTED_WORDS == 0) begin : g_generic_addr
      logic [22:0] addr_q [0:DEPTH-1];
      assign pa_addr = addr_q[rp[$clog2(DEPTH)-1:0]];
      always_ff @(posedge clk) begin
        if (!reset) begin
          if (selected && !download_d) begin
            if (ioctl_wr && valid_first_address && !busy)
              addr_q[0] <= ioctl_addr[23:1];
          end else if (ioctl_wr && selected && !overflow && count < DEPTH && valid_next_address)
            addr_q[wp[$clog2(DEPTH)-1:0]] <= ioctl_addr[23:1];
        end
      end
    end else begin : g_strict_addr
      assign pa_addr = words_accepted[22:0];
    end
  endgenerate

  always_comb begin
    pa_din  = data_q[rp[$clog2(DEPTH)-1:0]];
    pa_we   = 1'b1;
    pa_be   = 2'b11;
    pa_req  = busy && (count != 0);
    ioctl_wait = selected && (count >= DEPTH-8);
  end

  always_ff @(posedge clk) begin
    if (reset) begin
      wp            <= 0;
      rp            <= 0;
      download_d    <= 0;
      busy          <= 0;
      pa_new        <= 0;
      complete      <= 0;
      overflow      <= 0;
      words_written <= 0;
      words_accepted<= 0;
    end else begin
      pa_new <= 1'b0;
      download_d <= selected;

      if (selected && !download_d && busy) begin
        // Reject a new stream before prior queued/in-flight writes retire.
        // Preserve the pointers so old ACKs still name the old FIFO head.
        complete <= 0;
        overflow <= 1;
      end else if (selected && !download_d) begin
        // Start a fresh image.  ioctl_wr is allowed on this same first cycle;
        // use slot zero explicitly instead of the previous transfer's wp.
        rp       <= 0;
        busy     <= 1;
        complete <= 0;
        overflow <= busy || (ioctl_wr && !valid_first_address);
        words_accepted <= 0;
        if (ioctl_wr && valid_first_address && !busy) begin
          data_q[0] <= {ioctl_dout[7:0], ioctl_dout[15:8]};
          wp <= 1;
          words_written <= 1;
          pa_new <= 1'b1;
        end else begin
          wp <= 0;
          words_written <= 0;
        end
      end else if (ioctl_wr && selected && !overflow) begin
        // Production uses hps_io WIDE=1. Each ioctl_wr is one complete
        // 16-bit word and ioctl_addr advances by two bytes. Main_MiSTer sends
        // bytes [A,A+1] as {byte[A+1],byte[A]}; restore file/68000 order.
        if (!valid_next_address) overflow <= 1'b1;
        if (count < DEPTH && valid_next_address) begin
          data_q[wp[$clog2(DEPTH)-1:0]] <= {ioctl_dout[7:0], ioctl_dout[15:8]};
          wp <= wp + 1'b1;
          words_written <= words_written + 1'b1;
          if (count == 0) pa_new <= 1'b1;
        end else begin
          overflow <= 1'b1;
        end
      end

      if (sd_ack && busy && count==0) overflow <= 1;
      if (sd_ack && busy && count!=0) begin
        rp <= rp + 1'b1;
        words_accepted <= words_accepted + 1'b1;
        // After this pop, explicitly mark the next FIFO head as a new SDRAM
        // transaction. Cover a simultaneous HPS push into an otherwise-last slot.
        if ((count > 1) || (ioctl_wr && selected && download_d && !overflow && (count < DEPTH) && valid_next_address)) pa_new <= 1'b1;
      end

      if (busy && !selected && (wp == rp)) begin
        busy <= 0;
        if (!overflow && ((EXPECTED_WORDS == 0) ||
            ((words_written == EXPECTED_WORDS) &&
             (words_accepted == EXPECTED_WORDS)))) begin
          complete <= 1;
        end else begin
          // Reuse the existing error latch for a short/aborted image. emu.sv
          // already requires !overflow before marking the SDRAM image valid.
          complete <= 0;
          overflow <= 1;
        end
      end
    end
  end
endmodule
