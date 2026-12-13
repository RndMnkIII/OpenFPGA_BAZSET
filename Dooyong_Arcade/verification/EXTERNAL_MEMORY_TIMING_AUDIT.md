# P004 external memory timing qualification plan
Status: source audit only; not a timing pass.

## 256 KiB asynchronous program SRAM
P004 uses dy_main_sram with 17-bit word address, fixed tagged read latency, paired byte download writes, and seven-cycle WE pulse. At 96 MHz each cycle is approximately 10.417 ns; seven cycles are 72.917 ns. The official Pocket SRAM part is AS6C2016-55BIN (55 ns access). The external chip is asynchronous; ordinary internal timing slack does not certify this interface.

Acceptance:
1. Audit post-fit address/control output delays, including all sram_a, sram_oe_n, sram_we_n, sram_ub_n, sram_lb_n pins. Audit input delays from all sram_dq pins to the dy_main_sram read_data receiving register and output data to the same pins. Account for PCB flight time and worst-case PVT.
2. Prove address-to-capture >= tAA + FPGA launch/output propagation + return/input propagation + PCB/uncertainty. Also prove OE-to-capture >= tOE and SRAM bus turnaround. Do not add a false path to make an external constraint disappear.
3. Verify WE low width, address setup/hold, data setup/hold and byte-enable timing at the actual pins for the 55ns device. Behavioral test measured >=55ns pulse in ideal simulation; physical timing must still be checked.
4. If timing margin insufficient, add one or more wait cycles in a separate candidate, not the currently fitted P004. Re-run the full SRAM model, APF ingress and actual Z80/68k boot probes. CPU wait logic must hold only relevant reads; preserve game speed if possible.

## SDRAM and CDC
Validate physical Pocket SDRAM part, clocks and phase relationship, controller command/data I/O timing, all pin assignments and the host-to-system asynchronous FIFO plus mailbox endpoints. The current P004 constraint file explicitly says SDRAM I/O and native video CDC endpoint audit pending; a successful standard STA is only an internal timing result, not full hardware qualification.
Capture actual fitter utilization, all STA setup/hold/clock reports, unconstrained paths and warnings. Do not mark timing PASS merely from STA command success.
