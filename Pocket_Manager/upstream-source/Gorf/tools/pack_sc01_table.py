"""Pack decoded private speech parameters for a generic 48-bit table.
Never include generated output in a public archive.
"""
import argparse,json
from pathlib import Path
ORDER=('f1','f2','f2q','f3','va','fa','fc','vd','cld')
def pack(row):
    word=0
    for i,k in enumerate(ORDER):
        val=int(row[k])
        if not 0<=val<=15: raise ValueError(k)
        word |= val << (4*i)
    d=int(row['duration'])
    if not 0<=d<=127: raise ValueError('duration')
    word |= d<<36 | int(bool(row['closure']))<<43 | int(bool(row['pause']))<<44
    return word.to_bytes(6,'little')
if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('decoded',type=Path);p.add_argument('output',type=Path)
    a=p.parse_args()
    table=json.loads(a.decoded.read_text())
    if set(table)!=set(map(str,range(64))): raise ValueError('incomplete table')
    with a.output.open('xb') as f:
        for i in range(64): f.write(pack(table[str(i)]))
