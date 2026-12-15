#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-3-Clause
"""Pack validated local extracted RoboKid regions for the FPGA ROM mux.
No ROM data is included in the source tree or distributed.
"""
import argparse
import hashlib
import pathlib

REGIONS = (
    ("main",     0x000000, 0x50000),
    ("soundcpu", 0x050000, 0x10000),
    ("tiles1",   0x060000, 0x80000),
    ("tiles2",   0x0e0000, 0x80000),
    ("tiles3",   0x160000, 0x80000),
    ("chars",    0x1e0000, 0x08000),
    ("sprites",  0x1e8000, 0x40000),
)
def pack(directory):
    result = bytearray()
    for name, base, size in REGIONS:
        assert len(result) == base
        path = directory / f"robokid_{name}.hex"
        region = bytes(int(x, 16) for x in path.read_text().split())
        if len(region) != size:
            raise ValueError(f"{name}: expected {size}, got {len(region)}")
        result.extend(region)
        print(f"{name:10} {base:06x} {size:06x} {hashlib.sha256(region).hexdigest()}")
    return result
def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=pathlib.Path)
    parser.add_argument("output", type=pathlib.Path)
    args = parser.parse_args()
    if args.output.suffix.lower() != ".rom":
        parser.error("output extension must be .rom")
    image = pack(args.input)
    args.output.write_bytes(image)
    print(f"Packed {len(image)} bytes SHA256 {hashlib.sha256(image).hexdigest()}")
if __name__ == "__main__":
    main()
