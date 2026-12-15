// Private GP2 candidate: acknowledge the unmapped part of the original
// program's 64 KiB palette-clear loop. Writes have no storage side effect.
// PCB decoding is not yet established; hardware validation is required.
module gp2_palette_clear_open_write(
 input wire active, rom_loaded, reset, ioctl_download,
 input wire as_n, rw_n, uds_n, lds_n,
 input wire [2:0] fc,
 input wire [23:1] addr,
 output wire dtack_n
);
 wire [23:0] byte_addr={addr,1'b0};
 wire write_access=active && rom_loaded && !reset && !ioctl_download &&
  !as_n && !rw_n && (!uds_n || !lds_n) &&
  (fc==3'b001 || fc==3'b101) &&
  byte_addr>=24'h390000 && byte_addr<=24'h397ffe;
 assign dtack_n=!write_access;
endmodule
