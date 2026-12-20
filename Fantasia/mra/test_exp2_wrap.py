#!/usr/bin/env python3
"""ROM-free synthetic tests for the EXPRO02 EXP2 wrapper."""
import hashlib, json, pathlib, subprocess, sys, tempfile, xml.etree.ElementTree as ET
HERE=pathlib.Path(__file__).resolve().parent
WRAP=HERE/"exp2_wrap.py"
PAYLOAD_SIZE=0xB00000
SELECTOR=0x81
def digest(b): return hashlib.sha256(b).hexdigest()
def write_mra(p,selector):
 root=ET.Element("misterromdescription")
 ET.SubElement(root,"name").text="Synthetic wrapper fixture"
 ET.SubElement(root,"setname").text="synthetic"
 r1=ET.SubElement(root,"rom",index="1"); ET.SubElement(r1,"part").text=f"{selector:02X}"
 r0=ET.SubElement(root,"rom",index="0",zip="synthetic.zip")
 ET.SubElement(r0,"part",name="synthetic.bin",crc="00000000")
 ET.ElementTree(root).write(p,encoding="utf-8",xml_declaration=True)
def run(manifest,mra,raw,out):
 return subprocess.run([sys.executable,str(WRAP),"--manifest",str(manifest),"--mra",str(mra),"--raw",str(raw),"--output",str(out)],capture_output=True,text=True)
def main():
 with tempfile.TemporaryDirectory(prefix="expro02-exp2-synthetic-") as td:
  d=pathlib.Path(td); raw=d/"raw.rom"; mra=d/"synthetic.mra"; manifest=d/"manifest.json"; out=d/"synthetic.bin"
  body=bytes((i*37+11)&255 for i in range(PAYLOAD_SIZE))
  raw.write_bytes(body); write_mra(mra,SELECTOR)
  header=bytes([0x45,0x58,0x50,0x32,SELECTOR,0x01,0,0,0,0xB0,0,0,0,0,0,0])
  full=header+body
  manifest.write_text(json.dumps({"variants":[{"setname":"synthetic","metadata_byte":SELECTOR,"size":len(full),"sha256":digest(full)}]}),encoding="utf-8")
  p=run(manifest,mra,raw,out)
  assert p.returncode==0,(p.stdout,p.stderr)
  assert out.read_bytes()==full and out.stat().st_size==0xB00010
  print("PASS exact EXP2 header, payload length, SHA-256 and output readback")
  # A wrong board selector must fail before writing.
  badmra=d/"bad-selector.mra"; write_mra(badmra,0x82)
  p=run(manifest,badmra,raw,d/"bad-selector.bin")
  assert p.returncode!=0 and not (d/"bad-selector.bin").exists()
  print("PASS wrong board selector rejected")
  # A truncated raw payload must fail.
  short=d/"short.rom"; short.write_bytes(body[:-1])
  p=run(manifest,mra,short,d/"short.bin")
  assert p.returncode!=0 and not (d/"short.bin").exists()
  print("PASS truncated payload rejected")
  # A different expected hash must fail.
  badmanifest=d/"bad-hash.json"
  badmanifest.write_text(json.dumps({"variants":[{"setname":"synthetic","metadata_byte":SELECTOR,"size":len(full),"sha256":"0"*64}]}),encoding="utf-8")
  p=run(badmanifest,mra,raw,d/"bad-hash.bin")
  assert p.returncode!=0 and not (d/"bad-hash.bin").exists()
  print("PASS incorrect expected SHA-256 rejected")
  # Existing different data is never overwritten.
  conflict=d/"conflict.bin"; conflict.write_bytes(b"keep-me")
  p=run(manifest,mra,raw,conflict)
  assert p.returncode!=0 and conflict.read_bytes()==b"keep-me"
  print("PASS conflicting existing output preserved")
  print("SYNTHETIC_EXP2_WRAPPER_TESTS=5/5")
if __name__=="__main__": main()
