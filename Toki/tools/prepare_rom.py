"""Pack user-supplied original Toki ROM ZIPs for Pocket P003.
No download, no bundled ROM data. CRC validation uses the locked MRA manifests."""
from pathlib import Path
import sys, argparse, hashlib, zlib, zipfile, xml.etree.ElementTree as ET
from char_codec_p003 import encode_image
P=Path(__file__).resolve().parent
B=P/'apf/src/fpga/game/hardware/T1357_FAST_ROM_RESTART_SAFE'
p=argparse.ArgumentParser()
p.add_argument('region',choices=['world','japan'])
p.add_argument('archives',nargs='+',type=Path)
p.add_argument('--output',type=Path)
p.add_argument('--compare',type=Path)
a=p.parse_args()
m=B/('Toki (World) - T1357 PRIVATE TEST.mra' if a.region=='world' else 'JuJu Densetsu (Japan) - T1357 PRIVATE TEST.mra')
zips=[zipfile.ZipFile(z) for z in a.archives]
def part(e):
 crc=int(e.get('crc'),16) if e.get('crc') else None
 if crc is None:return bytes.fromhex(e.text.strip())*int(e.get('repeat','1'),0)
 matches=[(z,i) for z in zips for i in z.infolist() if i.CRC==crc and not i.is_dir()]
 assert matches,f"Missing original chip {e.get('name')} CRC {crc:08x}"
 z,i=matches[0];data=z.read(i)
 assert zlib.crc32(data)==crc
 return data
r=ET.parse(m).getroot().find("rom[@index='0']")
out=bytearray()
for e in r:
 if e.tag=='part':out+=part(e)
 elif e.tag=='interleave':
  assert e.get('output')=='16'
  data={x.get('map'):part(x) for x in e}
  assert set(data)=={'01','10'} and len(data['01'])==len(data['10'])
  b=bytearray(len(data['01'])*2);b[::2]=data['01'];b[1::2]=data['10'];out+=b
 else:raise ValueError(e.tag)
assert len(out)==2949632,len(out)
assert int.from_bytes(out[:4],'big')==0x0006c000
pc=int.from_bytes(out[4:8],'big');assert pc<0x60000 and pc%2==0
if a.compare:assert bytes(out)==a.compare.read_bytes(),'Existing image mismatch'
raw_sha=hashlib.sha256(out).hexdigest()
out=encode_image(bytes(out))
if a.output:
 assert not a.output.exists(),'Refuse to overwrite'
 a.output.parent.mkdir(parents=True,exist_ok=True)
 a.output.write_bytes(out)
print(a.region,'validated original SHA256',raw_sha,'P003 encoded',len(out),'bytes',hashlib.sha256(out).hexdigest(), 'PC',hex(pc))
