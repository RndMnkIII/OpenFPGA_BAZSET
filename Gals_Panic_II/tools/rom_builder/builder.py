
"""BAZSET Gals Panic II Pocket ROM Builder. No game ROM bytes embedded."""
from pathlib import Path
from contextlib import ExitStack
import argparse,hashlib,json,sys,zipfile,zlib,xml.etree.ElementTree as ET
import threading
import os
import tempfile
import stat

ROOT=Path(getattr(sys,"_MEIPASS",Path(__file__).resolve().parent))
REGIONS={
 "asia":("Gals Panic II (Asia).rom",0x2a00000,bytes.fromhex("BA4002A000000000")),
 "english":("Gals Panic II (English).rom",0x2a00000,bytes.fromhex("BA4002A000000000")),
 "special":("Gals Panic II - Special Edition.rom",0x2a80000,bytes.fromhex("BA4102A800000000")),
 "quiz":("Gals Panic II - Quiz Version.rom",0x2ac0000,bytes.fromhex("BA4202AC00000000")),
}
EXPECTED={
 "asia":"a6635e316d5a21bbb8d3fcff8f6021fdb4253ba41a85465e24c161600f6b2846",
 "english":"a4dd89e6bde5815949ad2cd896a3538e34e6e8c22e6a94fbb61c070146b737cf",
 "special":"388578e4c22d08432f1c2fe2146ab6fda365d2e2abea38068c950765dcf234fc",
 "quiz":"ecc53aa534a26b721c9986548108e61849d33c418340ca47d12b6c1b1a0d4e36",
}
def need(ok,msg):
    if not ok: raise ValueError(msg)
def sha(data): return hashlib.sha256(data).hexdigest()
def file_sha(path):
    h=hashlib.sha256()
    with path.open("rb") as f:
        for b in iter(lambda:f.read(1<<20),b""):h.update(b)
    return h.hexdigest()
def load_recipe(region):
    name,size,header=REGIONS[region]
    root=ET.parse(ROOT/"recipes"/Path(name).with_suffix(".mra")).getroot()
    metadata=root.find("rom[@index='1']/part")
    need(metadata is not None and bytes.fromhex(metadata.text)==header[:6],"Recipe descriptor mismatch")
    r=root.find("rom[@index='0']")
    need(r is not None,"Recipe lacks payload")
    return r

def part(e,archives,cache):
    if e.get("name") is None:
        pattern=bytes.fromhex(e.text or "")
        repeat=int(e.get("repeat","1"),0)
        need(pattern and 0<repeat<=0x2ac0000 and len(pattern)*repeat<=0x2ac0000,
             "Invalid fill pattern")
        return pattern*repeat
    crc=int(e.attrib["crc"],16)
    offset=int(e.get("offset","0"),0)
    length=int(e.attrib["length"],0)
    need(offset>=0 and length>0,"Invalid chip slice")
    if crc not in cache:
        infos=archives.get(crc,[])
        if not infos:raise ValueError(f"Missing chip {e.get('name')} (CRC {crc:08x}); add the parent/clone ZIP(s).")
        failures=[]
        for z,i in infos:
            try:
                need(i.file_size<=0x1000000 and i.file_size>=offset+length,"Chip size out of range")
                b=z.read(i);need(zlib.crc32(b)==crc,"CRC mismatch")
                cache[crc]=b
                break
            except Exception as exc:
                failures.append(f"{i.filename}: {exc}")
        need(crc in cache,f"No valid source for {e.get('name')} CRC {crc:08x}: "+ "; ".join(failures))
    b=cache[crc]
    need(offset+length<=len(b),f"Chip slice exceeds verified source: {e.get('name')}")
    return b[offset:offset+length]

def interleave(e,archives,cache):
    need(e.get("output")=="16","Unsupported interleave width")
    parts={x.attrib["map"]:part(x,archives,cache) for x in e}
    need(len(parts)==len(e) and all(x.tag=="part" for x in e),"Invalid interleave parts")
    if set(parts)=={"01","10"}:
        a,b=parts["01"],parts["10"]
        need(len(a)==len(b),"Unequal interleave lanes")
        out=bytearray(len(a)*2);out[::2]=a;out[1::2]=b
    elif set(parts)=={"21"}:
        a=parts["21"];need(len(a)%2==0,"Odd byte-swap length")
        out=bytearray(len(a));out[::2]=a[1::2];out[1::2]=a[::2]
    else:raise ValueError(f"Unsupported map {list(parts)}")
    return out

