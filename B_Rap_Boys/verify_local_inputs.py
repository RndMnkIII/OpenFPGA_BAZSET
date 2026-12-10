from pathlib import Path
import hashlib,json
root=Path(__file__).resolve().parent
for rel,expected in json.loads((root/"M15_SOURCE_SHA256.json").read_text()).items():
    p=root/rel
    assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==expected, "Missing or modified source: "+rel
print("PASS M15 active HDL and implementation dependency identities; no game inputs required.")
