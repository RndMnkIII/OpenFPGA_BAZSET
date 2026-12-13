"""BAZSET Dooyong private/public package gate. Read-only; no ROM redistribution."""
import argparse, hashlib, json, pathlib, sys, zipfile
from pathlib import PurePosixPath
ROOT=pathlib.Path(__file__).resolve().parent
ap=argparse.ArgumentParser()
ap.add_argument("package",type=pathlib.Path)
ap.add_argument("--public",action="store_true")
a=ap.parse_args()
errors=[]
def check(ok,msg):
    if not ok: errors.append(msg)
z=None
if a.package.is_file():
    z=zipfile.ZipFile(a.package)
    names=[i.filename for i in z.infolist() if not i.is_dir()]
    check(z.testzip() is None,"ZIP CRC failure")
    check(len(names)==len(set(names)),"duplicate ZIP members")
    check(all(not PurePosixPath(n).is_absolute() and ".." not in PurePosixPath(n).parts for n in names),"unsafe ZIP paths")
    read=lambda n:z.read(n)
else:
    names=[p.relative_to(a.package).as_posix() for p in a.package.rglob("*") if p.is_file()]
    read=lambda n:(a.package/n).read_bytes()
names=set(names)
def require(n,size=None):
    check(n in names,"missing "+n)
    if n not in names:return None
    b=read(n)
    if size is not None:check(len(b)==size,"wrong length "+n)
    return b
def js(n):
    b=require(n)
    return json.loads(b.decode("utf-8-sig")) if b is not None else {}
def sha(b):return hashlib.sha256(b).hexdigest()
core="Cores/bazset.Dooyong/"
assets="Assets/dooyong/bazset.Dooyong/"
manifest=json.loads((ROOT/"manifest.json").read_text(encoding="utf-8-sig"))
expected={v["output"]:v for v in manifest["variants"]}
c=js(core+"core.json").get("core",{})
check(c.get("metadata",{}).get("platform_ids")==["dooyong"],"core platform ID")
check(c.get("metadata",{}).get("author")=="bazset","core author")
bits=c.get("cores",[])
check(len(bits)==1 and bits[0].get("filename")=="bitstream.rbf_r","default bitstream metadata")
b=require(core+"bitstream.rbf_r")
if b is not None:check(len(b)>100000,"bitstream suspiciously short")
require(core+"icon.bin",2592)
about=require(core+"info.txt")
check(about==b"Dooyong Arcade (Dooyong, 1990)\nFollow me:\nPatreon: https://www.patreon.com/bazset\nX: https://x.com/bazset_\n\nHappy Gaming!\n","About template mismatch")
p=js("Platforms/dooyong.json").get("platform",{})
check(p.get("category")=="Arcade Multi","platform category")
require("Platforms/_images/dooyong.bin",171930)
s=js(core+"data.json").get("data",{}).get("data_slots",[])
slots={x["id"]:x for x in s}
check(slots.get(0,{}).get("parameters")==0x113,"Arcade Game selector parameters")
check(slots.get(16,{}).get("parameters")==0x0a,"ROM slot parameters")
check(slots.get(16,{}).get("size_exact")==7602180,"ROM slot size")
check(slots.get(16,{}).get("secondary") is True,"ROM slot secondary")
mappings=js(core+"input.json").get("input",{}).get("controllers",[])
check(all(any(x.get("name")=="Pause" and x.get("id")==5 for x in m.get("mappings",[])) for m in mappings) and bool(mappings),"Pause mapping")
for n in ("audio.json","video.json","interact.json","variants.json"):js(core+n)
builder="BAZSET_Dooyong_ROM_Builder.exe"
b=require(builder)
if b is not None:check(sha(b)==sha((ROOT.parent/builder).read_bytes()),"builder differs from verified EXE")
require("START_HERE.txt");require("LICENSE");require("CREDITS.md")
check(manifest["asset_directory"]==assets.rstrip("/")+"/roms","manifest target directory")
selectors=sorted(n for n in names if n.startswith(assets) and n.endswith(".json"))
seen=set()
for n in selectors:
    i=js(n).get("instance",{})
    check(i.get("data_path")=="" and i.get("core_select",{}).get("id")==0,"instance path/core "+n)
    ss=i.get("data_slots",[])
    if len(ss)!=1: errors.append("slot count "+n);continue
    f=ss[0].get("filename","")
    check(ss[0].get("id")==16 and f.startswith("roms/"),"instance slot "+n)
    name=PurePosixPath(f).name
    check(f=="roms/"+name and name in expected,"unknown ROM "+f)
    check(name not in seen,"duplicate ROM "+name);seen.add(name)
    if not a.public and name in expected:
        b=require(assets+f,expected[name]["size"])
        if b is not None:check(sha(b)==expected[name]["sha256"],"ROM hash "+name)
check(seen==set(expected) and len(selectors)==25,"incomplete 25-selector matrix")
roms={n for n in names if n.lower().endswith((".rom",".bin",".zip")) and not n.endswith(("icon.bin","dooyong.bin"))}
if a.public:check(not roms,"public ROM/binary payload present: "+str(sorted(roms)))
else:check(roms=={assets+"roms/"+n for n in expected},"unexpected/missing private ROM payloads")
if z:z.close()
print("Mode:", "PUBLIC ROM-FREE" if a.public else "PRIVATE OWNER ONLY")
print("Selectors:",len(selectors),"ROMs:",len(roms),"Errors:",len(errors))
for e in errors:print("FAIL:",e)
sys.exit(bool(errors))
