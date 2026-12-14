"""Private B02 candidate asset builder. No generated assets may be distributed.
Program manifests verified against local MAME and MiSTer Program 1 MRA.
"""
from pathlib import Path, PurePosixPath
import argparse, tempfile, zipfile, zlib, hashlib
from gorf_rom_builder import build as build_program
from decode_sc01 import decode
from pack_sc01_table import pack
PGM1=[('873a.x1',0x97cb4a6a),('873b.x2',0x257236f8),
      ('873c.x3',0x16b0638b),('873d.x4',0xb5e821dc),
      ('873e.x5',0x8e82804b),('873f.x6',0x715fb4d9),
      ('873g.x7',0x8a066456),('873h.x8',0x56d40c7c)]
PGM1_SHA1=['efdae9a437c665fb861665a38c6cb13fd848ad91',
 'd1e8555fe5e6705ef88535bcd6071d1072b01386',
 '65e1e2e4df80140976915e0982ce3219b14beece',
 '152840e353d567cbf5a86206dde70e5b64b27236',
 '24250edb30efa63c80514629c86c9372b7ca3020',
 'c9f33162093e6ed7e3cb6bb716419e5bc43c0381',
 'f64bcdadbc62566b55573039b03baf5358e24a36',
 'c7c9a618d9438a76121972ac029ad7036bcf8c6f']
def program1(source):
    with zipfile.ZipFile(source) as z:
        out=bytearray()
        for (name,crc),sha in zip(PGM1,PGM1_SHA1):
            hits=[i for i in z.infolist() if i.file_size==4096 and i.CRC==crc]
            if not hits: raise ValueError('Missing Program 1 chip by CRC: '+name)
            # Merged archives may store shared chips under a sibling set's filename.
            options=[z.read(i) for i in hits]
            raw=options[0]
            if any(v!=raw for v in options) or zlib.crc32(raw)!=crc or hashlib.sha1(raw).hexdigest()!=sha:
                raise ValueError('Conflicting or invalid Program 1 chip: '+name)
            out.extend(raw)
    if len(out)!=32768: raise ValueError('Program 1 size')
    return bytes(out) # no patch in distribution Program 1 MRA program index
def build(program_zip,chip_zip,out,revision='standard'):
    with zipfile.ZipFile(chip_zip) as z:
        raw=z.read('sc01.bin')
    if len(raw)!=512 or zlib.crc32(raw)!=0x528d1c57 or hashlib.sha1(raw).hexdigest()!='268b5884dce04e49e2376df3e2dc82e852b708c1':
        raise ValueError('Incorrect externally supplied SC-01 chip ROM')
    params=decode(raw)
    if revision=='program1': program_raw=program1(program_zip)
    elif revision=='standard':
        with tempfile.TemporaryDirectory() as t:
            program=Path(t)/'program.rom'
            build_program(program_zip,program)
            program_raw=program.read_bytes()
    else: raise ValueError('Unknown revision')
    result=program_raw+b''.join(pack(params[i])+b'\0\0' for i in range(64))
    if len(result)!=33280: raise RuntimeError('asset size')
    with Path(out).open('xb') as f: f.write(result)
    return hashlib.sha256(result).hexdigest()
if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('gorf_zip',type=Path)
    p.add_argument('sc01_zip',type=Path)
    p.add_argument('output',type=Path)
    p.add_argument('--revision',choices=('standard','program1'),default='standard')
    a=p.parse_args()
    print('Private candidate asset SHA256:',build(a.gorf_zip,a.sc01_zip,a.output,a.revision))
