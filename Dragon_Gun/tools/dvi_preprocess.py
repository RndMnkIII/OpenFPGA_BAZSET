"""Dragon Gun Pocket PC-side DVI ROM conversion, no game assets bundled.

Preserve the user's raw, interleaved 12 MiB ARM-view bytes; generate a
separate immutable PB-view asset from the authenticated 1024-byte LUT.
This is static byte substitution only, not video decoding or emulation.
"""
import argparse
import hashlib
import json
from pathlib import Path
import zlib

RAW_SIZE = 0xC00000
LUT_CRC = 0x2D049A30
LUT_SHA1 = "2257038d11b20b0a175ebba9530325e600756b9d"
# Source word bit numbers, least-significant index bit first.
# Pinned MAME dragngun.cpp and deco32_dvi_index.sv.
LANE_BITS = (
    (1, 3, 11, 12, 16, 19, 27, 28),
    (4, 13, 14, 17, 18, 23, 30, 31),
    (0, 5, 6, 15, 21, 22, 24, 25),
    (2, 7, 8, 9, 10, 20, 26, 29),
)

def authenticate_lut(lut: bytes) -> None:
    if (len(lut) != 1024 or zlib.crc32(lut) != LUT_CRC
            or hashlib.sha1(lut).hexdigest() != LUT_SHA1):
        raise ValueError("DVI disassembly LUT must match size, CRC32 and SHA1")

def _contribution_tables():
    # Four 256-entry tables provide the bit-permutation contributions of
    # each raw byte. Combining these gives four LUT indices in one word.
    tables = [[0]*256 for _ in range(4)]
    for src_byte in range(4):
        for lane, positions in enumerate(LANE_BITS):
            for index_bit, src_bit in enumerate(positions):
                if src_bit // 8 != src_byte:
                    continue
                for b in range(256):
                    tables[src_byte][b] |= ((b >> (src_bit % 8)) & 1) << (8*lane + index_bit)
    return tuple(tuple(t) for t in tables)

_CONTRIBUTIONS = _contribution_tables()

def decode_words(raw: bytes, lut: bytes) -> bytes:
    """Transform Little Endian words with any 4x256 LUT for simulation only."""
    if len(raw) % 4 or len(lut) != 1024:
        raise ValueError("DVI requires a whole number of 32-bit words and 1024-byte LUT")
    t0,t1,t2,t3 = _CONTRIBUTIONS
    l0,l1,l2,l3 = (lut[i:i+256] for i in range(0,1024,256))
    out = bytearray(len(raw))
    for off in range(0,len(raw),4):
        idx=t0[raw[off]]|t1[raw[off+1]]|t2[raw[off+2]]|t3[raw[off+3]]
        out[off]=l0[idx&255]
        out[off+1]=l1[(idx>>8)&255]
        out[off+2]=l2[(idx>>16)&255]
        out[off+3]=l3[(idx>>24)&255]
    return bytes(out)

def decode_dvi(raw: bytes, lut: bytes) -> bytes:
    """Strict production entry point; raw must be 12 MiB assembled ROM view."""
    authenticate_lut(lut)
    if len(raw)!=RAW_SIZE or raw[:4]!=b"IVDV":
        raise ValueError("Expected 12 MiB DVI data with raw little endian word 0x56445649")
    decoded=decode_words(raw,lut)
    if sum(decoded)!=0x507451fa or decoded[0x450:0x452]!=b"\x14\x00":
        raise ValueError("DVI decoded ROM failed pinned MAME byte-sum/codec self-test")
    return decoded

def receipt(raw: bytes, lut: bytes, decoded: bytes) -> dict:
    return {
        "raw_bytes":len(raw), "decoded_bytes":len(decoded),
        "raw_sha256":hashlib.sha256(raw).hexdigest(),
        "decoded_sha256":hashlib.sha256(decoded).hexdigest(),
        "lut_sha1":hashlib.sha1(lut).hexdigest(),
        "lut_crc32":f"{zlib.crc32(lut):08x}",
        "decoded_byte_sum":f"{sum(decoded):08x}",
        "decoded_codec_le16":f"{int.from_bytes(decoded[0x450:0x452],'little'):04x}",
        "raw_unchanged":True, "status":"pass"
    }

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("raw",type=Path,help="exact 12 MiB assembled raw DVI input")
    ap.add_argument("lut",type=Path,help="authentic 1 KiB DVI LUT")
    ap.add_argument("output",type=Path,help="new decoded 12 MiB PB view")
    args=ap.parse_args()
    if args.output.exists() or args.output.resolve() in (args.raw.resolve(),args.lut.resolve()):
        ap.error("output must be a new path; raw/LUT inputs are never overwritten")
    raw=args.raw.read_bytes()
    lut=args.lut.read_bytes()
    decoded=decode_dvi(raw,lut)
    with args.output.open("xb") as f:
        f.write(decoded)
    print(json.dumps(receipt(raw,lut,decoded),indent=2))

if __name__=="__main__":
    main()
