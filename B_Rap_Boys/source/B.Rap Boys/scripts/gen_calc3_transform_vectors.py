#!/usr/bin/env python3
"""Generate transform vectors from the actual B.Rap CALC3 ROM and pinned MAME tables."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "docs/mame/kaneko_calc3.cpp"
ROM = ROOT / "sim/roms/calc3_rom.bin"
OUT = ROOT / "sim/calc3_decrypt_tb/vectors.hex"
MANIFEST = ROOT / "docs/calc3_table_manifest.csv"

EXTRA=[0x14,0xf0,0xf8,0xd2,0xbe,0xfc,0xac,0x86,0x64,0x08,0x0c,0x74,0xd6,0x6a,0x24,0x12,0x1a,0x72,0xba,0x48,0x76,0x66,0x4a,0x7c,0x5c,0x82,0x0a,0x86,0x82,0x02,0xe6]
EXTRA2=[0x2f,0x04,0xd1,0x69,0xad,0xeb,0x10,0x95,0xb0,0x2f,0x0a,0x83,0x7d,0x4e,0x2a,0x07,0x89,0x52,0xca,0x41,0xf1,0x4f,0xaf,0x1c,0x01,0xe9,0x89,0xd2,0xaf,0xcd]

def parse_keys(text):
    marker="static const int16_t f_calc3_keydata[0x100][0x40] ="
    s=text.index(marker)+len(marker); s=text.index("{",s)
    depth=0
    for e,ch in enumerate(text[s:],s):
        depth += (ch=="{")-(ch=="}")
        if depth==0: break
    rows=re.findall(r"\{([^{}]+)\}",text[s:e+1],re.S)
    keys=[]
    for row in rows:
        toks=re.findall(r"(?<![\w])(?:-1|0x[0-9a-fA-F]+|\d+)",row)
        vals=[-1 if t=="-1" else int(t,0) for t in toks]
        if len(vals)==64: keys.append(vals)
    assert len(keys)==256
    return keys
def rot8(v,b):
    b &= 7
    return v & 0xff if b==0 else ((v<<b)|(v>>(8-b))) & 0xff

def transform(src,key,inline_dat,i,size,sub,alt,shift,inline_mode):
    pos=i%size if size else 0
    group=(i//size)&1 if size else 0
    ex=EXTRA[pos>>1] if size and (pos>>1)<len(EXTRA) else 0
    ex2=EXTRA2[pos>>1] if size and (pos>>1)<len(EXTRA2) else 0
    d=src
    if not inline_mode:
        if sub==1: d=(d+key)&0xff if i&1 else (d-key)&0xff
        elif sub==2: d=(d-key)&0xff if i&1 else (d+key)&0xff
        elif sub==3: d=(d-key)&0xff
        if alt in (0,3): d=rot8(d,shift if i&1 else 8-shift)
        elif alt==1: d=rot8(d,8-shift)
        elif alt==2: d=rot8(d,shift)
    elif sub==3 and alt==0:
        d=(src-inline_dat)&0xff
        if not(pos&1): d=(d-ex)&0xff
    elif not group:
        if pos&1: d=rot8((src-inline_dat)&0xff,shift)
        else:
            d=(src+inline_dat+ex)&0xff if sub==2 else (src-inline_dat-ex)&0xff
            d=rot8(d,8-shift)
    else:
        if not(pos&1): d=rot8((src-inline_dat)&0xff,shift)
        else:
            d=(src+ex2)&0xff if sub==2 else (src-ex2)&0xff
            d=rot8(d,8-shift)
    return d,ex,ex2,group,pos
def pack(inline_mode,sub,alt,shift,i,group,pos,src,key,ind,ex,ex2,want):
    fields=[(inline_mode,1),(sub,2),(alt,2),(shift,4),(i&1,1),(group,1),(pos&1,1),
            (src,8),(key,8),(ind,8),(ex,8),(ex2,8),(want,8)]
    v=0
    for x,w in fields: v=(v<<w)|(x&((1<<w)-1))
    return f"{v:015x}"

def main():
    rom=ROM.read_bytes(); keys=parse_keys(SRC.read_text(encoding="utf-8"))
    n=rom[0]; off=0; base=1; vectors=[]; rows=[]
    for tab in range(n):
        bso=rom[base+off]; mode=rom[base+off+1]; flags=rom[base+off+2]; keyid=rom[base+off+3]
        shift=(flags>>4)&0xf; sub=flags&3; alt=(flags>>2)&3
        inline_size=max(0,bso-3); inline_base=base+off+4
        q=base+off+bso+1; length=rom[q]|(rom[q+1]<<8); data=q+2
        rows.append((tab,off,bso,mode,flags,keyid,length,inline_size))
        if length:
            assert inline_size or keys[keyid][0] != -1, (tab,keyid)
            for i in range(length):
                src=rom[data+i]
                ind=rom[inline_base+(i%inline_size)] if inline_size else 0
                kval=0 if inline_size else keys[keyid][i&0x3f]
                want,ex,ex2,group,pos=transform(src,kval,ind,i,inline_size,sub,alt,shift,bool(inline_size))
                vectors.append(pack(bool(inline_size),sub,alt,shift,i,group,pos,src,kval,ind,ex,ex2,want))
        off += bso+1+length+2
    OUT.parent.mkdir(parents=True,exist_ok=True); OUT.write_text("\n".join(vectors)+"\n")
    MANIFEST.write_text("table,offset,blocksize_offset,mode,flags,key,length,inline_size\n"+
                        "\n".join(",".join(f"{x:x}" for x in row) for row in rows)+"\n")
    print(f"CALC3 actual-ROM vectors: {len(vectors)} across {n} tables")
if __name__=="__main__": main()
