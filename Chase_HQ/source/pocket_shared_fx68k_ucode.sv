// Both ports are unconditional synchronous reads. No arbitration or time sharing.
module pocket_shared_fx68k_ucode(
  input wire clk,
  input wire [9:0] a_micro_addr,b_micro_addr,
  input wire [8:0] a_nano_addr,b_nano_addr,
  output logic [16:0] a_micro_data,b_micro_data,
  output logic [67:0] a_nano_data,b_nano_data
);
  (* ramstyle="M10K" *) logic [16:0] uRam[0:1023];
  (* ramstyle="M10K" *) logic [67:0] nRam[0:335];
  initial begin
    $readmemb("microrom.mem",uRam);
    $readmemb("nanorom.mem",nRam);
  end
  // Keep undefined out-of-range nano reads exactly as in original leaf.
  always_ff @(posedge clk) begin
    a_micro_data <= uRam[a_micro_addr];
    b_micro_data <= uRam[b_micro_addr];
    a_nano_data <= nRam[a_nano_addr];
    b_nano_data <= nRam[b_nano_addr];
  end
endmodule
