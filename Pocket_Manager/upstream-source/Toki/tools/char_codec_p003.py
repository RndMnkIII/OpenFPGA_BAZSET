"""P003 local-only lossless character ROM encoding. No game ROMs shipped."""
from pathlib import Path
import struct,zlib,hashlib
OFFSET=0x290000
SIZE=0x20000
IMAGE_BYTES=2949632
TILES=4096
DICT_COUNT=2080
HEADER=(0x5443,0x4433,1,DICT_COUNT,0,0,0,0)
HEADER_WORDS=len(HEADER)
MAP_WORDS=TILES
DICT_WORDS=DICT_COUNT*16
ENCODED_CRC=0x9eae18f8
def encode_char(raw):
    assert len(raw)==SIZE,'incorrect character size'
    assert zlib.crc32(raw[:65536])==0x8aa964a2,'lower original chip CRC'
    assert zlib.crc32(raw[65536:])==0x86e87e48,'upper original chip CRC'
    lut={}; tiles=[]; index=[]
    for i in range(TILES):
        a=16*i
        tile=b''.join(raw[a+j:a+j+2]+raw[65536+a+j:65536+a+j+2] for j in range(0,16,2))
        if tile not in lut:
            lut[tile]=len(tiles);tiles.append(tile)
        index.append(lut[tile])
    assert len(tiles)==DICT_COUNT
    payload=struct.pack('>8H',*HEADER)+struct.pack('>4096H',*index)+b''.join(tiles)
    result=payload.ljust(SIZE,b'\0')
    assert decode_char(result)==raw,'lossless decode failed'
    if ENCODED_CRC is not None: assert zlib.crc32(result)==ENCODED_CRC
    return result
def decode_char(encoded):
    assert len(encoded)==SIZE
    assert struct.unpack_from('>8H',encoded)==HEADER
    ids=struct.unpack_from('>4096H',encoded,HEADER_WORDS*2)
    begin=(HEADER_WORDS+MAP_WORDS)*2
    end=begin+DICT_WORDS*2
    assert not any(encoded[end:]),'nonzero padding'
    lo=bytearray();hi=bytearray()
    for i in ids:
        assert i<DICT_COUNT
        tile=encoded[begin+i*32:begin+(i+1)*32]
        for row in range(8):
            lo+=tile[row*4:row*4+2];hi+=tile[row*4+2:row*4+4]
    return bytes(lo+hi)
def encode_image(raw):
    assert len(raw)==IMAGE_BYTES
    enc=encode_char(raw[OFFSET:OFFSET+SIZE])
    result=raw[:OFFSET]+enc+raw[OFFSET+SIZE:]
    assert len(result)==len(raw)
    assert result[:OFFSET]==raw[:OFFSET] and result[OFFSET+SIZE:]==raw[OFFSET+SIZE:]
    return result
if __name__=='__main__':
    import argparse
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('input',type=Path)
    p.add_argument('--output',type=Path)
    a=p.parse_args()
    raw=a.input.read_bytes()
    enc=encode_image(raw)
    print('P003 char dictionary:',DICT_COUNT,'unique tiles, encoded CRC',f'{zlib.crc32(enc[OFFSET:OFFSET+SIZE]):08x}')
    print('Image SHA256:',hashlib.sha256(enc).hexdigest())
    if a.output:
        with a.output.open('xb') as f:f.write(enc)
