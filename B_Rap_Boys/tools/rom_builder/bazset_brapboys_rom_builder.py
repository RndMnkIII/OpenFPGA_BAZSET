#!/usr/bin/env python3
"""BAZSET B.Rap Boys M15 ROM Builder, macOS / Windows / Linux.
No game data or MAME reference source is distributed with this program."""
import argparse, hashlib, json, os, re, struct, sys, tempfile, urllib.request, zipfile, zlib
from pathlib import Path
from xml.etree import ElementTree as ET
REV = "ff00703ad65a44f4f4a5762bf5495f78423fdf56"
REFS = {
    "kaneko_calc3.cpp": "1830f0202b0d6e4c71a1b01b27a0a09f9e8958618315c5aa267121e7b3decb68",
    "kaneko16.cpp": "14ff4de4cefb8bc081603911ddc86ef85403069b2144909f583503b8c08b29ac",
}
EE_HASH = "37b6a13cf2cfa72fb299a73800ba9e1ae2308978c8a7ae706ba05612e1cad1a0"
ROM_HASH = "912b5399c7c67c7f94f1c097d94539988e7f6ec53a2b7baa69f23d95d395dca0"
HERE = Path(__file__).resolve().parent
def digest(b): return hashlib.sha256(b).hexdigest()
def check(ok, message):
    if not ok: raise ValueError(message)
def cache_root():
    default = Path.home() / "Library" / "Caches" if sys.platform == "darwin" else Path(os.environ.get("LOCALAPPDATA", Path.home()/".cache"))
    return Path(os.environ.get("BAZSET_MAME_CACHE", default/"BAZSET"/"MAMEReferences")) / REV
def matching(p, expected):
    try: return p.stat().st_size<=4*1024*1024 and digest(p.read_bytes())==expected
    except OSError: return False
def cache_ready():
    return all(matching(cache_root()/n,h) for n,h in REFS.items())
def resolve(name, allow_download=False, force=False, report=lambda message:None):
    expected=REFS[name]; dest=cache_root()/name
    if not force and matching(dest,expected):
        report(f"VERIFIED CACHE: {name} (no download needed)")
        return dest
    check(allow_download,f"Download not authorized for {name}. Click Download references or Browse.")
    url=f"https://raw.githubusercontent.com/mamedev/mame/{REV}/src/mame/kaneko/{name}"
    report(f"DOWNLOADING: {name}")
    report(f"From: {url}")
    try:
        with urllib.request.urlopen(urllib.request.Request(url,headers={"User-Agent":"BAZSET-ROMBuilder-M15"}),timeout=15) as response:
            data=bytearray()
            while True:
                chunk=response.read(8192)
                if not chunk:break
                data.extend(chunk)
                check(len(data)<=4*1024*1024,"Reference too large")
                report(f"Receiving {name}: {len(data)} bytes")
            data=bytes(data)
    except OSError as exc:
        raise ValueError(f"Could not download {name}. Connect to the internet or select the matching local file manually. {exc}") from exc
    report(f"Downloaded {name}: {len(data)} bytes. Checking SHA-256...")
    check(digest(data)==expected,f"{name} SHA-256 mismatch")
    dest.parent.mkdir(parents=True,exist_ok=True)
    fd,tmp=tempfile.mkstemp(dir=dest.parent)
    try:
        with os.fdopen(fd,"wb") as f: f.write(data)
        os.replace(tmp,dest)
    finally:
        if os.path.exists(tmp): os.unlink(tmp)
    check(matching(dest,expected),f"Cache readback failed: {name}")
    report(f"VERIFIED: {name} | SHA-256 OK | cached")
    return dest
def numbers(s):
    return [int(n,16) if n.startswith("0x") else int(n) for n in re.findall(r"(?<![\w])(?:-1|0x[0-9a-fA-F]+|\d+)",s)]
def eeprom(path):
    b=Path(path).read_bytes()
    if len(b)==128:
        if digest(b)==EE_HASH:return b
        swap=bytes(b[i^1] for i in range(128))
        if digest(swap)==EE_HASH:return swap
    check(len(b)<=4*1024*1024,"EEPROM input is too large")
    text=b.decode("utf-8-sig")
    match=re.search(r"brapboys_default_eeprom\s*\[64\]\s*=\s*\{([^{}]+)\}",text)
    if match:
        vals=numbers(re.sub(r"//[^\r\n]*|/\*[\s\S]*?\*/","",match[1]))
    else:
        words=text.split()
        check(all(re.fullmatch(r"[0-9a-fA-F]{4}",w) for w in words),"Unrecognized EEPROM input")
        vals=[int(w,16) for w in words]
    check(len(vals)==64 and all(0<=v<=65535 for v in vals),"Invalid factory EEPROM")
    result=struct.pack("<64H",*vals)
    check(digest(result)==EE_HASH,"EEPROM does not match the tested World data")
    return result
