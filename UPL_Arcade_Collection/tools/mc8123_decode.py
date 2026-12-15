# SPDX-License-Identifier: BSD-3-Clause
"""MC8123 hardware lookup preprocessing, MAME algorithm (BSD-3-Clause).
Copyright Nicola Salmoria and David Widel. No game ROMs embedded.
"""
from pathlib import Path
def decode(data,key):
    table=Path(__file__).with_name("mc8123_table.bin").read_bytes()
    if len(table)!=131072 or len(key)!=8192 or len(data)!=65536:raise ValueError("MC8123 input size")
    decoded=bytearray(data); opcodes=bytearray(32768)
    for a in range(32768):
        k=0
        for bit in (15,14,13,12,11,10,8,6,4,2,1,0): k=(k<<1)|((a>>bit)&1)
        decoded[a]=table[key[k|4096]*256+data[a]]
        opcodes[a]=table[65536+key[k]*256+data[a]]
    return bytes(decoded),bytes(opcodes)
