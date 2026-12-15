from pathlib import Path
import zipfile,zlib,json,sys,hashlib,argparse
ROOT=Path(__file__).resolve().parent
def build(src,out,setname):
    layout=json.loads((ROOT/'rom_layouts.json').read_text())[setname]
    payload=bytearray(0x30020)
    with zipfile.ZipFile(src) as z:
        files={ (i.CRC,i.file_size):i for i in z.infolist() if not i.is_dir()}
        for entry in layout:
            key=(int(entry['crc'],16),entry['size'])
            if key not in files:raise ValueError('Missing or wrong CRC: '+entry['name']+' '+entry['crc'])
            data=z.read(files[key])
            assert len(data)==key[1] and zlib.crc32(data)==key[0]
            a=entry['address'];payload[a:a+len(data)]=data
    profile=['mystston','myststono','myststonoi'].index(setname)
    image=bytes([profile,0xfb,0x1f,0])+payload
    image+=zlib.crc32(image).to_bytes(4,'big')
    assert len(image)==0x30028
    out.parent.mkdir(parents=True,exist_ok=True);out.write_bytes(image)
    print(setname,len(layout),'CRC-verified ROM parts;',len(image),'bytes;',hashlib.sha256(image).hexdigest())
    return image
if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('source',type=Path);ap.add_argument('output',type=Path);ap.add_argument('--set',default='mystston',choices=['mystston','myststono','myststonoi']);ap.add_argument('--sim-hex',type=Path)
    a=ap.parse_args();b=build(a.source,a.output,a.set)
    if a.sim_hex:a.sim_hex.write_text('\n'.join(f'{v:02x}' for v in b)+'\n')
