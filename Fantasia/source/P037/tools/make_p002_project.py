from pathlib import Path
import shutil,re,json,hashlib
p=Path.cwd()
r=p/'reference/APF_QIX_P036'
apf=p/'apf';apf.mkdir(exist_ok=True)
for src in sorted(r.iterdir()):
 if src.is_file() and not src.name.endswith('.REFERENCE_ONLY'):
  shutil.copy2(src,apf/src.name)
for name in ('microrom.mem','nanorom.mem'):
 src=p/'reference/B96'/name
 vendor=p/'reference/B96/vendor/fx68k'/name
 assert src.read_bytes()==vendor.read_bytes()
 shutil.copy2(src,p/name)
base=(p/'verification/logical_board_p002_files.f').read_text().splitlines()
extra=['rtl/expro02_pocket_sdram_engine.sv','rtl/expro02_pocket_sdram.sv','rtl/expro02_pocket_psram_phy.sv','rtl/expro02_pocket_clocks.sv','rtl/expro02_pocket_apf.sv','rtl/expro02_pocket_controls.sv','rtl/expro02_pocket_av.sv','core/core_top.sv']
sources=base+extra
assert len(set(sources))==len(sources)
assert all((p/f).is_file() for f in sources)
assert not any('verification/' in f for f in sources)
(p/'verification/physical_top_p002_files.f').write_text('\n'.join(sources)+'\n',encoding='utf-8')
qsf=(r/'ap_core.qsf.REFERENCE_ONLY').read_text(encoding='utf-8-sig')
lines=[]
removed=[]
for ln in qsf.splitlines():
 if re.match(r'\s*set_global_assignment\s+-name\s+(SYSTEMVERILOG_FILE|VERILOG_FILE|VHDL_FILE)',ln):
  removed.append(ln)
 elif 'PRE_FLOW_SCRIPT_FILE' not in ln:lines.append(ln.replace('GENERATE_RBF_FILE ON','GENERATE_RBF_FILE OFF'))
assert len(removed)>10 and all('application/' in x or 'core/core_top.sv' in x for x in removed),removed
lines+=['','# EXPRO02 P002 exact source list; ROM data is external to bitstream.',
        'set_global_assignment -name SEARCH_PATH reference/B96/vendor/fx68k',
        'set_global_assignment -name SEED 1','set_global_assignment -name NUM_PARALLEL_PROCESSORS 2']
lines+=['set_global_assignment -name SYSTEMVERILOG_FILE '+x for x in sources]
(p/'ap_core.qsf').write_text('\n'.join(lines)+'\n',encoding='utf-8')
shutil.copy2(r/'ap_core.qpf.REFERENCE_ONLY',p/'ap_core.qpf')
sha=lambda path:hashlib.sha256(path.read_bytes()).hexdigest()
assert all(sha(apf/f.name)==sha(f) for f in r.iterdir() if f.is_file() and not f.name.endswith('.REFERENCE_ONLY'))
print('Quartus candidate source-only:',len(sources),'arcade/platform files + vendor shell;',len(removed),'old game-specific entries excluded; exact APF bytes retained')
print('Pin assignments:',sum(x.startswith('set_location_assignment ') for x in lines))
