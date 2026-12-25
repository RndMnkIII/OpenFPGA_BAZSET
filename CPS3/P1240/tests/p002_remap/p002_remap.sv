// Experimental standalone capacity-map decoder; not a production address map.
module p002_remap(input logic [26:0] vaddr, input logic [4:0] nbytes,
  output logic valid, output logic [1:0] bank, output logic [25:0] paddr);
logic [27:0] end_exclusive;
always_comb begin
  end_exclusive = {1'b0,vaddr} + {23'b0,nbytes};
  valid = 0; bank = 0; paddr = 0;
  if (nbytes != 0 && nbytes <= 16) begin
    if (vaddr >= 27'h2000000 && end_exclusive <= 28'h4400000) begin // gfx_pcm
      valid=1; bank=2'd0; paddr=26'(vaddr - 27'h2000000 + 27'h0000000);
    end
    else if (vaddr >= 27'h1000000 && end_exclusive <= 28'h1800000) begin // program
      valid=1; bank=2'd1; paddr=26'(vaddr - 27'h1000000 + 27'h0000000);
    end
    else if (vaddr >= 27'h7000000 && end_exclusive <= 28'h7800000) begin // character_primary
      valid=1; bank=2'd2; paddr=26'(vaddr - 27'h7000000 + 27'h0000000);
    end
    else if (vaddr >= 27'h0800000 && end_exclusive <= 28'h1000000) begin // character_shadow
      valid=1; bank=2'd1; paddr=26'(vaddr - 27'h0800000 + 27'h0800000);
    end
    else if (end_exclusive <= 28'h0080000) begin // bios
      valid=1; bank=2'd2; paddr=26'(vaddr - 27'h0000000 + 27'h0800000);
    end
    else if (vaddr >= 27'h0080000 && end_exclusive <= 28'h0100000) begin // main_ram
      valid=1; bank=2'd2; paddr=26'(vaddr - 27'h0080000 + 27'h0880000);
    end
    else if (vaddr >= 27'h0100000 && end_exclusive <= 28'h0180000) begin // sprite_ram
      valid=1; bank=2'd2; paddr=26'(vaddr - 27'h0100000 + 27'h0900000);
    end
    else if (vaddr >= 27'h7800000 && end_exclusive <= 28'h7880000) begin // command_snapshots
      valid=1; bank=2'd2; paddr=26'(vaddr - 27'h7800000 + 27'h0980000);
    end
  end
end
endmodule
