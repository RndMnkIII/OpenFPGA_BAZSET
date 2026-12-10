#!/usr/bin/env python3
"""Build a simulation/build-time CALC3 decrypted-table image from the user's ROM.
No game data is stored in RTL source; regenerate from sim/roms/calc3_rom.bin.
"""
from pathlib import Path
import importlib.util
ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("g",ROOT/"scripts/gen_calc3_transform_vectors.py")
g=importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
rom=(ROOT/"sim/roms/calc3_rom.bin").read_bytes()
keys=g.parse_keys((ROOT/"docs/mame/kaneko_calc3.cpp").read_text())
out=[]; meta=[]; off=0
for tab in range(rom[0]):
 bso=rom[1+off]; mode=rom[2+off]; flags=rom[3+off]; keyid=rom[4+off]
 shift=(flags>>4)&15; sub=flags&3; alt=(flags>>2)&3
 ins=max(0,bso-3); ib=1+off+4; q=1+off+bso+1
 ln=rom[q]|rom[q+1]<<8; data=q+2; start=len(out)
 for i in range(ln):
  src=rom[data+i]; ind=rom[ib+i%ins] if ins else 0; kval=0 if ins else keys[keyid][i&63]
  want,*_=g.transform(src,kval,ind,i,ins,sub,alt,shift,bool(ins)); out.append(want)
 meta.append((start,ln,mode))
 off += bso+1+ln+2
(ROOT/"sim/roms/calc3_decrypted.hex").write_text("\n".join(f"{x:02x}" for x in out)+"\n")
(ROOT/"sim/roms/calc3_decrypted_meta.hex").write_text(
 "\n".join(f"{start:05x}{ln:04x}{mode:02x}" for start,ln,mode in meta)+"\n")
print(f"decrypted image bytes={len(out)} tables={len(meta)}")
