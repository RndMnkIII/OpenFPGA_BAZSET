#!/usr/bin/env python3
"""Build VS. System Pocket ROM images from your own zips using the upstream MRAs.
Image = 256 config + 256 DIP area + 0x30000 ROM + 4 CRC bytes.  Usage: build_rom.py <mra_dir> <zip_dir> <out_dir>"""
import sys, zlib, zipfile, pathlib, re, xml.etree.ElementTree as ET
TARGET, ROM_LEN = 0x5A5A1234, 0x30100
def forge(data):
    tab=[zlib.crc32(bytes([i]),0xFFFFFFFF)^0xFFFFFFFF for i in range(256)]
    top={v>>24:i for i,v in enumerate(tab)}
    reg,idx=TARGET^0xFFFFFFFF,[]
    for _ in range(4):
        i=top[reg>>24]; idx.append(i); reg=((reg^tab[i])<<8)&0xFFFFFFFF
    reg,out=zlib.crc32(data)^0xFFFFFFFF,bytearray()
    for i in reversed(idx):
        out.append((reg^i)&0xFF); reg=tab[i]^(reg>>8)
    return data+bytes(out)
hexb=lambda e: bytes.fromhex("".join((e.text or "").split()))
def build(mra,zdir):
    root=ET.fromstring(re.sub(r'&(?!\w+;|#)','&amp;',mra.read_text(encoding="utf-8",errors="replace")))
    cfg,rom=b"",bytearray()
    for r in root.findall("rom"):
        if r.get("index")=="1": cfg=b"".join(hexb(p) for p in r.findall("part"))
        if r.get("index")!="0": continue
        zs=[zipfile.ZipFile(zdir/n) for n in r.get("zip").split("|") if (zdir/n).exists()]
        if not zs: raise ValueError("missing "+r.get("zip"))
        for p in r:
            if p.tag!="part": raise ValueError(f"unsupported <{p.tag}>")
            if p.get("name"):
                want=int(p.get("crc"),16)
                hit=next((z.read(i) for z in zs for i in z.infolist() if i.CRC==want),None)
                if hit is None: raise ValueError(f"{p.get('name')} crc {p.get('crc')} not in zip")
                off=int(p.get("offset","0"),0)
                rom+=hit[off:off+int(p.get("length",str(len(hit))),0)]
            else: rom+=hexb(p)*int(p.get("repeat","1"),0)
    if len(cfg)!=174: raise ValueError(f"config is {len(cfg)} bytes")
    if cfg[0]!=1 or cfg[2]==13: raise ValueError("not in this test (two-screen or bootleg board)")
    if len(rom)>ROM_LEN: raise ValueError(f"ROM too big for this test ({len(rom)//1024}K)")
    sw=root.find("switches")
    d=[int(x,16) for x in sw.get("default").split(",")] if sw is not None else []
    d=bytes((d+[0xFF]*4)[:4]+[0]*4)
    img=forge(cfg.ljust(256,b"\0")+d.ljust(256,b"\0")+bytes(rom).ljust(ROM_LEN,b"\0"))
    assert zlib.crc32(img)==TARGET and len(img)==0x30304
    return img
if __name__=="__main__":
    mdir,zdir,out=map(pathlib.Path,sys.argv[1:4]); out.mkdir(parents=True,exist_ok=True)
    for mra in sorted(mdir.glob("*.mra")):
        name=re.sub(r'[^A-Za-z0-9 _-]','',mra.stem.replace("&","and")).strip()
        try: (out/f"{name}.rom").write_bytes(build(mra,zdir)); print("OK  ",name)
        except (ValueError,OSError) as e: print("SKIP",mra.stem,"-",e)
