"""Prototype exact offline planar -> predecoded sprite ROM conversion (GPL-3.0)."""
from pathlib import Path
import csv, random
# A plane byte's bits 7..0 occupy nibble bits0,4,..28.
LUT=tuple(sum(((v>>(7-x))&1)<<(4*x) for x in range(8)) for v in range(256))
def pack_row(b):
    if len(b)!=8: raise ValueError("row must be 8 bytes")
    left=LUT[b[0]]|(LUT[b[1]]<<1)|(LUT[b[4]]<<2)|(LUT[b[5]]<<3)
    right=LUT[b[2]]|(LUT[b[3]]<<1)|(LUT[b[6]]<<2)|(LUT[b[7]]<<3)
    return left.to_bytes(4,'little')+right.to_bytes(4,'little')
def repack_pens(data,layout,half):
    BASE=(0x100000,0x100000,0x200000,0x200000,0x200000,0x200000)
    SIZE=(0x200000,0x100000,0x400000,0x200000,0x800000,0x200000)
    base,end=BASE[layout],BASE[layout]+4*half
    if half<=0 or end>len(data) or end>base+SIZE[layout] or (end-base)%8:
        raise ValueError("invalid sprite extent")
    out=bytearray(data)
    for i in range(base,end,8):
        out[i:i+8]=pack_row(data[i:i+8])
    return bytes(out)
def old_pen(row,x):
    n=7-(x&7); hi=(x>>3)*16
    a=(row>>hi)&0xffff
    b=(row>>(32+hi))&0xffff
    return (((b>>(8+n))&1)<<3)|(((b>>n)&1)<<2)|(((a>>(8+n))&1)<<1)|((a>>n)&1)
def selftest():
    rng=random.Random(68001)
    vals=[0,(1<<64)-1]+[1<<i for i in range(64)]+[rng.getrandbits(64) for _ in range(20480)]
    n=0
    for row in vals:
        packed=int.from_bytes(pack_row(row.to_bytes(8,'little')),'little')
        assert (row==0)==(packed==0)
        for flip in range(2):
            for px in range(16):
                src=15-px if flip else px
                assert old_pen(row,src)==(packed>>(src*4))&15,(row,px,flip)
                n+=1
    root=Path(__file__).resolve().parent
    profiles=list(csv.reader((root/'profiles.csv').open()))
    for g,layout,half,inv in (map(int,r) for r in profiles):
        base=(0x100000,0x100000,0x200000,0x200000,0x200000,0x200000)[layout]
        size=(0x200000,0x100000,0x400000,0x200000,0x800000,0x200000)[layout]
        assert 0<4*half<=size and half%32==0
        assert (4*half)%8==0
    # Test actual region replacement, prefix/suffix (includes padding and adjacent assets) unchanged.
    raw=bytes(rng.getrandbits(8) for _ in range(0x100000+32+24))
    packed=repack_pens(raw,0,8)
    assert packed[:0x100000]==raw[:0x100000]
    assert packed[0x100000+32:]==raw[0x100000+32:]
    for i in range(0x100000,0x100000+32,8):assert packed[i:i+8]==pack_row(raw[i:i+8])
    print(f"PASS {len(vals)} rows, {n} pixel/flip decode checks, {len(profiles)} profile extents, prefix/suffix preservation")
if __name__=='__main__': selftest()