def rot(v,n):
    v&=255;n&=7
    return ((v<<n)|(v>>(8-n)))&255
def transform(src,key,ind,i,size,sub,alt,shift,extra,extra2):
    pos=i%size if size else 0; group=(i//size)&1 if size else 0; p=pos>>1
    ex=extra[p] if size and p<len(extra) else 0
    ex2=extra2[p] if size and p<len(extra2) else 0
    d=src
    if not size:
        if sub==1:d+=key if i&1 else -key
        elif sub==2:d+=-key if i&1 else key
        elif sub==3:d-=key
        if alt in (0,3):d=rot(d,shift if i&1 else 8-shift)
        elif alt==1:d=rot(d,8-shift)
        elif alt==2:d=rot(d,shift)
    elif sub==3 and alt==0:
        d=src-ind
        if not pos&1:d-=ex
    elif group==0:
        d=rot(src-ind,shift) if pos&1 else rot(src+ind+ex if sub==2 else src-ind-ex,8-shift)
    else:
        d=rot(src-ind,shift) if not pos&1 else rot(src+ex2 if sub==2 else src-ex2,8-shift)
    return d&255
def append_runtime(prefix,ref,ee):
    check(len(prefix)==0xF60000,"M14 prefix length mismatch")
    raw=Path(ref).read_bytes()
    check(digest(raw)==REFS["kaneko_calc3.cpp"],"CALC3 reference SHA-256 mismatch")
    text=raw.decode("utf-8-sig")
    marker="static const int16_t f_calc3_keydata[0x100][0x40] ="
    start=text.find(marker);check(start>=0,"Missing CALC3 key table")
    start=text.index("{",start+len(marker));depth=0;end=start
    for end in range(start,len(text)):
        if text[end]=="{":depth+=1
        elif text[end]=="}":
            depth-=1
            if depth==0:break
    keys=[r for m in re.findall(r"\{([^{}]+)\}",text[start:end+1]) if len(r:=numbers(m))==64]
    check(len(keys)==256,"Unexpected CALC3 key table size")
    extra=[]
    for name,size in (("extra",31),("extra2",30)):
        row=re.search(r"uint8_t\s+"+name+r"\[\]\s*=\s*\{([^{}]+)\}",text)
        check(row is not None,"Missing CALC3 transform table")
        vals=numbers(row[1]);check(len(vals)==size,"Unexpected transform table size");extra.append(vals)
    ee=eeprom(ee);rom=prefix[0x40000:0x60000]
    check(len(rom)==0x20000 and rom[0]==44,"Unexpected MCU layout")
    data=bytearray();meta=bytearray();meta_hex=[];off=0
    for _ in range(44):
        at=1+off;check(at+3<len(rom),"MCU table header outside ROM")
        bso,mode,flags,keyid=rom[at:at+4]
        shift=(flags>>4)&15;sub=flags&3;alt=(flags>>2)&3;ins=max(0,bso-3)
        q=at+bso+1;ib=at+4
        check(q+1<len(rom),"MCU table length outside ROM")
        length=rom[q]|rom[q+1]<<8;start=len(data)
        check(q+2+length<=len(rom) and start+length<=34474,"MCU table outside ROM")
        for i in range(length):
            ind=rom[ib+i%ins] if ins else 0;key=0 if ins else keys[keyid][i&63]
            data.append(transform(rom[q+2+i],key,ind,i,ins,sub,alt,shift,*extra))
        meta.extend(((start<<24)|(length<<8)|mode).to_bytes(6,"little"))
        meta_hex.append(f"{start:05x}{length:04x}{mode:02x}\n")
        off+=bso+1+length+2
    check(len(data)==34474 and len(meta)==264,"Unexpected runtime table sizes")
    check(digest("".join(f"{b:02x}\n" for b in data).encode())=="db1bcad7a3c29f90e947296b37c4ec218332b397be9214d48baf0e076c98c24d","CALC3 data parity mismatch")
    check(digest("".join(meta_hex).encode())=="dedb66558fd646e49318709f0ea61cefa60e8940509f1478809d8f0cf00004fc","CALC3 metadata parity mismatch")
    return prefix+data+meta+ee+struct.pack("<H",sum(rom)&65535)
def assemble(zip_path,ref=None,driver=None,allow_download=False):
    zip_path=Path(zip_path)
    check(zip_path.name.lower()=="brapboys.zip","Choose the World brapboys.zip")
    manifest=json.loads((HERE/"manifest.json").read_text(encoding="utf-8-sig"))
    variant=manifest["variants"][0];recipe=ET.fromstring(variant["recipe"])
    required={int(e.get("crc"),16) for e in recipe.iter("part") if e.get("crc")}
    chips={}
    with zipfile.ZipFile(zip_path) as z:
        for entry in z.infolist():
            if entry.CRC not in required or entry.file_size>64*1024*1024:continue
            b=z.read(entry);crc=zlib.crc32(b)&0xffffffff
            if crc in required:chips[crc]=b
    def part(e):
        if e.get("crc"):
            crc=int(e.get("crc"),16);check(crc in chips,f"Missing or invalid chip: {e.get('name')} (CRC {crc:08X})")
            b=chips[crc];start=int(e.get("offset","0"),0);length=int(e.get("length",str(len(b)-start)),0)
            check(0<=start<=start+length<=len(b),"Invalid chip range");b=b[start:start+length]
        else:b=bytes.fromhex(e.text or "")
        repeat=int(e.get("repeat","1"),0);check(0<=repeat*len(b)<=64*1024*1024,"Invalid repeat")
        return b*repeat
    out=bytearray()
    for e in recipe:
        if e.tag=="part":out.extend(part(e))
        elif e.tag=="interleave":
            width=int(e.get("output"))//8;parts=[(part(p),p.get("map")) for p in e]
            lanes=[]
            for j in range(width-1,-1,-1):
                candidates=[(b,m) for b,m in parts if m[j]!="0"]
                check(len(candidates)==1,"Invalid interleave lane")
                b,m=candidates[0];lanes.append(b[int(m[j])-1::max(map(int,m))])
            check(all(len(l)==len(lanes[0]) for l in lanes),"Interleave lane size mismatch")
            inter=bytearray(width*len(lanes[0]))
            for j,l in enumerate(lanes):inter[j::width]=l
            out.extend(inter)
        else:raise ValueError("Unsupported ROM recipe")
        check(len(out)<=variant["legacy_size"],"ROM prefix too large")
    result=append_runtime(bytes(out),ref or resolve("kaneko_calc3.cpp",allow_download,report=print),driver or resolve("kaneko16.cpp",allow_download,report=print))
    check(len(result)==variant["size"] and digest(result)==ROM_HASH,"Final ROM parity verification failed")
    return result
def save(root,data):
    root=Path(root).resolve()
    relative=Path("Assets/brapboys/common")
    dest=(root if root.parts[-3:]==relative.parts else root/relative)/"brapboys.rom"
    dest.parent.mkdir(parents=True,exist_ok=True)
    if dest.exists():
        check(dest.read_bytes()==data,"Different output already exists; choose another folder")
        return dest
    fd,tmp=tempfile.mkstemp(dir=dest.parent)
    try:
        with os.fdopen(fd,"wb") as f:f.write(data)
        check(Path(tmp).read_bytes()==data,"Write verification failed")
        # Hard link is atomic and refuses overwrite; FAT/exFAT fallback uses exclusive create.
        try:os.link(tmp,dest)
        except FileExistsError:check(dest.read_bytes()==data,"Different output already exists")
        except OSError:
            with dest.open("xb") as f:f.write(data)
        check(dest.read_bytes()==data,"Readback verification failed")
    finally:
        if os.path.exists(tmp):os.unlink(tmp)
    return dest
def gui():
    import tkinter as tk
    from tkinter import filedialog,messagebox
    from concurrent.futures import ThreadPoolExecutor
    from queue import Queue,Empty
    pool=ThreadPoolExecutor(max_workers=1)
    events=Queue()
    root=tk.Tk();root.title("BAZSET | B.Rap Boys Pocket M15 ROM Builder")
    root.configure(bg="#141c32");root.resizable(False,False)
    fields=[tk.StringVar() for _ in range(4)];status=tk.StringVar(value="Checking compatible MAME references...")
    def label(t):tk.Label(root,text=t,bg="#141c32",fg="#efc34a",font=("Arial",12,"bold")).pack(anchor="w",padx=20,pady=(12,0))
    label("BAZSET - B.RAP BOYS - POCKET M15")
    tk.Label(root,text="Choose your World brapboys.zip and Pocket SD destination.",bg="#141c32",fg="white").pack(padx=20,pady=6)
    def entry(i,title,folder=False):
        label(title);frame=tk.Frame(root,bg="#141c32");frame.pack(padx=20,pady=4,fill="x")
        tk.Entry(frame,textvariable=fields[i],width=65).pack(side="left")
        def choose():
            v=filedialog.askdirectory() if folder else filedialog.askopenfilename(filetypes=[("All files","*")])
            if v:fields[i].set(v)
        tk.Button(frame,text="Browse",command=choose).pack(side="left",padx=8)
    entry(0,"01  YOUR WORLD brapboys.zip")
    entry(1,"02  OUTPUT / POCKET SD ROOT",True)
    entry(2,"CALC3 reference (automatic; manual fallback)")
    entry(3,"MAME driver / EEPROM (automatic; manual fallback)")
    def show(event):
        status.set(event)
        if not event.startswith("Receiving "):
            log.config(state="normal");log.insert("end",event+"\n");log.see("end");log.config(state="disabled")
    def work(allowed,force):
        paths=[];errors=[]
        for name in REFS:
            try:paths.append(str(resolve(name,allowed,force,events.put)))
            except Exception as exc:paths.append("");errors.append(str(exc))
        return paths,errors
    def poll(f,done):
        while True:
            try:show(events.get_nowait())
            except Empty:break
        if f.done():done(f)
        else:root.after(75,lambda:poll(f,done))
    def load_refs(force):
        allowed=False
        if force or not cache_ready():
            allowed=messagebox.askyesno("BAZSET | Download permission",
                "Download the two required MAME references from official GitHub?\n\n"
                "1. kaneko_calc3.cpp\n2. kaneko16.cpp\n\n"
                "Source: raw.githubusercontent.com/mamedev/mame\n"
                "Both files will be SHA-256 verified and cached locally.\n"
                "No game ROMs are downloaded or uploaded.\n\n"
                "Yes = download now. No = verified cache or manual Browse.",default="no")
            if not allowed:show("Download declined. No Internet connection will be made.")
        button.config(state="disabled");download.config(state="disabled")
        def ready(f):
            paths,errors=f.result()
            for i,p in enumerate(paths,2):
                if p and (force and allowed or not fields[i].get()):fields[i].set(p)
            for error in errors:show(error)
            status.set("Both references verified. Select ZIP and destination." if not errors else "Reference missing. Download references or Browse.")
            button.config(state="normal");download.config(state="normal")
        poll(pool.submit(work,allowed,force and allowed),ready)
    def build():
        src,dst,ref,ee=(v.get().strip() for v in fields)
        if not src or not dst:messagebox.showerror("Missing input","Choose brapboys.zip and destination.");return
        if not ref or not ee:messagebox.showerror("Missing reference","Download both references with permission or select them using Browse.");return
        button.config(state="disabled");download.config(state="disabled");status.set("Verifying and building M15 ROM...")
        def finished(f):
            try:
                path=f.result();status.set("PASS - verified 16,156,724 bytes");messagebox.showinfo("ROM ready",str(path)+"\nHappy Gaming!")
            except Exception as exc:status.set("ERROR - ROM not created");messagebox.showerror("ROM builder",str(exc))
            finally:button.config(state="normal");download.config(state="normal")
        poll(pool.submit(lambda:save(dst,assemble(src,ref,ee))),finished)
    actions=tk.Frame(root,bg="#141c32");actions.pack(pady=12)
    button=tk.Button(actions,text="VERIFY & BUILD ROM",command=build,state="disabled");button.pack(side="left",padx=4)
    download=tk.Button(actions,text="Download references",command=lambda:load_refs(True),state="disabled");download.pack(side="left",padx=4)
    tk.Label(root,textvariable=status,bg="#141c32",fg="white",wraplength=550).pack(padx=20,pady=4)
    log=tk.Text(root,width=80,height=9,bg="#08131f",fg="white",state="disabled",wrap="word");log.pack(padx=20,pady=6)
    tk.Label(root,text="patreon.com/bazset | x.com/bazset_ | Happy Gaming!",bg="#141c32",fg="#efc34a").pack(pady=(0,16))
    root.after(100,lambda:load_refs(False));root.mainloop();pool.shutdown(wait=False)
def main():
    p=argparse.ArgumentParser(description="BAZSET B.Rap Boys Pocket M15 ROM Builder")
    p.add_argument("archive",nargs="?");p.add_argument("destination",nargs="?")
    p.add_argument("--calc3");p.add_argument("--driver");p.add_argument("--verify-only",action="store_true")
    p.add_argument("--allow-download",action="store_true",help="Explicit permission to download missing verified MAME references")
    a=p.parse_args()
    if not a.archive:gui();return
    result=assemble(a.archive,a.calc3,a.driver,a.allow_download)
    if not a.verify_only:
        check(a.destination,"Choose a destination directory");print(save(a.destination,result))
    print(f"PASS {digest(result)} {len(result)} bytes")
if __name__=="__main__":
    try:main()
    except Exception as exc:print("ERROR:",exc,file=sys.stderr);sys.exit(1)
