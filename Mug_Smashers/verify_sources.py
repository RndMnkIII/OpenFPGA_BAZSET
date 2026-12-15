from pathlib import Path
import json,hashlib
p=Path(__file__).resolve().parent
m=json.loads((p/'P012_SOURCE_SHA256.json').read_text())
for n,h in m.items():
 assert hashlib.sha256((p/'source'/n).read_bytes()).hexdigest()==h,n
print(f'PASS {len(m)} exact FPGA source/dependency hashes')
