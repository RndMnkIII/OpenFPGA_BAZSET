// Standalone logical scheduler for CLOSED-PAGE BL4 SDR read-mask windows.
// For a READ accepted at R0 with CL=2/3, model captures at R0+CL..+CL+3.
// DQM observed two clocks earlier must be 00 on each beat. Keep mask window
// asserted from READ command through R0+CL+1 (inclusive). No other command
// can overlap that interval except NOP. Write mode is SINGLE write only.
// This is not actual pad-capture/phase, CKE, chip-select or board qualification.
module b46_sdr_xs_window #(
 parameter integer CL=3,
 parameter longint unsigned MEM_HZ=125_760_000
)(
 input logic clk,rst,cs_n,
 input logic [2:0] cmd_n,
 input logic [12:0] addr,
 input logic dq_oe,
 input logic [1:0] dqm,
 output logic read_window,write_window,
 output logic pin_cs_n,
 output logic [2:0] pin_cmd_n,
 output logic [12:0] pin_addr,
 output logic valid
);
 logic [CL:0] tail;
 wire read_cmd=!cs_n&&cmd_n==3'b101;
 assign read_window=!rst&&(read_cmd||tail[0]);
 assign write_window=!rst&&dq_oe;
 always_ff @(posedge clk)begin
  if(rst)tail<=0;
  else if(read_cmd)tail<='1;
  else tail<={1'b0,tail[CL:1]};
 end
 b31_xs_shared_mask_adapter #(.MEM_HZ(MEM_HZ)) adapter(
  .cs_n,.cmd_n,.addr,.read_mask_window(read_window),.write_data_window(write_window),
  .write_dqm(dqm),.pin_cs_n,.pin_cmd_n,.pin_addr,.valid);
 initial if(CL!=2&&CL!=3)$fatal(1,"unsupported CL");
endmodule
