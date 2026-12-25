"""Dragon Gun Pocket P001 local ROM asset compiler (no proprietary assets included).

DECO74 descriptors derive from existing BAZSET FPGA table and the BSD-3-Clause
MAME decocrpt.cpp reference (Nicola Salmoria). Process lawfully obtained dumps
locally. Source archives and the MiSTer baseline are never changed.
"""
from __future__ import annotations
import argparse
from array import array
import hashlib
import json
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET
import zipfile
import zlib

from dvi_preprocess import decode_dvi

TABLE = Path(__file__).with_name("deco74_descriptor.hex")
TABLE_SHA256 = "59ad39a9c5e6b1513dcb4db06585703c20b110976ce7b06f237d33670e4544cb"
STREAM_SIZE = 0x1CD0000
STREAM_HASH = {
    "dragngun": "47a17d3d96dddd5713eb20d4c196231ef2530ee15a266f782490ab8d8dcffe43",
    "dragngunj": "7257ea16451b6e1b2ede98c49ddee1f42d5caec218cef950d28762a91bd54cd2",
}
# Japanese program lanes are the sole ROM content difference. Shared graphics,
# audio files may have different names but identical authenticated contents.
JP_PROGRAM_CRC = dict(zip(
    "4fb9cfea 2395efec 1539ff35 5b5c1ec2 6c6a4f42 2637e8a1 d780ba8d fbad737b".split(),
    "402a03f9 26822853 cc9e321b 5fd9d935 e213c859 f34c54eb 1b52364c 4c975f52".split()))
# CRC values are cross-checked by exact whole-image SHA256 below.
MASKS = (0xd556,0x73cb,0x2963,0x4b9a,0xb3bc,0xbc73,0xcbc9,0xaeb5,
         0x1e6d,0xd5b5,0xe676,0x5cc5,0x395a,0xdaae,0x2629,0xe59e)
PATTERNS = (
    (15,8,9,12,10,13,11,14,2,7,4,3,1,5,6,0),
    (12,10,11,9,8,15,14,13,6,0,3,5,7,4,2,1),
    (8,12,11,9,13,14,15,10,4,6,5,0,3,1,7,2),
    (8,9,10,13,11,15,14,12,5,4,0,7,2,6,1,3),
    (12,13,14,15,8,9,10,11,1,5,0,3,2,7,6,4),
    (14,15,13,8,12,10,11,9,1,2,7,6,4,3,0,5),
    (13,14,10,11,9,8,12,15,3,1,7,4,5,0,2,6),
    (9,8,14,10,15,11,13,12,6,0,5,2,4,1,3,7))
PACKED_HASH = (
    "45472b4877b6160c15543fb6f7ecfb3eb4750db7248c12fe41633f1a79da351c",
    "5eeb712069c56447802c99cfecfc80c8fa29d4f9f7d300873daddc647e4bb0d6",
    "a40a42bd44046f6803b36c60a970ebfbdf511ed5ff495073b875247ac8741aae",
)
def sha(data): return hashlib.sha256(data).hexdigest()

def validate_stream(raw, game):
    if len(raw) != STREAM_SIZE:
        raise ValueError(f"wrong MRA index-0 byte count {len(raw):#x}, expected {STREAM_SIZE:#x}")
    actual = sha(raw)
    if actual != STREAM_HASH[game]:
        raise ValueError(f"unrecognized {game} MRA stream SHA256 {actual}")

def load_descriptor(path=TABLE):
    raw = path.read_bytes()
    if sha(b"\n".join(raw.split())+b"\n") != TABLE_SHA256:
        raise ValueError("DECO74 descriptor hash mismatch")
    values = tuple(int(x,16) for x in raw.split())
    if len(values) != 2048 or any(x >= 1<<18 for x in values):
        raise ValueError("DECO74 descriptor count/range")
    if len({x & 2047 for x in values}) != 2048:
        raise ValueError("DECO74 descriptor addresses not a permutation")
    return values

def be_words(data):
    if len(data) % 2: raise ValueError("odd tile byte count")
    words = array("H")
    words.frombytes(data)
    if sys.byteorder == "little": words.byteswap()
    return words

def be_bytes(data):
    words = array("H",data)
    if sys.byteorder == "little": words.byteswap()
    return words.tobytes()

def bitswap(value, pattern):
    out = 0
    for bit in pattern: out = (out << 1) | ((value >> bit) & 1)
    return out