def assemble(region,paths,verify_expected=True):
    name,size,header=REGIONS[region]
    r=load_recipe(region)
    with ExitStack() as es:
        archives={}
        for p in paths:
            z=es.enter_context(zipfile.ZipFile(p))
            for i in z.infolist():
                if not i.is_dir():archives.setdefault(i.CRC,[]).append((z,i))
        cache={};out=bytearray(header)
        for e in r:
            if e.tag=="part": out.extend(part(e,archives,cache))
            elif e.tag=="interleave":out.extend(interleave(e,archives,cache))
            else:raise ValueError(f"Unsupported operation {e.tag}")
            need(len(out)<=size+8,"Recipe overflow")
    need(len(out)==size+8,"Incorrect asset length")
    for base,limit in [(8,0x100000),(8+0x100000,0x40000)]:
        sp=int.from_bytes(out[base:base+4],"big")
        pc=int.from_bytes(out[base+4:base+8],"big")
        need(sp&1==0 and 0x100000<=sp<=0x140000 and pc&1==0 and 0<pc<limit,
             f"Invalid 68000 vectors at offset {base-8:#x}: SP={sp:#x}, PC={pc:#x}")
    if verify_expected and region in EXPECTED:
        need(sha(out)==EXPECTED[region],"Output differs from verified recipe hash")
    return name,out

def strict_json(path):
    def unique(pairs):
        d={}
        for k,v in pairs:
            need(k not in d,"Duplicate JSON key: "+k)
            d[k]=v
        return d
    need(path.is_file() and 0<path.stat().st_size<8192,"Missing/oversized SD metadata: "+str(path))
    return json.loads(path.read_text(encoding="utf-8"),object_pairs_hook=unique)

def plain_install_path(path,allow_missing=False):
    """Reject symlinks, Windows junctions, mount points and other reparse links."""
    p=Path(os.path.abspath(path))
    # Check the path itself and its ancestors without resolving through links.
    for q in [*reversed(p.parents),p]:
        try:s=os.lstat(q)
        except FileNotFoundError:
            if allow_missing:continue
            raise
        need(not stat.S_ISLNK(s.st_mode) and not (getattr(s,"st_file_attributes",0)&0x400),
             "Refusing redirected SD path: "+str(q))
    return p

def verify_sd_install(root):
    root=plain_install_path(root)
    for name in ("Cores","Assets","Cores/bazset.GalsPanic2/core.json",
                 "Cores/bazset.GalsPanic2/data.json","Cores/bazset.GalsPanic2/bitstream.rbf_r"):
        plain_install_path(root/name)
    need((root/"Cores").is_dir() and (root/"Assets").is_dir(),"Select Pocket SD root containing Cores and Assets")
    p=root/"Cores"/"bazset.GalsPanic2"
    core=strict_json(p/"core.json")["core"]
    m=core["metadata"]
    need(core["magic"]=="APF_VER_1" and m["author"]=="bazset" and m["shortname"]=="GalsPanic2" and m["platform_ids"]==["galpani2"] and m["version"] in {"0.12.0-preview","0.22.0-preview","0.23.0-preview","0.24.0-memguard-preview"},"Install matching P012/P022/P023/P024 Memguard GP2 Pocket core before direct SD installation")
    need(core["cores"]==[{"name":"default","id":0,"filename":"bitstream.rbf_r"}],"Unexpected FPGA declaration")
    data=strict_json(p/"data.json")
    need(data=={"data":{"magic":"APF_VER_1","data_slots":[{"name":"GP2 ROM image","id":0,"required":True,"parameters":8,"extensions":["rom"],"size_maximum":44826632,"address":"0x00000000"}]}},"Incompatible slot 0: expected .rom plus eight descriptor bytes")
    image=p/"bitstream.rbf_r"
    need(image.is_file() and 0<image.stat().st_size<7*1024*1024,"Install complete compressed Pocket bitstream first")
    if "chip32_vm" in core["framework"]:
        vm=plain_install_path(p/"gp2_loader.bin")
        need(core["framework"]["chip32_vm"]=="gp2_loader.bin" and vm.is_file() and vm.stat().st_size==406 and file_sha(vm)=="2072c71dab7a99e677b84491bbed48e4aaa7bd3d4f2a4fcc53b88084e1ffb6b5","Explicit loader missing or changed")

