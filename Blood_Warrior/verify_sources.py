from pathlib import Path
import hashlib,json
p=Path(__file__).resolve().parent
for n,h in json.loads((p/'SOURCE_SHA256.json').read_text()).items():
    assert hashlib.sha256((p/n).read_bytes()).hexdigest()==h,n
print("PASS exact source and metadata SHA-256")
