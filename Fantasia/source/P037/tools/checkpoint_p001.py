from pathlib import Path
import hashlib,json,re
P=Path.home()/'Desktop/MisterCores/BAZSET/EXPRO02_Pocket/P001'
V=P/'verification'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
def report(p):
 b=p.read_bytes();return b.decode('utf-16') if b[:2] in (bytes([255,254]),bytes([254,255])) else b.decode('utf-8-sig')
def dump(p,x):p.write_text(json.dumps(x,indent=2)+'\n',encoding='utf-8')
names=['history_sim.log','bitmap_sim.log','bitmap_pair_fast_sim.log','bitmap_serial_sim.log','bitmap_serial_fast_sim.log','bitmap_latency_2.log','bitmap_latency_3.log','bitmap_latency_4.log','bitmap_burst_sim.log','bitmap_burst_phy_sim.log','asset_parser_sim.log','memory_fabric_sim.log','memory_fabric_retry_sim.log','fabric_verilator.log','asset_verilator.log','original_core_verilator.log','adapted_core_verilator.log','logical_board_width_fixed_verilator.log']
assert all((V/f).is_file() for f in names)
for f in ['history_sim.log','bitmap_sim.log','bitmap_pair_fast_sim.log','bitmap_serial_fast_sim.log','bitmap_burst_sim.log','bitmap_burst_phy_sim.log','asset_parser_sim.log','memory_fabric_retry_sim.log']:
 assert 'PASS' in report(V/f)
assert 'DEADLINE FAIL' in report(V/'bitmap_serial_sim.log')
assert 'DEADLINE FAIL' in report(V/'bitmap_latency_4.log')
assert 'FATAL' in report(V/'memory_fabric_sim.log')
source={f:sha(P/f) for f in (V/'logical_board_files.f').read_text().splitlines()}
dump(V/'P001_LOGICAL_BOARD_SOURCE_LOCK.json',source)
tests={f:sha(V/f) for f in names}
tb={str(f.relative_to(P)).replace('\\','/'):sha(f) for f in sorted(V.glob('tb*.sv'))}
dump(V/'P001_CHECKPOINT.json',{'state':'LOGICAL_BOARD_LINT_PASS_PHYSICAL_PORT_PENDING','b96_source_lock':sha(P/'reference/B96/SOURCE_LOCK.json'),'logical_board_source_lock':sha(V/'P001_LOGICAL_BOARD_SOURCE_LOCK.json'),'test_logs':tests,'testbenches':tb,'mra_variants':34,'board_modes':9,'target_M10K':308,'estimated_retained_game_M10K':209,'verified_fit':False,'verified_pocket_boot':False,'physical_phy_verified':False,'quartus_launched':False})
ledger=P/'docs/DEVELOPMENT_LEDGER.md'
with ledger.open('a',encoding='utf-8') as f:f.write('''
## P001 logical-board checkpoint
- History/PSRAM1 bridge maps exact B96 logical DDR aperture into 131072 halfwords; synthetic 196 logical reads, 792 halfword requests, last-address write, incorrect count/address failures. Physical history burst deadline not yet proven; first serial implementation is functional only.
- Bitmap cache correctness: 1026 pixel checks incl. concurrent writes, forward/reverse row order and masks. Initial ideal pair model 1218 stressed clocks; serial hardware-width integration initial 3154 clocks FAIL vs native 3069. Optimized request bypass/chaining reduces to 2594 with short abstract delay, but delay counter 2/3/4 yields 3154/3714/4274 clocks FAIL. Preserve those tests. Segmented 8-pair burst cache + physical-width adapter provides 1314 clocks with 48 CPU writes, 1026 raster checks and 1590 synthetic halfword responses, 148 commands. Model uses four-cycle command wait and successive halfword beats; real WAIT/refresh, timing/pins and CPU stall/graphics parity remain open. 1755 modeled clocks of line margin, NOT actual hardware proof.
- Memory fabric routes exact FG/BG bitmap range to PSRAM0 and Zip auxiliary / ROM to SDRAM. First held-request bench false duplicate due sampling ACK counter before its retirement edge; original failure saved. Corrected bench waits ACK low before baselining, PASS masked coherence, held request and boundary routing. No RTL change for fixture bug.
- Fixed P001 EXP2 one-slot parser: 16-byte header + 0xB00000-byte payload; exact B96 MRA metadata, no game data in source/tests. Synthetic 65544-byte fixture crosses 64 KiB, verifies little-endian ioctl halfwords, last-word/end coincidence, wait, rejects invalid magic/mode/truncation/address. Full 11 MiB actual APF physical SPI and every target game still NOT RUN. Payload/body builder and metadata/APF slot ABI need integration.
- Adapted B96 core only exposes existing prep_go/source row; byte-reversible verification. Baseline and adapted game core lint 189 warnings each, 0 errors, same warning classes. Platform memory fabric and asset parser standalone Verilator lint zero errors/warnings. Logical board instantiates original game+downloader+clear+owner and new fabric/parser; exact filelist locked; final lint zero errors, 195 warnings (189 game warnings, others from old helper modules), two new width warnings fixed. Important: lint is not integrated full-memory simulation. No APF pins, clock/physical PHY or audio/video final integration, no Quartus, no test pack.
- Next: verify actual Pocket PSRAM page/burst/WAIT device controller (both banks) + SDRAM bridge and clock constraints; full start/load/clear/prime/CPU reset and repeated reload/power loss behavior; APF actual physical SPI, mailbox and slot size regressions; all-board-mode ROM builder and real owner-ROM parity; native scaler orientation (no MiSTer rotation), I2S/audio, controller/DIP metadata, measured resource mapping and route/STA. High scores deliberately not wired yet.
''')
print('Recorded P001 checkpoint with',len(source),'logical board source inputs and',len(tests),'test/log hashes; no Quartus/boot claim.')
