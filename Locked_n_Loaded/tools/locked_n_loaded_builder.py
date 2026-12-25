"""Standalone local-only ROM builder for BAZSET Locked 'n Loaded.

The single supported input profile is the authenticated lockloadu PCB set.
No game ROM, emulator or online retrieval is included. The user provides
their own authorized MAME archives. Source compiler, descriptor and recipe
are preserved byte-for-byte from the qualified L002 local compiler.
"""
from pathlib import Path
import argparse
import json
import os
import sys
import tempfile

import build_lnl1_local as lnl

ROM_NAME = "LNL1_Locked_n_Loaded_US_Conversion.rom"
ASSET_SUBDIR = Path("Assets") / "lockloadu" / "bazset.LockedNLoaded"

def write_receipt(path, report):
    if path:
        lnl.write_new(path.resolve(), (json.dumps(report, indent=2) + "\n").encode("utf-8"))

def build(romdir, outdir):
    romdir, outdir = Path(romdir), Path(outdir)
    if not romdir.is_dir() or not outdir.is_dir():
        raise ValueError("Select existing local archive and output folders.")
    output = outdir / ROM_NAME
    if output.is_symlink():
        raise ValueError("Existing output is a link. Select another output folder.")
    if output.exists():
        try:
            lnl.verify_rom_bytes(output.read_bytes())
        except (ValueError, OSError) as exc:
            raise ValueError("Existing output differs from the verified image. Move it elsewhere; no files were overwritten.") from exc
        return {"status":"ALREADY_VERIFIED_NO_OVERWRITE", "filename":ROM_NAME, "bytes":lnl.TOTAL, "sha256":lnl.EXPECTED_ROM_SHA256}
    lnl.schema_check()
    recipe = lnl.load_recipe_bytes(lnl.RECIPE_PATH.read_bytes())
    blob, result = lnl.prepare_blob(recipe, romdir)
    fd, part = tempfile.mkstemp(prefix=".locked_n_loaded_", suffix=".pending", dir=outdir)
    temp = Path(part)
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(blob)
            f.flush()
            os.fsync(f.fileno())
        lnl.verify_rom_bytes(temp.read_bytes())
        # Windows rename never replaces an existing target, including on
        # FAT/exFAT SD cards. Unix hard-link publication is create-only.
        if os.name == "nt":
            os.rename(temp, output)
        else:
            os.link(temp, output)
        lnl.verify_rom_bytes(output.read_bytes())
    finally:
        temp.unlink(missing_ok=True)
    result["filename"] = ROM_NAME
    return result

def gui(selftest=None):
    import tkinter as tk
    from tkinter import ttk, filedialog, messagebox
    from threading import Thread
    from queue import Queue, Empty
    app = tk.Tk()
    app.title("BAZSET Locked 'n Loaded ROM Builder")
    app.resizable(True, False)
    body = ttk.Frame(app, padding=18)
    body.pack(fill="both", expand=True)
    body.columnconfigure(1, weight=1)
    fields = {}
    replies = Queue()
    def row(i, key, label):
        var = tk.StringVar()
        fields[key] = var
        ttk.Label(body, text=label).grid(row=i, column=0, sticky="w", pady=5)
        ttk.Entry(body, textvariable=var, width=48).grid(row=i,column=1,sticky="ew")
        def browse():
            value = filedialog.askdirectory()
            if value:
                var.set(value)
        ttk.Button(body,text="Browse",command=browse).grid(row=i,column=2,padx=5)
    ttk.Label(body, text="Locked 'n Loaded", font=("Segoe UI", 16, "bold")).grid(row=0,column=0,columnspan=3,sticky="w",pady=(0,12))
    row(1,"romdir","Local MAME ZIP folder")
    row(2,"outdir","Output folder")
    ttk.Label(body,text="Supported archives: lockloadu.zip and/or merged lockload.zip").grid(row=3,column=0,columnspan=3,sticky="w",pady=3)
    owned = tk.BooleanVar(value=False)
    ttk.Checkbutton(body,text="I own or have authorization to use the local ROM inputs.",variable=owned).grid(row=4,column=0,columnspan=3,sticky="w",pady=6)
    status = tk.StringVar(value="Ready. No ROMs are supplied or downloaded.")
    ttk.Label(body,textvariable=status,wraplength=560).grid(row=6,column=0,columnspan=3,sticky="w",pady=8)
    def run():
        if not owned.get():
            messagebox.showerror("Confirmation required","Confirm that you are authorized to use the local inputs.")
            return
        vals = {k:v.get() for k,v in fields.items()}
        if not vals["romdir"] or not vals["outdir"]:
            messagebox.showerror("Select folders", "Select the local ZIP and output folders.")
            return
        button.configure(state="disabled")
        status.set("Preparing and verifying the local ROM...")
        def worker():
            try:
                replies.put((True, build(Path(vals["romdir"]), Path(vals["outdir"]))))
            except Exception as exc:
                replies.put((False,str(exc)))
        Thread(target=worker, daemon=True).start()
    def poll():
        try:
            ok, result = replies.get_nowait()
        except Empty:
            app.after(150, poll)
            return
        button.configure(state="normal")
        if ok:
            status.set("Verified: " + ("existing image retained" if result["status"]=="ALREADY_VERIFIED_NO_OVERWRITE" else "ROM built successfully"))
            messagebox.showinfo("Verified","The output matches the expected SHA-256. Copy it into the Pocket game's Assets folder.")
        else:
            status.set("Error: "+result)
            messagebox.showerror("Build failed", result)
        app.after(150,poll)
    button=ttk.Button(body,text="Build verified ROM",command=run)
    button.grid(row=5,column=1,sticky="e",pady=6)
    app.after(150,poll)
    if selftest:
        def verify_ui():
            assert app.title()=="BAZSET Locked 'n Loaded ROM Builder"
            assert not owned.get() and str(button["state"])=="normal"
            assert len(fields)==2 and body.winfo_exists()
            write_receipt(selftest, {"status":"PASS_GUI_LAUNCH", "title":app.title(), "fields":list(fields),"ownership_default":False,"input_payload_embedded":False})
            app.destroy()
        app.after(250,verify_ui)
    app.mainloop()

def main():
    if len(sys.argv)==1:
        gui()
        return 0
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--romdir",type=Path)
    p.add_argument("--out-dir",type=Path)
    p.add_argument("--receipt",type=Path)
    p.add_argument("--gui-check",type=Path)
    p.add_argument("--confirm-owned-local-inputs",action="store_true")
    a=p.parse_args()
    if a.gui_check:
        gui(a.gui_check)
        return 0
    if not a.confirm_owned_local_inputs or not a.romdir or not a.out_dir:
        p.error("Select local directories and confirm authorized inputs.")
    try:
        if a.receipt and a.receipt.exists():
            raise ValueError("Receipt already exists.")
        report=build(a.romdir, a.out_dir)
        write_receipt(a.receipt, report)
        if sys.stdout:
            print(json.dumps(report,indent=2))
        return 0
    except Exception as exc:
        if a.receipt and not a.receipt.exists():
            write_receipt(a.receipt, {"status":"REJECTED","reason":str(exc)})
        if sys.stderr:
            print(str(exc),file=sys.stderr)
        return 2

if __name__=="__main__":
    sys.exit(main())
