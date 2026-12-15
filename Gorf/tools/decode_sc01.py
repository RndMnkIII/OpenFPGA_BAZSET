"""Decode an externally supplied SC-01 parameter ROM; no ROM bytes included.
Behavior reference: MAME votrax.cpp, Olivier Galibert, BSD-3-Clause.
Prototype only; not a release ROM builder.
"""
import argparse, hashlib, json, zlib
from pathlib import Path

def bits(word, positions):
    result = 0
    for position in positions:
        result = (result << 1) | ((word >> position) & 1)
    return result

def decode(raw):
    if len(raw) != 512:
        raise ValueError("Expected 512 bytes")
    result = {}
    for offset in range(0, 512, 8):
        word = int.from_bytes(raw[offset:offset+8], 'little')
        phone = (word >> 56) & 63
        if phone in result:
            raise ValueError("Duplicate phoneme")
        fields = {name: bits(word, [i, i+7, i+14, i+21])
                  for i, name in enumerate(('f1','va','f2','fc','f2q','f3','fa'))}
        fields.update(cld=bits(word,[34,32,30,28]), vd=bits(word,[35,33,31,29]),
                      closure=bits(word,[36]), duration=bits(~word,range(37,44)),
                      pause=phone in (3,62))
        result[phone] = fields
    if set(result) != set(range(64)):
        raise ValueError("Incomplete phoneme table")
    return result

def selftest():
    fixture=b''.join(((n<<56) | ((n&1)<<43)).to_bytes(8,'little') for n in range(64))
    decoded=decode(fixture)
    assert len(decoded)==64 and decoded[0]['duration']==127 and decoded[1]['duration']==126
    assert decoded[3]['pause'] and decoded[62]['pause'] and not decoded[0]['pause']
    assert all(row['f1']==0 and row['closure']==0 for row in decoded.values())
    print("PASS: 64 synthetic records")

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--selftest',action='store_true')
    parser.add_argument('rom',nargs='?',type=Path)
    parser.add_argument('output',nargs='?',type=Path)
    a=parser.parse_args()
    if a.selftest: selftest()
    else:
        if not a.rom or not a.output: parser.error("provide authorized ROM and private output")
        raw=a.rom.read_bytes()
        if zlib.crc32(raw)!=0x528d1c57 or hashlib.sha1(raw).hexdigest()!='268b5884dce04e49e2376df3e2dc82e852b708c1':
            raise ValueError("Incorrect SC-01 ROM; SC-01A not interchangeable")
        with a.output.open('x') as f: json.dump(decode(raw),f,indent=2)
