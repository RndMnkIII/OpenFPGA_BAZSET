#!/usr/bin/env python3
"""Restore exact independently available Analogue template IP files and verify all P069R source hashes."""
from pathlib import Path
import argparse,csv,hashlib,json,urllib.request
root=Path(__file__).resolve().parent
parser=argparse.ArgumentParser()
parser.add_argument("--template-dir",type=Path,help="Optional local checkout of the pinned official template")
args=parser.parse_args()
ext=json.loads((root/"EXTERNAL_TEMPLATE_FILES.json").read_text(encoding="utf-8"))
for f in ext["files"]:
    dst=root/f["path"]
    if not dst.exists():
        if args.template_dir:
            data=(args.template_dir/f["template_path"]).read_bytes()
        else:
            url="https://raw.githubusercontent.com/open-fpga/core-template/"+ext["commit"]+"/"+f["template_path"]
            with urllib.request.urlopen(url,timeout=30) as response:
                data=response.read()
        if hashlib.sha256(data).hexdigest()!=f["sha256"]:
            raise SystemExit("Template file hash mismatch: "+f["path"])
        dst.parent.mkdir(parents=True,exist_ok=True)
        dst.write_bytes(data)
    if hashlib.sha256(dst.read_bytes()).hexdigest()!=f["sha256"]:
        raise SystemExit("Template file hash mismatch: "+f["path"])
with (root/"P069R_SOURCE_LOCK.csv").open(encoding="utf-8-sig",newline="") as stream:
    rows=list(csv.DictReader(stream))
if len(rows)!=75: raise SystemExit("Unexpected lock file count")
for r in rows:
    f=root/r["relative_path"]
    if not f.is_file() or hashlib.sha256(f.read_bytes()).hexdigest()!=r["sha256"].lower():
        raise SystemExit("Source lock mismatch: "+r["relative_path"])
print("PASS: 75/75 exact P069R source inputs, including 4 pinned template IP files.")
