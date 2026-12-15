# SPDX-License-Identifier: BSD-3-Clause
"""BAZSET UPL Arcade Collection ROM Builder. No ROM data bundled."""
import argparse, hashlib, json, pathlib, sys, zipfile, zlib
from contextlib import ExitStack
from gfx_lineswap import permutation
from pack_robokid_rom import REGIONS
from mc8123_decode import decode
MANIFEST=json.loads(pathlib.Path(__file__).with_name("rom_manifest.json").read_text())
TITLES={"robokid":"Atomic Robo-Kid","mnight":"Mutant Night","arkarea":"Ark Area","ninjakd2":"Ninja-Kid II","omegaf":"Omega Fighter"}
TITLES.update({
    "ninjakd2a":"Ninja-Kid II (Set 2)", "ninjakd2b":"Ninja-Kid II (Set 3)",
    "ninjakd2c":"Ninja-Kid II (Set 4)", "rdaction":"Rad Action", "jt104":"JT 104",
    "mnightj":"Mutant Night (Japan)", "robokidj":"Atomic Robo-Kid (Japan Type-2 Set 1)",
    "robokidj2":"Atomic Robo-Kid (Japan Type-2 Set 2)", "robokidj3":"Atomic Robo-Kid (Japan)",
    "omegafa":"Omega Fighter (Set 2)", "omegafs":"Omega Fighter Special",
})
def build(name, source, output):
    item=MANIFEST[name]
    regions={}
    source=pathlib.Path(source)
    parent=source.with_name(item["parent"]+".zip")
    paths=[source] if source==parent else [source,parent]
    with ExitStack() as stack:
        archives=[stack.enter_context(zipfile.ZipFile(path)) for path in paths if path.is_file()]
        if not archives:raise ValueError("No source ZIP found")
        index={(i.CRC,i.file_size):(z,i) for z in reversed(archives) for i in z.infolist()}
        for region,desc in item["regions"].items():
            b=bytearray(desc["size"])
            for load in desc["loads"]:
                crc=int(load["crc"],16)
                info=index.get((crc,load["length"]))
                if not info: raise ValueError(f"Missing or incorrect ROM: {load['name']} ({load['crc']})")
                z,info=info;data=z.read(info)
                if hashlib.sha1(data).hexdigest()!=load["sha1"] or zlib.crc32(data)!=crc:
                    raise ValueError(f"Hash mismatch: {load['name']}")
                for offset,count,source_offset in load["copies"]:
                    if offset+count>len(b) or source_offset+count>len(data):raise ValueError("Invalid metadata")
                    b[offset:offset+count]=data[source_offset:source_offset+count]
            regions[region]=bytes(b)
    if item["mode"]==0:
        if "soundcpu:key" in regions:
            regions["soundcpu"],opcodes=decode(regions["soundcpu"],regions["soundcpu:key"])
        else:
            full=regions["soundcpu"]
            if len(full)!=0x20000:raise ValueError("Invalid decrypted sound image")
            regions["soundcpu"]=full[:0x10000];opcodes=full[0x10000:0x18000]
        regions["tiles2"]=opcodes.ljust(65536,b"\0")+regions["pcm"]
    packed=bytearray()
    for region,base,size in REGIONS:
        b=regions.get("maincpu" if region=="main" else region,b"")
        if item["mode"] in (0,1,5) and region in ("chars","sprites","tiles1"):
            b=permutation(b,13 if region=="chars" else 14)
            # 1536 physical tiles: wrap 0x600..0x7ff to 0..0x1ff.
            if region in ("sprites","tiles1") and len(b)==0x30000: b+=b[:0x10000]
        if region=="sprites" and len(b)==0x20000:b+=b
        if len(b)>size or len(packed)!=base:raise ValueError("Invalid region layout")
        packed.extend(b.ljust(size,b"\0"))
    packed.extend(b"UPL"+bytes([item["mode"]]))
    if len(packed)!=2260996:raise ValueError("Invalid image size")
    output=pathlib.Path(output);output.mkdir(parents=True,exist_ok=True)
    dest=output/(name+".rom")
    temp=dest.with_suffix(".tmp")
    temp.write_bytes(packed);temp.replace(dest)
    return dest,hashlib.sha256(packed).hexdigest()
def gui():
    import tkinter as tk
    from tkinter import ttk, filedialog,messagebox,scrolledtext
    root=tk.Tk();root.title("BAZSET | UPL Arcade Collection ROM Builder")
    root.geometry("760x590");root.minsize(610,300)
    frame=ttk.Frame(root,padding=18);frame.pack(fill="both",expand=True)
    ttk.Label(frame,text="UPL Arcade Collection",font=("Segoe UI",22,"bold")).pack(anchor="w")
    ttk.Label(frame,text="Build Pocket ROMs from your own verified MAME ZIP files.").pack(anchor="w",pady=(0,14))
    src=tk.StringVar();dst=tk.StringVar();status=None
    for title,var in (("MAME ZIP folder",src),("Output ROM folder",dst)):
        ttk.Label(frame,text=title).pack(anchor="w")
        row=ttk.Frame(frame);row.pack(fill="x",pady=(0,8))
        ttk.Entry(row,textvariable=var).pack(side="left",fill="x",expand=True)
        ttk.Button(row,text="Browse...",command=lambda v=var:v.set(filedialog.askdirectory() or v.get())).pack(side="left",padx=(8,0))
    def run():
        if not src.get() or not dst.get():messagebox.showerror("Folders required","Select both directories.");return
        lines=[]
        for name,title in TITLES.items():
            z=pathlib.Path(src.get())/(name+".zip")
            if not z.is_file() and not z.with_name(MANIFEST[name]["parent"]+".zip").is_file():lines.append(title+": ZIP not found");continue
            try:
                dest,sha=build(name,z,dst.get())
                lines.append(title+": OK ("+dest.name+")")
            except Exception as e:lines.append(title+": "+str(e))
        status.configure(state="normal");status.delete("1.0","end");status.insert("1.0","\n".join(lines));status.configure(state="disabled")
    ttk.Button(frame,text="Build all available games",command=run).pack(anchor="w",pady=4)
    status=scrolledtext.ScrolledText(frame,wrap="word",height=18);status.pack(fill="both",expand=True,pady=(8,0));status.insert("1.0","Select the folders containing your ZIPs and Pocket ROM output.");status.configure(state="disabled")
    root.mainloop()
if __name__=="__main__":
    if len(sys.argv)==1:gui()
    else:
        p=argparse.ArgumentParser();p.add_argument("set",choices=TITLES);p.add_argument("zip");p.add_argument("output");a=p.parse_args()
        dest,sha=build(a.set,a.zip,a.output);print(dest,sha)





