
"""Convert user-provided arcade archives into fixed hardware payloads. No game data bundled."""
import argparse, hashlib,json,sys,zlib,zipfile,re
from gxhw_container import encode,decode
from pathlib import Path
def profiles():
    root=Path(getattr(sys,"_MEIPASS",Path(__file__).resolve().parent))
    return json.loads((root/"p006_game_profiles.json").read_text(encoding="utf-8"))["profiles"]
def convert(profile,archive):
    if profile not in profiles():raise ValueError("Game not supported by the lean Galaxian core")
    result={}
    with zipfile.ZipFile(archive) as z:
        index={}
        for info in z.infolist():
            if not info.is_dir():index.setdefault((info.file_size,f"{info.CRC:08x}"),[]).append(info)
        for region,size in profile["sizes"].items():
            fill=profile["fill"] if region=="maincpu" else 0
            data=bytearray([fill])*size;used=bytearray(size)
            for part in profile["regions"][region]:
                n=part["length"]
                matches=[]
                for info in index.get((n,part["crc32"]),[]):
                    raw=z.read(info)
                    if hashlib.sha1(raw).hexdigest()==part["sha1"]:matches.append(raw)
                if not matches:raise ValueError("Missing/wrong ROM member: "+part["member"])
                if any(x!=matches[0] for x in matches):raise ValueError("Ambiguous member")
                for start,count,source in part.get("segments",[[part["offset"],n,0]]):
                    end=start+count
                    if end>size or source+count>n or (any(used[start:end]) and not (profile["id"]=="sbhoei" and region=="maincpu" and end<=0x1800)):raise ValueError("Bad region layout")
                    data[start:end]=matches[0][source:source+count];used[start:end]=b"\1"*count
            if region in ("gfx1","proms") and not all(used):
                missing=[i for i,flag in enumerate(used) if not flag]
                allowed=(list(range(0x800,0x1000))+list(range(0x2000,0x2800))) if profile["id"]=="levers" and region=="gfx1" else []
                if profile["id"]=="mshuttle" and region=="gfx1":allowed=list(range(0x1800,0x2000))+list(range(0x3800,0x4000))
                if missing!=allowed:raise ValueError("Incomplete graphics or palette")
            result[region]=data
    if profile["transform"]=="mooncrst":
        for a in range(0x4000):
            b=result["maincpu"][a];v=b^((b&2)<<5)^((b&32)>>3)
            if a%2==0:v=(v&0xbb)|((v&4)<<4)|((v&64)>>4)
            result["maincpu"][a]=v
    if profile["transform"]=="victoryc":
        src=result["maincpu"]
        for a in range(len(src)):
            v=src[a] ^ (0x80 if a&0x80 else 0) ^ (4 if a&0x20 else 0) ^ (0x40 if a&4 else 0) ^ (8 if a&1 else 0)
            src[a]=sum(((v>>b)&1)<<(7-i) for i,b in enumerate([6,3,5,4,2,7,1,0]))
    if profile["transform"]=="separate_gfx":
        t,s=result["gfx1"],result["gfx2"]
        result["gfx1"]=t[:2048]+s[:2048]+t[2048:]+s[2048:]
    if profile["transform"] not in ("none","mooncrst","victoryc","separate_gfx"):
        raise ValueError("Unsupported lean profile transform")
    r=dict(main=bytes(result["maincpu"][:65536]).ljust(65536,b"\0"),gfx=bytes(result["gfx1"]),prom=bytes(result["proms"]),audio=b"",opcode=b"")
    out=encode(profile["board"],profile["controls"],0,r)
    if decode(out)["regions"]!=r:raise ValueError("Payload validation failed")
    return out
def build_all(directory,output,chosen=None):
    directory=Path(directory);output=Path(output);output.mkdir(parents=True,exist_ok=True)
    done=[];failed=[]
    if chosen and chosen not in {p["id"] for p in profiles()}:raise ValueError("Game not supported by the lean Galaxian core")
    for profile in profiles():
        if chosen and profile["id"]!=chosen:continue
        try:
            own=directory/(profile["id"]+".zip")
            candidates=[own,directory/profile["archive"]]
            errors=[];data=None
            for archive in dict.fromkeys(candidates):
                if not archive.exists():continue
                try:data=convert(profile,archive);break
                except ValueError as e:errors.append(str(e))
            if data is None:raise ValueError("; ".join(errors) or "Archive not found")
            path=output/(re.sub(r'[<>:"/\\|?*]','_',profile["title"])+".rom")
            if path.exists():
                if path.read_bytes()!=data:raise ValueError("Existing file differs; choose another output folder")
            else:path.write_bytes(data)
            entry={"id":profile["id"],"filename":path.name,"bytes":len(data),"sha256":hashlib.sha256(data).hexdigest()}
            done.append(entry)
        except (ValueError,OSError,zipfile.BadZipFile) as e:failed.append({"id":profile["id"],"error":str(e)})
    return {"built":done,"unavailable":failed}
def gui():
    import tkinter as tk
    from tkinter import filedialog,messagebox
    w=tk.Tk();w.title("BAZSET Lean Galaxian Hardware ROM Builder");w.geometry("700x390")
    src=tk.StringVar();dst=tk.StringVar();status=tk.StringVar(value="Choose your own MAME ROM folder and output folder.")
    for label,var in (("ROM ZIP folder",src),("Output folder",dst)):
        row=tk.Frame(w);row.pack(fill="x",padx=12,pady=8);tk.Label(row,text=label,width=16,anchor="w").pack(side="left");tk.Entry(row,textvariable=var).pack(side="left",expand=True,fill="x")
        tk.Button(row,text="Browse",command=lambda v=var:v.set(filedialog.askdirectory() or v.get())).pack(side="left")
    def run():
        if not src.get() or not dst.get():return messagebox.showwarning("Folders required","Choose both folders.")
        r=build_all(src.get(),dst.get());status.set(f"Built {len(r['built'])} verified payloads; {len(r['unavailable'])} unavailable.")
        if r["unavailable"]:messagebox.showinfo("Result",status.get()+"\n"+"\n".join(x["id"]+": "+x["error"] for x in r["unavailable"]))
        else:messagebox.showinfo("Result",status.get())
    tk.Button(w,text="Build available games",command=run).pack(pady=12)
    tk.Label(w,textvariable=status,wraplength=600).pack(pady=8)
    tk.Label(w,text="User-supplied archives only. Development payloads: physical compatibility is not yet verified.").pack()
    w.mainloop()
def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument("--roms");ap.add_argument("--output");ap.add_argument("--game");ap.add_argument("--receipt")
    a=ap.parse_args()
    if not a.roms and not a.output:gui();return
    if not(a.roms and a.output):ap.error("Both --roms and --output required")
    result=build_all(a.roms,a.output,a.game)
    if a.receipt:Path(a.receipt).write_text(json.dumps(result,indent=2))
    print(json.dumps(result,indent=2))
    if not result["built"]:raise SystemExit(1)
if __name__=="__main__":main()