LO = tuple(tuple(bitswap(i,p) for i in range(256)) for p in PATTERNS)
HI = tuple(tuple(bitswap(i<<8,p) for i in range(256)) for p in PATTERNS)

def decode_tile_region(data, table):
    raw = be_words(data)
    if len(raw)%2048: raise ValueError("tile region not 4KiB aligned")
    decoded = array("H",[0])*len(raw)
    # Each descriptor encodes raw word within 4KiB block, XOR mask and permutation.
    prepared = tuple((d & 2047, MASKS[(d>>11)&15], LO[d>>15], HI[d>>15]) for d in table)
    for base in range(0,len(raw),2048):
        for i,(src,mask,lo,hi) in enumerate(prepared):
            value = raw[base+src]^mask
            decoded[base+i] = lo[value&255] | hi[value>>8]
    return decoded

def pack_words(words, planes):
    if len(words)%planes: raise ValueError("tile plane size mismatch")
    span=len(words)//planes
    out=array("H",[0])*len(words)
    for i in range(planes): out[i::planes]=words[i*span:(i+1)*span]
    return be_bytes(out)

def prepare_tiles(raw, table):
    if len(raw)!=0x540000: raise ValueError("unexpected raw tile region size")
    t0=decode_tile_region(raw[:0x20000],table)
    t1=decode_tile_region(raw[0x20000:0x140000],table)
    t2=decode_tile_region(raw[0x140000:],table)
    # Exact DECO74 loader mirror behavior, replacing holes after decryption.
    t1[0x40000:0x48000]=t0[:0x8000]
    t1[0x88000:0x90000]=t0[0x8000:]
    result=tuple(pack_words(t,n) for t,n in zip((t0,t1,t2),(2,2,4)))
    if tuple(map(sha,result)) != PACKED_HASH:
        raise ValueError("packed tiles did not match all three pinned MAME oracle hashes")
    return b"".join(result)

def lut_from_mra(mra):
    root = ET.parse(mra).getroot()
    element=root.find("rom[@index='3']/part")
    if element is None or not element.text: raise ValueError("MRA index 3 DVI LUT missing")
    return bytes.fromhex(element.text)

def assemble_mra(mra, romdir, game):
    """US B02 MRA recipe with CRC-based merged/split archive lookup and JP substitution."""
    root=ET.parse(mra).getroot()
    index=root.find("rom[@index='0']")
    if index is None: raise ValueError("MRA index 0 missing")
    paths=tuple(dict.fromkeys([romdir/(game+".zip"),romdir/"dragngun.zip"]))
    by_crc={}
    for p in paths:
        if p.is_file():
            with zipfile.ZipFile(p) as z:
                for entry in z.infolist():
                    by_crc.setdefault(f"{entry.CRC:08x}",[]).append((p,entry.filename))
    def part(element):
        if "name" not in element.attrib:
            return bytes.fromhex(element.text or "")*int(element.attrib.get("repeat","1"),0)
        crc=element.attrib["crc"].lower()
        if game=="dragngunj": crc=JP_PROGRAM_CRC.get(crc,crc)
        candidates=by_crc.get(crc)
        if not candidates: raise ValueError("missing ROM CRC "+crc)
        p,name=candidates[0]
        with zipfile.ZipFile(p) as z: b=z.read(name)
        off=int(element.attrib.get("offset","0"),0)
        length=int(element.attrib.get("length",str(len(b)-off)),0)
        if off+length>len(b): raise ValueError("ROM slice exceeds file")
        return b[off:off+length]
    chunks=[]
    for item in index:
        if item.tag=="part": chunks.append(part(item))
        elif item.tag=="interleave":
            n=int(item.attrib["output"])//8
            if n not in (2,4): raise ValueError("unsupported lane width")
            lanes=[None]*n
            for pt in item:
                mask=pt.attrib["map"]
                if len(mask)!=n or mask.count("1")!=1 or any(c not in "01" for c in mask):
                    raise ValueError("unsupported interleave map")
                i=n-1-mask.index("1")
                if lanes[i] is not None: raise ValueError("duplicate interleave lane")
                lanes[i]=part(pt)
            if any(x is None for x in lanes) or len({len(x) for x in lanes})!=1:
                raise ValueError("unequal or incomplete interleave lanes")
            data=bytearray(n*len(lanes[0]))
            for i,b in enumerate(lanes): data[i::n]=b
            chunks.append(bytes(data))
        else: raise ValueError("unsupported MRA element "+item.tag)
    raw=b"".join(chunks)
    validate_stream(raw,game)
    return raw

