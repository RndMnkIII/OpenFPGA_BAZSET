# P003 — common white-screen regression

User hardware report: all eight P001/P002 games start to a solid white screen.

## Reproduction (actual Z80 and VDP HDL)
- Reused original VHDL board, T80 CPU, VDPs, mapper and RAM semantics in GHDL.
- Simulation uses CPU-visible synchronous ROM and portable RAM models. Original Verilog MC8123 is modeled by an exhaustive 131072-combination lookup generated with Icarus. Audio and unused cheat/other decryption blocks are unbound and not qualified.
- Original P002 dbr=0: bootloader_n=1 and cart_memory_selected=0 causes irom_D_out=FF. ROM address 0000 points to F3, but CPU receives FF. CPU repeatedly executes RST 38 at PC 0038. Full native frame is exactly 49152 white pixels, zero color changes.
- P003 dbr=1: active image is always present when reset releases; existing load-complete/error gate still prevents premature execution. Same ROM and bench: CPU receives F3, ED, 56, advances through real startup code. All eight games passed first opcode and varied PC checks. The two MC8123 games require actual decryption and both passed.
- Tetris executed original I/O port FB write 98. Original ROM startup delays mean the initial 50 ms remain white even after valid CPU execution, so full attract screen verification requires longer runs.
- Long Slap Shooter test started to observe subsequent VDP initialization and active pixels.

## Gate
verify_boot_fix.py verifies old full-white frame + discarded ROM, all eight CPU fetch sequences, and Tetris I/O write. P003 synthesis starts only after that gate passes. Hardware gameplay remains unverified. P003 includes P002 rotation corrections. No upstream source changes.

## Prevent recurrence
A successful byte-loading test, syntax check or fitter is not a boot qualification. Verify first instruction actually delivered to CPU, cartridge visibility, real execution, and VDP register write with real ROM before claiming a core boots. Preserve original reset and cart-present signal semantics.

## Additional video evidence
- Synthetic original Z80 diagnostic writes both VDPs' register 7 backdrop to green via BB/BF. Actual HDL rendered 49152 pixels with WHITE=0 BLACK=0, proving VDP responds to CPU writes after the fix. It is a synthetic test, not gameplay.
- MAME reference first varied frames: Transformer 84, Slap Shooter 94, Tetris 92, Opa Opa 105. These delays explain why short 2-10-frame native tests remain blank. Opa Opa actual HDL executed original PSG writes and FB register write at ~31 ms. Full 1.5s+ attract-mode comparison still open.


## P003 build and private package
Fitter successful: 5092/18480 ALMs (28%); static timing minimum slack +0.119 ns; assembly and compressed conversion successful. Verified private test ZIP on Desktop: BAZSET_SegaSystemE_Pocket_P003_EXPERIMENTAL_PrivateTest.zip (1725972 bytes), all eight ROM payload hashes checked. Full attract-mode and physical Pocket gameplay remain pending.