def publish_new(tmp,dest):
    # Both paths share the output directory. Windows rename refuses existing
    # destinations. POSIX hard-link creation is atomic/no-replace. Unsupported
    # filesystems fail closed instead of exposing a partially copied .rom.
    if os.name=="nt":
        os.rename(tmp,dest)
    else:
        os.link(tmp,dest)
        tmp.unlink()

def build(paths,regions,output,install=False,log=print):
    need(paths and regions,"Choose at least one ROM ZIP and version")
    need(len(regions)==len(set(regions)) and all(r in REGIONS for r in regions),"Duplicate or unknown region")
    output=Path(output)
    if install:
        output=plain_install_path(output)
        verify_sd_install(output)
        output=plain_install_path(output/"Assets"/"galpani2"/"common",allow_missing=True)
    output.mkdir(parents=True,exist_ok=True)
    identity=None
    if install:
        plain_install_path(output)
        s=output.stat();identity=(s.st_dev,s.st_ino)
    def check_target(dest=None):
        if install:
            plain_install_path(output)
            s=output.stat()
            need((s.st_dev,s.st_ino)==identity and output.is_dir(),
                 "SD output directory changed during build")
            if dest is not None:plain_install_path(dest,allow_missing=True)
    staged=[]
    try:
        for region in regions:
            log(f"Checking source CRCs and assembling {region}...")
            name,b=assemble(region,paths)
            digest=sha(b);dest=output/name
            check_target(dest)
            if dest.exists():
                need(dest.is_file() and file_sha(dest)==digest,f"Refusing to overwrite different file: {dest}")
                log(f"Already correct: {dest.name}")
                staged.append((dest,None,digest))
                del b;continue
            with tempfile.NamedTemporaryFile(dir=output,prefix=".gp2_",suffix=".tmp",delete=False) as f:
                tmp=Path(f.name)
                staged.append((dest,tmp,digest));f.write(b);f.flush();os.fsync(f.fileno())
            del b
            need(file_sha(tmp)==digest,"Write verification failed")
            log(f"Verified {name} ({tmp.stat().st_size:,} bytes) SHA-256 {digest}")
        # Recheck existing assets before first new publication; an external
        # change during assembly must not be reported as an idempotent success.
        for dest,tmp,digest in staged:
            check_target(dest)
            if tmp is None:
                need(dest.is_file() and file_sha(dest)==digest,
                     "Previously verified output changed: "+str(dest))
        for dest,tmp,digest in staged:
            check_target(dest)
            if tmp is not None:
                # Publish only a complete, verified same-directory temporary.
                check_target(tmp)
                need(file_sha(tmp)==digest,"Staged file changed before publication")
                publish_new(tmp,dest)
                need(file_sha(dest)==digest,"Final write verification failed")
                log(f"Saved {dest}")
        # Every selected output, including already-present files, is verified
        # together at completion (per-file atomic publication is unchanged).
        for dest,_,digest in staged:
            check_target(dest)
            need(dest.is_file() and file_sha(dest)==digest,
                 "Selected output changed before completion: "+str(dest))
        log("SUCCESS: selected assets are verified against the P012 ROM layout.")
        return [str(dest) for dest,_,_ in staged]
    # Do not delete already verified, published assets after a subsequent
    # publication failure. Each file remains independently complete.
    finally:
        for _,tmp,_ in staged:
            if tmp is not None:
                # Never follow a replaced SD directory/reparse path to clean
                # elsewhere. A possible orphan in the original folder is safer.
                try:check_target(tmp)
                except (OSError,ValueError):
                    log("WARNING: SD path changed; temporary cleanup withheld: "+str(tmp))
                    continue
                tmp.unlink(missing_ok=True)

