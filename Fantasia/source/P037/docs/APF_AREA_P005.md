# P005 APF datatable memory area study (isolated)

P005 source was locked and remains unmodified. Candidate: APF_AREA_P005_STUDY/rtl/expro02_pocket_apf.sv (identical module/ports/command ABI). Base SHA256 7C3056A8048BB7CEF5A40042372C5F6E11489966DBDB7E4AF3DB60FE1E56C5ED; candidate SHA256 48766086AD0531AE3710FDE9965F005DAAA7ECECD3B3789C2A6BB85CD8175FCF. Reproduce delta with make_apf_area.py (guarded single replacements from P005). The reference source is marked .REFERENCE and must not be compiled alongside the candidate.

## Rationale and safe timing

P005 MAP APF self 1556 ALUT / 2547 register estimate; datatable 64x32 bits had an asynchronous read and inferred large register array/read mux, not block RAM. Change just datatable storage to a synchronous host-clock single-port read-first array with a registered prefetch of current slot address and ramstyle M10K hint. Keep the full 64x32 capacity, writes, 64-bit resettable valid bitmap, zero for invalid/unwritten/out-of-range, and external addresses unchanged. Do not reset array contents (valid bitmap invalidates all contents coherently on config reset).

APF physical io_bridge_peripheral in the frozen vendor reference captures the address first and waits through ST_READ_0 (4 host cycles) before sampling bridge_rd_data, and pmp_rd pulse follows that sample. A registered read one host edge after new address is therefore safe on this interface. The command/DIP and other mailbox decode remains combinational/current-address. Standalone arbitrary immediate combinational datatable reads with zero address setup time are no longer equivalent; physical SPI timing provides the required setup, and direct host model tests must present datatable address for at least one host edge. No SPI pin logic or vendor source was modified.

## A/B and integrated regression

Both unchanged P005 and area candidate ran exactly the same tb_apf_table_spi.sv model via the vendor-derived Icarus syntax-only shim; see APF_AREA_ORIGINAL_SIM.log and APF_AREA_CANDIDATE_SIM.log. Identical finish timestamp 5838855462 ps and both PASS:
- all 64 datatable locations read zero before write, then filled, read reverse order, overwritten odd entries, read permuted order, cross-region mailbox alternation, invalid out-of-range write/read no alias, full POR invalidation, last entry re-write and adjacent unwritten read.
- 2 full distinct 8192-byte synthetic payload SPI sessions, 3000-cycle memory stall max occupancy 52, pointer wrap, exact parser/halfword sequencing.
- DIP shadow/pulse/update persistence, reset-enter and valid reload, short lock loss fail-closed, wrong slot/size rejection, truncation/bad offset/overflow fail-closed, delayed start and admission timeout/retry.
- Candidate against P005 integrated logical board protocol fixture (unchanged other files, external study filelist): APF_AREA_BOARD_PROTOCOL.log PASS three loads, 24 image words, 12 clears, 1536 prime halfwords, malformed fail-closed + POR recovery, same timestamp as P005.
- Candidate Verilator lint 0 errors, only unchanged intentional SYNCASYNCNET clock_ok warning; APF_AREA_VERILATOR.log.
- No ROMs, Quartus launch, or hardware tests.

## Area proxy and merge recommendation

2048 storage bits moved from asynchronous register array to intended one M10K (actual synthesis inference must be checked). New registered 32-bit prefetch is at most 32 external FF, often in RAM output, so structural upper bound ~2016 register reduction. Original 64-to-1 per-bit read mux has 32*63=2016 binary 2:1 mux equivalents, now memory native read path eliminates this logic; no claim of exact ALUT/ALM reduction because synthesis packing, LUT fan-in and write decode are device dependent. Valid bitmap and output decode unchanged. Expected one additional M10K consumed; actual post-MAP block count required. If parent merges to next candidate, retain source hash and rerun physical APF SPI and integrated logical board regression. P005 untouched.

