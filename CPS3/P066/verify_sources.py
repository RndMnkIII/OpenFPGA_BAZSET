"""Verify the preserved P066 input set; no synthesis or game data required."""
from pathlib import Path
import hashlib,json,re
root=Path(__file__).resolve().parent
p=root/'build-project/pocket_p066'
m=json.loads((root/'SOURCE_MANIFEST.json').read_text())
def check(base, entries):
 for n,h in entries.items():
  f=base/n
  if not f.is_file() or hashlib.sha256(f.read_bytes()).hexdigest()!=h:
   raise SystemExit(f'FAIL: {n}')
check(p,m['source_hashes'])
check(root,m['additional_build_dependency_hashes'])
q=(p/'ap_core.qsf').read_text()
paths=re.findall(r'(?m)^set_global_assignment -name (?:SYSTEMVERILOG_FILE|VERILOG_FILE|VHDL_FILE|QIP_FILE|SDC_FILE|SEARCH_PATH)\s+("?[^"\r\n]+"?)\s*$',q)
for n in paths:
 if not (p/n.strip().strip('"')).exists():raise SystemExit(f'FAIL: missing project path {n}')
print(f"PASS {len(m['source_hashes'])} original files, {len(m['additional_build_dependency_hashes'])} supplementary files, {len(paths)} QSF paths")

