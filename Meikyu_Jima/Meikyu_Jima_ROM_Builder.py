"""Offline Meikyu Jima M77 board-image converter. No ROM data or downloads."""
import argparse
from pathlib import Path
from zipfile import ZipFile
from zlib import crc32
from hashlib import sha256

# CRC and length metadata from the user's original Japanese MRA.
SPEC = [
    ("mqj_a-p0-.ic4", 0x8000, 0x9cef394a),
    ("mqj_a-b0-.ic37", 0x10000, 0xd9bcf4cd),
    ("mqj_a-b1-.ic38", 0x10000, 0x54a0abe1),
    ("mqj_a-sp-.ic34", 0x10000, 0xbbcf3582),
    ("mqj_a-v0-.ic31", 0x10000, 0x54762956),
    ("mqj_a-c0-.ic71", 0x10000, 0x975585c5),
    ("mqj_a-c1-.ic72", 0x10000, 0x49d9936d),
    ("mqj_a-00-.ic97", 0x40000, 0x7fb0c58f),
    ("mqj_a-10-.ic95", 0x40000, 0x3a189205),
]
SIZE=0xf0000

def weave(a,b):
    if len(a)!=len(b): raise ValueError("Unequal interleave lanes")
    out=bytearray(len(a)*2);out[0::2]=a;out[1::2]=b
    return out

def sort_region(raw,width,rot):
    # JTFRAME gfx_sort: rotate the address field starting at bit 1.
    result=bytearray(len(raw)); mask=(1<<width)-1
    for i,v in enumerate(raw):
        field=(i>>1)&mask
        dest=(i&~(mask<<1))|((((field<<rot)|(field>>(width-rot)))&mask)<<1)
        result[dest]=v
    return result

def pack(chips):
    for (_,size,_),chip in zip(SPEC,chips,strict=True):
        if len(chip)!=size: raise ValueError("Wrong chip length")
    a,b,c,s,p,t0,t1,o0,o1=chips
    out=a+b+c+bytes([255])*0x8000+s+p+sort_region(weave(t0,t1),4,1)+sort_region(weave(o0,o1),6,2)
    if len(out)!=SIZE: raise RuntimeError("Incorrect image length")
    return out

def load_local(path):
    with ZipFile(path) as z:
        chips=[]
        for name,size,crc in SPEC:
            matches=[m for m in z.infolist() if not m.is_dir() and m.file_size==size and m.CRC==crc]
            if len(matches)!=1:
                raise ValueError(f"Missing or ambiguous verified Japanese chip: {name}")
            content=z.read(matches[0])
            if len(content)!=size or crc32(content)&0xffffffff!=crc:
                raise ValueError(f"CRC mismatch: {name}")
            chips.append(content)
    return pack(chips)

def convert(source,destination):
    image=load_local(source)
    destination=Path(destination)
    if destination.exists(): raise FileExistsError(f"File exists: {destination}")
    with destination.open("xb") as f: f.write(image)
    return f"Created {destination.name}: {len(image):,} bytes\nSHA-256 {sha256(image).hexdigest()}"

def self_test():
    chips=[bytes(((i*17+(i>>8)+k*29)&255) for i in range(n)) for k,(_,n,_) in enumerate(SPEC)]
    image=pack(chips)
    assert image[:0x8000]==chips[0] and image[0x28000:0x30000]==b"\xff"*0x8000
    assert image[0x30000:0x40000]==chips[3] and image[0x40000:0x50000]==chips[4]
    for base,raw,width,rot in ((0x50000,weave(chips[5],chips[6]),4,1),(0x70000,weave(chips[7],chips[8]),6,2)):
        for i,v in enumerate(raw):
            if width==4: target=(i&~0x1e)|(((i>>1)&7)<<2)|(((i>>4)&1)<<1)
            else: target=(i&~0x7e)|(((i>>1)&15)<<3)|(((i>>5)&3)<<1)
            assert image[base+target]==v
    print(f"PASS all {len(image):,} synthetic image bytes; region order and graphics lanes")
    return 0

def gui():
    import tkinter as tk
    from tkinter import ttk,filedialog,messagebox
    root=tk.Tk();root.title("BAZSET • Meikyū Jima ROM Builder");root.geometry("570x260")
    panel=ttk.Frame(root,padding=18);panel.pack(fill="both",expand=True)
    ttk.Label(panel,text="Meikyū Jima (Japan)",font=("Segoe UI",16,"bold")).pack(anchor="w")
    ttk.Label(panel,text="Convert a locally supplied, legally obtained original arcade ROM archive.\nThe converter does not download or include game ROMs.").pack(anchor="w",pady=(8,10))
    accepted=tk.BooleanVar()
    ttk.Checkbutton(panel,text="I have the rights to use the selected game files.",variable=accepted).pack(anchor="w",pady=4)
    def choose():
        if not accepted.get(): messagebox.showwarning("Confirmation","Confirm that you have the rights to use the game files.");return
        source=filedialog.askopenfilename(title="Select original Japanese archive",filetypes=[("ZIP archive","*.zip")])
        if not source:return
        destination=filedialog.asksaveasfilename(title="Save board image",initialfile="kikcubic.rom",defaultextension=".rom",filetypes=[("Pocket ROM image","*.rom")])
        if not destination:return
        try: messagebox.showinfo("Conversion completed",convert(source,destination))
        except Exception as e:messagebox.showerror("Conversion failed",str(e))
    ttk.Button(panel,text="Select local ZIP and convert",command=choose).pack(anchor="w",pady=(12,4))
    ttk.Label(panel,text="Output: kikcubic.rom (960 KiB) • Original Japanese set only").pack(anchor="w")
    root.mainloop()

if __name__=="__main__":
    import sys
    if len(sys.argv)==1: gui()
    else:
        parser=argparse.ArgumentParser(description=__doc__)
        parser.add_argument("--self-test",action="store_true")
        parser.add_argument("--input",type=Path);parser.add_argument("--output",type=Path)
        args=parser.parse_args()
        if args.self_test:sys.exit(self_test())
        if not args.input or not args.output:parser.error("Provide both --input and --output")
        print(convert(args.input,args.output))
