#!/usr/bin/env python3
"""Wrap a mra-tools-c index-0 payload as the EXPRO02 Pocket EXP2 asset."""
import argparse, hashlib, json, os, pathlib, tempfile, xml.etree.ElementTree as ET
def sha(b): return hashlib.sha256(b).hexdigest()
def main():
 p=argparse.ArgumentParser()
 p.add_argument("--manifest",type=pathlib.Path,default=pathlib.Path(__file__).with_name("manifest.json"))
 p.add_argument("--mra",type=pathlib.Path,required=True)
 p.add_argument("--raw",type=pathlib.Path,required=True)
 p.add_argument("--output",type=pathlib.Path,required=True)
 a=p.parse_args()
 m=json.loads(a.manifest.read_text(encoding="utf-8"))
 root=ET.parse(a.mra).getroot(); sn=root.findtext("setname")
 row=next((x for x in m["variants"] if x["setname"]==sn),None)
 if row is None: raise SystemExit("MRA setname is not in the locked manifest")
 parts=root.findall("rom[@index='1']/part")
 if len(parts)!=1: raise SystemExit("Expected exactly one index-1 board selector")
 selector=int((parts[0].text or "").strip(),16)
 if selector!=row["metadata_byte"] or selector&0x30 or selector&15>8: raise SystemExit("MRA board selector does not match manifest")
 raw=a.raw.read_bytes()
 if len(raw)!=0xB00000: raise SystemExit("Raw MRA output must be exactly 0xB00000 bytes")
 header=bytes([0x45,0x58,0x50,0x32,selector,0x01,0,0,0,0xB0,0,0,0,0,0,0])
 result=header+raw
 if len(result)!=row["size"] or sha(result)!=row["sha256"]: raise SystemExit("EXP2 result failed exact length/SHA-256 validation")
 a.output.parent.mkdir(parents=True,exist_ok=True)
 if a.output.exists():
  if a.output.read_bytes()==result: print("Already present and verified"); return
  raise SystemExit("Refusing to overwrite different existing output")
 fd,tmp=tempfile.mkstemp(prefix=".expro02-",dir=str(a.output.parent))
 try:
  with os.fdopen(fd,"wb") as f: f.write(result); f.flush(); os.fsync(f.fileno())
  if pathlib.Path(tmp).read_bytes()!=result: raise SystemExit("Temporary write readback failed")
  os.replace(tmp,a.output)
 finally:
  if os.path.exists(tmp): os.unlink(tmp)
 if a.output.read_bytes()!=result: raise SystemExit("Final output readback failed")
 print("PASS",a.output,len(result),sha(result))
if __name__=="__main__": main()
