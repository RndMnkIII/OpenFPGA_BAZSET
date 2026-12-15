# SPDX-License-Identifier: BSD-3-Clause
"""Build a ROM metadata manifest from the pinned BSD MAME hardware reference."""
import re,json,pathlib
root=pathlib.Path(__file__).resolve().parent.parent
source=(root/"reference/ninjakd2.cpp").read_text(encoding="utf-8")
profiles={
 "ninjakd2":0,"ninjakd2a":0,"ninjakd2b":0,"ninjakd2c":0,"rdaction":0,"jt104":0,
 "mnight":1,"mnightj":1,"arkarea":5,"robokid":2,"robokidj":2,"robokidj2":2,"robokidj3":2,
 "omegaf":3,"omegafa":3,"omegafs":3}
parents={n:("ninjakd2" if mode==0 else "mnight" if mode==1 else "robokid" if mode==2 else "omegaf" if mode==3 else n) for n,mode in profiles.items()}
sets={}
for name,mode in profiles.items():
    body=re.search(r"ROM_START\(\s*"+name+r"\s*\)(.*?)ROM_END",source,re.S).group(1)
    regs={}; last=None
    for line in body.splitlines():
        m=re.search(r'ROM_REGION\(\s*((?:[0-9]+\s*\*\s*)?0x[0-9a-f]+),\s*"([^"]+)"',line)
        if m:
            size=1
            for token in m[1].split("*"):size*=int(token.strip(),0)
            region=m[2];regs[region]={"size":size,"loads":[]};last=None
            continue
        m=re.search(r'ROM_LOAD\(\s*"([^"]+)",\s*(0x[0-9a-f]+),\s*(0x[0-9a-f]+),.*CRC\(([0-9a-f]+)\)\s*SHA1\(([0-9a-f]+)\)',line)
        if m:
            file,off,n,crc,sha=m.groups()
            last={"name":file,"length":int(n,16),"crc":crc,"sha1":sha,"copies":[[int(off,16),int(n,16),0]]}
            regs[region]["loads"].append(last);continue
        m=re.search(r"ROM_IGNORE\(\s*(0x[0-9a-f]+)",line)
        if m:last["length"]+=int(m[1],16);continue
        m=re.search(r"ROM_CONTINUE\(\s*(0x[0-9a-f]+),\s*(0x[0-9a-f]+)",line)
        if m:
            count=int(m[2],16);last["copies"].append([int(m[1],16),count,last["length"]]);last["length"]+=count;continue
        m=re.search(r"ROM_RELOAD\(\s*(0x[0-9a-f]+),\s*(0x[0-9a-f]+)",line)
        if m:last["copies"].append([int(m[1],16),int(m[2],16),0]);continue
        if re.search(r"\bROM_(REGION|LOAD|CONTINUE|RELOAD|IGNORE)\b",line) and not line.lstrip().startswith("//"):
            raise ValueError(f"Unsupported manifest directive: {name} {line}")
    sets[name]={"mode":mode,"parent":parents[name],"regions":regs}
(root/"tools/rom_manifest.json").write_text(json.dumps(sets,indent=2)+"\n")
print("Manifest sets:",len(sets))
