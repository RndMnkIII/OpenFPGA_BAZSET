
"""Development-only GXHW v1 variable game payload container.
No game data supplied or game compatibility assertion.
Header: magic(4), version, address profile, input profile, flags, 5 region lengths
(main,gfx,prom,audio,opcode), 5 CRC32 values, total length, header CRC32, reserved.
Only integrated profiles should eventually be permitted by the FPGA loader.
All multi-byte values are big-endian. No archive copying/redistribution here.
"""
from pathlib import Path
import argparse,struct,zlib,json
FORMAT='>4sBBBB5I5III8s'
SIZE=struct.calcsize(FORMAT)
assert SIZE==64
REGIONS=('main','gfx','prom','audio','opcode')
LAYOUTS={0: [(0, 0, 65536, 4096, 32, 0, 0)], 7: [(0, 0, 65536, 4096, 32, 0, 0)], 8: [(0, 0, 65536, 4096, 32, 0, 0)], 9: [(0, 0, 65536, 4096, 32, 0, 0)], 11: [(0, 0, 65536, 4096, 32, 0, 0)], 12: [(0, 0, 65536, 4096, 32, 0, 0)], 13: [(0, 0, 65536, 4096, 32, 0, 0)], 14: [(0, 0, 65536, 4096, 32, 0, 0)], 15: [(0, 0, 65536, 4096, 32, 0, 0)], 31: [(0, 0, 65536, 4096, 32, 0, 0)], 1: [(1, 0, 65536, 8192, 32, 0, 0)], 18: [(1, 0, 65536, 8192, 32, 0, 0)], 23: [(1, 0, 65536, 8192, 32, 0, 0)], 24: [(0, 0, 65536, 8192, 32, 0, 0)], 25: [(0, 0, 65536, 8192, 32, 0, 0)], 32: [(0, 0, 65536, 8192, 32, 0, 0)], 30: [(1, 0, 65536, 16384, 32, 0, 0)]}
def validate(profile,controls,flags,lengths):
    if (profile,flags,*lengths) not in LAYOUTS.get(controls,[]):raise ValueError("unsupported board/control/size combination")
def encode(profile,controls,flags,regions):
    lengths=[len(regions[k]) for k in REGIONS];validate(profile,controls,flags,lengths)
    if any(regions["main"][0x6000:]):raise ValueError("nonzero main padding above 24KiB")
    crcs=[zlib.crc32(regions[k])&0xffffffff for k in REGIONS]
    total=SIZE+sum(lengths)
    header=struct.pack(FORMAT,b'GXHW',1,profile,controls,flags,*lengths,*crcs,total,0,b'\0'*8)
    header=header[:52]+struct.pack('>I',zlib.crc32(header[:52])&0xffffffff)+header[56:]
    return header+b''.join(regions[k] for k in REGIONS)
def decode(data):
    if len(data)<SIZE:raise ValueError('truncated header')
    magic,version,profile,controls,flags,*tail=struct.unpack(FORMAT,data[:SIZE])
    lengths=tail[:5];crcs=tail[5:10];total,crc,res=tail[10:]
    if magic!=b'GXHW' or version!=1 or res!=b'\0'*8:raise ValueError('header signature')
    validate(profile,controls,flags,lengths)
    if total!=len(data) or total!=SIZE+sum(lengths) or crc!=zlib.crc32(data[:52])&0xffffffff:raise ValueError('size/header crc')
    at=SIZE;regions={}
    for k,n,c in zip(REGIONS,lengths,crcs):
        b=data[at:at+n];at+=n
        if c!=zlib.crc32(b)&0xffffffff:raise ValueError(f'{k} CRC')
        regions[k]=b
    if any(regions["main"][0x6000:]):raise ValueError("nonzero main padding above 24KiB")
    return dict(profile=profile,controls=controls,flags=flags,lengths=dict(zip(REGIONS,lengths)),regions=regions)
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--self-test',action='store_true')
    a=ap.parse_args()
    if not a.self_test:ap.error('specify --self-test')
    passed=0
    for ctl,layouts in LAYOUTS.items():
        for profile,flags,*lens in layouts:
            r={k:bytes(n) for k,n in zip(REGIONS,lens)}
            b=encode(profile,ctl,flags,r)
            assert decode(b)['regions']==r
            for i in (0,4,7,10,55,63,64,len(b)-1):
                bad=bytearray(b);bad[i]^=1
                try:decode(bad)
                except ValueError:pass
                else:raise AssertionError(f'corruption accepted at {i}')
            passed+=1
    print(f'PASS {passed} lean layouts, {passed*8} corrupted headers/payloads rejected')
if __name__=='__main__':main()
