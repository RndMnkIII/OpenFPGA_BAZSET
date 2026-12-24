// SOURCE-ONLY PROPOSAL: board sequencer owns runtime reset/drain.
module p001_b02_sram_board_reset_gate(input wire clk,platform_reset,game_release,ioctl_download,output wire game_reset);
 // Registered: one clk later than the raw expression, glitch-free, and
 // breaks the loader/sequencer -> whole-game reset timing cone. The
 // sequencer's three-clock guard still precedes any ACK rephase.
 (* maxfan = 512 *) reg game_reset_q=1'b1;
 always @(posedge clk)game_reset_q<=platform_reset||!game_release||ioctl_download;
 assign game_reset=game_reset_q;
endmodule