def cli(argv):
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--archives",nargs="+",type=Path,required=True)
    p.add_argument("--region",choices=[*REGIONS,"all"],default="all")
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--install",action="store_true")
    p.add_argument("--report",type=Path)
    a=p.parse_args(argv);lines=[]
    def log(s):
        lines.append(str(s))
        if sys.stdout:print(s,flush=True)
    report_tmp=None
    report_validated=False
    try:
        if a.report:
            need(a.report.suffix.lower()==".json" and not os.path.lexists(a.report),"Report must be a new .json path")
            # Reserve a writable same-directory temporary before assembling.
            # A missing directory or initial permission failure cannot leave ROM
            # outputs behind while the caller receives a report error.
            with tempfile.NamedTemporaryFile(dir=a.report.parent,prefix=".gp2_report_",suffix=".tmp",delete=False) as f:
                report_tmp=Path(f.name)
            report_validated=True
        result={"status":"pass","files":build(a.archives,list(REGIONS) if a.region=="all" else [a.region],a.output,a.install,log)}
        code=0
    except Exception as e:
        log(f"ERROR: {e}");result={"status":"fail","error":str(e)};code=1
    try:
        if report_validated:
            report_bytes=json.dumps(dict(result,log=lines),indent=2).encode("utf-8")
            with report_tmp.open("wb") as f:
                f.write(report_bytes);f.flush();os.fsync(f.fileno())
            need(file_sha(report_tmp)==sha(report_bytes),"Report write verification failed")
            publish_new(report_tmp,a.report)
            need(file_sha(a.report)==sha(report_bytes),"Final report verification failed")
    except Exception as e:
        log(f"ERROR: report not written (no overwrite): {e}")
        if code==0:log("The selected files were verified and published before the report failed.")
        return 1
    finally:
        if report_tmp is not None:report_tmp.unlink(missing_ok=True)
    return code


def gui():
    import tkinter as tk
    from tkinter import ttk,filedialog,messagebox
    import queue
    app=tk.Tk();app.title("BAZSET | Gals Panic II Pocket ROM Builder")
    app.geometry("730x540");app.minsize(620,470)
    frame=ttk.Frame(app,padding=18);frame.pack(fill="both",expand=True)
    ttk.Label(frame,text="Gals Panic II ? Pocket ROM Builder",font=("Segoe UI",17,"bold")).pack(anchor="w")
    ttk.Label(frame,text="Select your MAME archives and game versions. No ROMs are bundled.").pack(anchor="w",pady=(0,15))
    paths=[];out=tk.StringVar();install=tk.BooleanVar(value=False);selected={k:tk.BooleanVar(value=True) for k in REGIONS}
    archive_label=tk.StringVar(value="No ZIP archives selected")
    def choose_archives():
        a=filedialog.askopenfilenames(filetypes=[("MAME ROM ZIP","*.zip")])
        if a: paths[:]=a;archive_label.set(", ".join(Path(x).name for x in paths))
    ttk.Button(frame,text="Choose MAME ZIP archives...",command=choose_archives).pack(anchor="w")
    ttk.Label(frame,textvariable=archive_label,wraplength=650).pack(anchor="w",pady=(4,10))
    for k,(n,*_) in REGIONS.items():ttk.Checkbutton(frame,text=Path(n).stem,variable=selected[k]).pack(anchor="w")
    row=ttk.Frame(frame);row.pack(fill="x",pady=(14,0))
    ttk.Entry(row,textvariable=out).pack(side="left",fill="x",expand=True)
    def choose_out():
        a=filedialog.askdirectory()
        if a:out.set(a)
    ttk.Button(row,text="Browse...",command=choose_out).pack(side="left",padx=(8,0))
    ttk.Checkbutton(frame,text="Install directly to Pocket SD card (select SD root)",variable=install).pack(anchor="w")
    log_box=tk.Text(frame,height=8,wrap="word",state="disabled");log_box.pack(fill="both",expand=True,pady=10)
    q=queue.Queue()
    busy=False
    def close():
        if busy:
            messagebox.showwarning("ROM assembly in progress","Wait for file verification and publication to finish before closing.")
        else:app.destroy()
    app.protocol("WM_DELETE_WINDOW",close)
    def write(s):
        log_box.configure(state="normal");log_box.insert("end",str(s)+"\n");log_box.see("end");log_box.configure(state="disabled")
    def poll():
        nonlocal busy
        while not q.empty():
            s=q.get()
            if s is None:
                busy=False
                button.configure(state="normal")
            else:write(s)
        app.after(120,poll)
    def go():
        nonlocal busy
        if busy:return
        regions=[k for k,v in selected.items() if v.get()]
        if not paths or not regions or not out.get():messagebox.showerror("Missing selection","Choose ZIP archives, game versions and an output directory.");return
        ps=list(paths);o=out.get();inst=install.get();busy=True;button.configure(state="disabled")
        def work():
            try:build(ps,regions,o,inst,q.put)
            except Exception as e:q.put(f"ERROR: {e}")
            finally:q.put(None)
        threading.Thread(target=work,daemon=False).start()
    button=ttk.Button(frame,text="Build verified .rom files",command=go);button.pack(anchor="e")
    poll();app.mainloop()

if __name__=="__main__":
    if len(sys.argv)>1:sys.exit(cli(sys.argv[1:]))
    gui()