# Addresses in bytes. Physical placement matches the provisional four-chip
# Pocket backend router; separate DVI decoded address window is new.
MAP = (
    ("maincpu",0x000000,0x000000,"PSRAM1",0x000000,0x200000),
    ("soundcpu",0x200000,0x220000,"PSRAM1",0x220000,0x10000),
    ("tiles",0x210000,0x400000,"SDRAM",0x400000,0x540000),
    ("sprites",0x750000,0x940000,"SDRAM",0x940000,0x800000),
    ("dvi_raw",0xF50000,0x1300000,"SDRAM",0x1300000,0xC00000),
    ("oki1",0x1B50000,0x230000,"PSRAM1",0x230000,0x80000),
    ("oki2",0x1BD0000,0x2B0000,"PSRAM1",0x2B0000,0x80000),
    ("oki3",0x1C50000,0x330000,"PSRAM1",0x330000,0x80000))
def prepare(raw,game,lut,table):
    validate_stream(raw,game)
    assets={}
    manifest={"format":1,"set":game,"input_sha256":sha(raw),
              "address_units":"bytes; FPGA router uses word address = byte address / 2",
              "scope":"provisional P001 mapping; HDL integration must qualify",
              "regions":[]}
    def add(name, data, source, logical, device, physical, transform):
        assets[name+".bin"]=data
        manifest["regions"].append({"slot_id":len(manifest["regions"]),"name":name,"file":name+".bin","bytes":len(data),
            "source_stream_byte":source,"logical_byte":logical,"device":device,
            "physical_byte":physical,"transform":transform,"crc32":f"{zlib.crc32(data)&0xffffffff:08x}","sha256":sha(data)})
    for name,source,logical,device,physical,n in MAP:
        data=raw[source:source+n]
        transform="identity"
        if name=="tiles":
            data=prepare_tiles(data,table)
            transform="DECO74 + tile1 mirrors + 2/2/4 word-plane packing"
        add(name,data,source,logical,device,physical,transform)
    decoded=decode_dvi(assets["dvi_raw.bin"],lut)
    if len(decoded)!=0xC00000: raise ValueError("DVI decode output size mismatch")
    add("dvi_decoded",decoded,0xF50000,0x2000000,"PSRAM0",0x100000,
        "DVI authentic lane reconstruction; raw ARM view retained")
    manifest["total_rom_asset_bytes"]=sum(map(len,assets.values()))
    # In-chip overlap check and explicit capacity bounds. Mutable CPU/DVI RAM
    # regions remain uninitialized in the asset image and are managed by HDL.
    caps={"SDRAM":64<<20,"PSRAM0":16<<20,"PSRAM1":16<<20}
    for device in caps:
        rows=sorted((r["physical_byte"],r["physical_byte"]+r["bytes"])
                    for r in manifest["regions"] if r["device"]==device)
        if any(end>caps[device] for _,end in rows) or any(a[1]>b[0] for a,b in zip(rows,rows[1:])):
            raise ValueError("asset placement overlap/capacity "+device)
    return assets,manifest

def main():
    p=argparse.ArgumentParser(description=__doc__)
    group=p.add_mutually_exclusive_group(required=True)
    group.add_argument("--assembled",type=Path,help="verified index-0 MRA stream, not ZIP")
    group.add_argument("--romdir",type=Path,help="directory containing local merged/split ROM zips")
    p.add_argument("--set",choices=tuple(STREAM_HASH),required=True)
    p.add_argument("--mra",type=Path,help="verified B02 US MRA recipe and inline LUT")
    p.add_argument("--lut",type=Path,help="optional separate authentic 1024-byte DVI LUT")
    p.add_argument("--out",type=Path,required=True,help="new local-only output directory")
    a=p.parse_args()
    if a.out.exists(): p.error("--out already exists; refusing to overwrite")
    if a.romdir and not a.mra: p.error("--romdir requires --mra")
    if not a.lut and not a.mra: p.error("supply --mra or --lut")
    raw=a.assembled.read_bytes() if a.assembled else assemble_mra(a.mra,a.romdir,a.set)
    lut=a.lut.read_bytes() if a.lut else lut_from_mra(a.mra)
    assets,manifest=prepare(raw,a.set,lut,load_descriptor())
    a.out.mkdir(parents=True,exist_ok=False)
    for name,data in assets.items(): (a.out/name).write_bytes(data)
    (a.out/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
    print(f"PASS {a.set}: {len(assets)} local ROM assets, {manifest['total_rom_asset_bytes']} bytes")

if __name__=="__main__": main()






