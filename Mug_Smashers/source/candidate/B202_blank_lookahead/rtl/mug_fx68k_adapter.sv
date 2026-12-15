// 68000 adapter, nominal effective 12 MHz using alternating 24 MHz phases.
// Pause gating is not enabled here until transaction-safe pause validation.
module mug_fx68k_adapter #(parameter integer SYS_HZ=60000000)(
 input logic clk,rst,
 input logic [15:0] rdata,
 input logic fabric_dtack_n,
 input logic [2:0] ipl_n,
 output logic [23:0] addr,
 output logic [15:0] wdata,
 output logic as_n,uds_n,lds_n,rw,iack,
 output logic [2:0] iack_level,
 output wire diag_phi1,diag_phi2,diag_halted,diag_cpu_reset,
 output wire [2:0] diag_fc
);
 logic phase_ce,phase;
 logic fc0,fc1,fc2;
 wire halt_out_n,reset_out_n;
 assign diag_phi1=phase_ce&&!phase;
 assign diag_phi2=phase_ce&&phase;
 assign diag_halted=!halt_out_n; assign diag_cpu_reset=!reset_out_n;
 assign diag_fc={fc2,fc1,fc0};
 logic [23:1] eab;
 baz_rational_ce #(.CLK_HZ(SYS_HZ),.RATE_HZ(24000000)) phases(clk,rst,phase_ce);
 always_ff @(posedge clk) begin
   if(rst) phase<=0;
   else if(phase_ce) phase<=~phase;
 end
 assign addr={eab,1'b0};
 assign iack=!as_n && fc0 && fc1 && fc2;
 assign iack_level=eab[3:1];
 // Use VPA for autovector cycles; never assert DTACK simultaneously.
 fx68k cpu(.clk(clk),.HALTn(1'b1),.extReset(rst),.pwrUp(rst),
 .enPhi1(phase_ce&&!phase),.enPhi2(phase_ce&&phase),.eRWn(rw),.ASn(as_n),
 .LDSn(lds_n),.UDSn(uds_n),.E(),.VMAn(),.FC0(fc0),.FC1(fc1),.FC2(fc2),
 .BGn(),.oRESETn(reset_out_n),.oHALTEDn(halt_out_n),.DTACKn(iack?1'b1:fabric_dtack_n),.VPAn(!iack),
 .BERRn(1'b1),.BRn(1'b1),.BGACKn(1'b1),.IPL0n(ipl_n[0]),.IPL1n(ipl_n[1]),
 .IPL2n(ipl_n[2]),.iEdb(rdata),.oEdb(wdata),.eab(eab));
endmodule
