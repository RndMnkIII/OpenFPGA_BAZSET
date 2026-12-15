from pathlib import Path
from hashlib import sha256
import json
r=Path(__file__).resolve().parent
for k,v in json.loads((r/"SOURCE_SHA256.json").read_text()).items():
    assert sha256((r/"source"/k).read_bytes()).hexdigest()==v,k
print("Exact tested FPGA source inputs verified")
