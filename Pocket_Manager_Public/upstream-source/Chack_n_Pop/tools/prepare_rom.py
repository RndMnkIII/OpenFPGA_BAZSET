"""Pack the owner's local MAME chaknpop.zip in exact existing MRA order.
No ROMs are distributed. Input ZIP members must match the known original CRCs.
"""
from pathlib import Path
import argparse, hashlib, zlib, zipfile, xml.etree.ElementTree as ET
root=Path(__file__).resolve().parent
EXPECTED_LEN=0x13000
EXPECTED_CRC=0xf0a3a2db
def packed(zip_path):
 mra=ET.parse(root/'source'/'mra'/"Chack'n Pop.mra").getroot()
 parts=mra.find("rom[@index='0']").findall('part')
 with zipfile.ZipFile(zip_path) as z:
  data=b''.join(z.read(p.attrib['name']) for p in parts)
  for p in parts:
   b=z.read(p.attrib['name'])
   actual=zlib.crc32(b)&0xffffffff
   if actual!=int(p.attrib['crc'],16):raise ValueError("Member CRC mismatch: "+p.attrib['name'])
 crc=zlib.crc32(data)&0xffffffff
 if len(data)!=EXPECTED_LEN or crc!=EXPECTED_CRC:raise ValueError(f"Packed image rejected: {len(data)} bytes CRC={crc:08X}")
 return data
if __name__=='__main__':
 p=argparse.ArgumentParser()
 p.add_argument('zip',type=Path,help='Owner supplied MAME chaknpop.zip')
 p.add_argument('output',type=Path,nargs='?',help='Local .rom destination; omit for check-only')
 a=p.parse_args()
 data=packed(a.zip)
 print(f"PACK CHECK PASS: {len(data)} bytes CRC32={zlib.crc32(data)&0xffffffff:08X} SHA256={hashlib.sha256(data).hexdigest()}")
 if a.output:
  a.output.parent.mkdir(parents=True,exist_ok=True)
  a.output.write_bytes(data)
  print(f"Local Pocket asset: {a.output}")
