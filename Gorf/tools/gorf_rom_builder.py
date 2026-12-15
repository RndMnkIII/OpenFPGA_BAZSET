from pathlib import Path
import hashlib,zipfile,zlib,sys
MEMBERS = [("gorf-a.bin",0x5b348321),("gorf-b.bin",0x62d6de77),("gorf-c.bin",0x1d3bc9c9),("gorf-d.bin",0x70046e56),("gorf-e.bin",0x2d456eb5),("gorf-f.bin",0xf7e4e155),("gorf-g.bin",0x4e2bd9b9),("gorf-h.bin",0xfe7b863d)]
# Manifest from pinned upstream Gorf.mra; data must be provided by the owner.
def build(source, output):
    with zipfile.ZipFile(source) as z:
        raw=bytearray()
        for name,crc in MEMBERS:
            hits=[i for i in z.infolist() if i.filename==name]
            if len(hits)!=1 or hits[0].file_size!=4096 or hits[0].CRC!=crc:
                raise ValueError("Missing or incorrect ROM chip: "+name)
            chunk=z.read(hits[0])
            if zlib.crc32(chunk)!=crc: raise ValueError("CRC mismatch: "+name)
            raw.extend(chunk)
    if len(raw)!=32768 or hashlib.md5(raw).hexdigest()!="cf4fe2ecfdc33a1dd4ee9e000a1c7bc2":
        raise ValueError("Combined program verification failed")
    # Same port substitution as the licensed upstream MiSTer loader for Gorf.
    raw[0x33fb]=0x14
    output=Path(output)
    if output.exists(): raise FileExistsError("Choose a new output path: "+str(output))
    with output.open("xb") as f: f.write(raw)
    return hashlib.sha256(raw).hexdigest()
def gui():
    import tkinter as tk
    from tkinter import filedialog,messagebox
    root=tk.Tk();root.title("BAZSET Gorf ROM Builder")
    root.geometry("650x175")
    path=tk.StringVar()
    def browse():
        v=filedialog.askopenfilename(title="Select your authorized gorf.zip",filetypes=[("ZIP files","*.zip")])
        if v: path.set(v)
    def make():
        out=filedialog.asksaveasfilename(initialfile="gorf.rom",defaultextension=".rom")
        if out:
            try: messagebox.showinfo("Success","Verified and built "+out+"\nSHA256 "+build(path.get(),out))
            except Exception as e: messagebox.showerror("Unable to build",str(e))
    tk.Label(root,text="Select your own Gorf World game ROM ZIP (eight verified 4 KiB chips).").pack(pady=12)
    row=tk.Frame(root);row.pack(fill="x",padx=15)
    tk.Entry(row,textvariable=path).pack(side="left",fill="x",expand=True)
    tk.Button(row,text="Browse...",command=browse).pack(side="right")
    tk.Button(root,text="Build gorf.rom",command=make).pack(pady=18)
    tk.Label(root,text="Speech is disabled; no Votrax ROM is required.").pack()
    root.mainloop()
if __name__=="__main__":
    if len(sys.argv)==3: print(build(sys.argv[1],sys.argv[2]))
    elif len(sys.argv)==1: gui()
    else: raise SystemExit("Usage: python gorf_rom_builder.py [gorf.zip gorf.rom]")

