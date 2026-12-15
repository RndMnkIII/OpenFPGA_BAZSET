#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-3-Clause
"""UPL graphics address-line permutation for user-provided ROM regions.
Reference: pinned MAME ninjakd2.cpp (see reference/NOTICE.md).
This tool contains no ROM bytes and does not modify source files.
"""
import argparse
from pathlib import Path

def permutation(data: bytes, bit: int) -> bytes:
    block = 1 << (bit + 1)
    if not data or len(data) % block:
        raise ValueError("region size must be a nonzero multiple of the address-line block")
    out = bytearray(len(data))
    for start in range(0, len(data), block):
        for i in range(block):
            j = ((i & ((block >> 1) - 1)) * 2) + (i >> bit)
            out[start + j] = data[start + i]
    return bytes(out)

def selftest():
    checks = 0
    for bit in (13, 14):
        block = 1 << (bit + 1)
        original = bytes((i * 23 ^ (i >> 7) ^ (i >> 13)) & 255 for i in range(block * 4))
        transformed = permutation(original, bit)
        for j, val in enumerate(transformed):
            base = j - j % block
            offset = j % block
            i = (offset >> 1) | ((offset & 1) << bit)
            assert val == original[base + i]
            checks += 1
        assert len(set(((i & ((block >> 1) - 1)) * 2) + (i >> bit) for i in range(block))) == block
    print(f"PASS {checks} graphics address permutation bytes; both layouts bijective")

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("region", choices=["chars", "sprites", "tiles1"], nargs="?")
    parser.add_argument("source", type=Path, nargs="?")
    parser.add_argument("output", type=Path, nargs="?")
    parser.add_argument("--selftest", action="store_true")
    a = parser.parse_args()
    if a.selftest:
        selftest()
    else:
        if not (a.region and a.source and a.output):
            parser.error("region, source, output required")
        if a.source.resolve() == a.output.resolve():
            parser.error("source and output must differ")
        a.output.write_bytes(permutation(a.source.read_bytes(), 13 if a.region == "chars" else 14))

