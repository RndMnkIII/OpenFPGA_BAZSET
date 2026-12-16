"""GPL-3.0: offline equivalent of upstream sprite download transform."""
import argparse, csv, sys, xml.etree.ElementTree as ET
from predecode_pens import repack_pens
from pathlib import Path
ROOT=Path(__file__).resolve().parent
BASE=(0x100000,0x100000,0x200000,0x200000,0x200000,0x200000)
SIZE=(0x200000,0x100000,0x400000,0x200000,0x800000,0x200000)
def profiles():
    with (ROOT/'profiles.csv').open() as f:
        return {g:(layout,half,inv) for g,layout,half,inv in
                (map(int,row) for row in csv.reader(f) if row)}
def swizzle(word,half):
    h=int(word>=half)
    w=word-half if h else word
    return (((w & 0x3fffe0)<<1)|((w & 16)<<1)|((w & 7)<<2)|(h<<1)|((w>>3)&1)) & 0x7fffff
def prepack(raw,game):
    layout,half,inv=profiles()[game]
    base=BASE[layout]
    end=min(len(raw),base+SIZE[layout])
    if len(raw)%2 or end<=base: raise ValueError('Expected complete even-sized index-0 image')
    out=bytearray(raw[:base])
    # Preserve upstream write order, including padding within the hardware's
    # defined transform window, and restore subsequent regions in source order.
    out.extend(bytes(len(raw)-len(out)))
    for i in range(base,end,2):
        dst=base+2*swizzle((i-base)//2,half)
        if dst+2>len(out): out.extend(bytes(dst+2-len(out)))
        a,b=raw[i],raw[i+1]
        out[dst]=a^(255 if inv else 0)
        out[dst+1]=b^(255 if inv else 0)
    out[end:len(raw)]=raw[end:]
    return bytes(out)
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('mra',type=Path)
    ap.add_argument('zip',type=Path)
    ap.add_argument('output',type=Path)
    args=ap.parse_args()
    root=ET.parse(args.mra).getroot()
    game=int(root.find("rom[@index='1']/part").text.strip(),16)
    from mra import build_image
    raw=build_image(args.mra,args.zip)
    data=prepack(raw,game)
    layout,half,_=profiles()[game]
    data=repack_pens(data,layout,half)
    sw=root.find("switches").get("default","FF,FF,FF,00").split(",")
    dips=[int(x,16) for x in sw]
    while len(dips)<4:dips.append(0)
    header=b"ST69"+bytes([game,*dips[:3],dips[3]&1,0,0,0])
    if len(data)>0x1f00000: raise ValueError('Image overlaps reserved CPU tail RAM')
    if len(data)%4: raise ValueError("ROM container must align to 32-bit words")
    args.output.write_bytes(header+data)
    print(f'game={game} raw={len(raw)} packed={len(data)}')
if __name__=='__main__': main()

