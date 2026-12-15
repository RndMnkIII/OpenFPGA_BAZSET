# SPDX-License-Identifier: BSD-3-Clause
"""Simple front end to the verified B02 builder; no ROM content."""
from pathlib import Path
import tkinter as tk
from tkinter import filedialog,messagebox
from gorf_b02_builder import build

def main():
    root=tk.Tk();root.title("BAZSET Gorf B02 ROM Builder")
    root.geometry("740x260")
    game=tk.StringVar();chip=tk.StringVar();revision=tk.StringVar(value="standard")
    def browse(var,title):
        path=filedialog.askopenfilename(title=title,filetypes=[("ZIP archives","*.zip")])
        if path:var.set(path)
    def row(label,var):
        tk.Label(root,text=label).pack(anchor="w",padx=15,pady=(10,0))
        r=tk.Frame(root);r.pack(fill="x",padx=15)
        tk.Entry(r,textvariable=var).pack(side="left",fill="x",expand=True)
        tk.Button(r,text="Browse...",command=lambda:browse(var,label)).pack(side="right")
    row("Your Gorf program ZIP (gorf.zip or Program 1 set)",game)
    row("Your SC-01 device ZIP (votrsc01.zip)",chip)
    r=tk.Frame(root);r.pack(pady=8)
    tk.Radiobutton(r,text="World / standard (hardware tested)",variable=revision,value="standard").pack(side="left")
    tk.Radiobutton(r,text="Program 1 (not hardware tested)",variable=revision,value="program1").pack(side="left")
    def make():
        if not game.get() or not chip.get():
            messagebox.showerror("Missing input","Select both ZIP archives.");return
        out=filedialog.asksaveasfilename(initialfile="gorf.rom",defaultextension=".rom")
        if not out:return
        try:
            digest=build(Path(game.get()),Path(chip.get()),Path(out),revision.get())
            messagebox.showinfo("Success","Built 33,280-byte asset at "+out+"\nSHA256 "+digest)
        except Exception as e:messagebox.showerror("Unable to build",str(e))
    tk.Button(root,text="Build gorf.rom",command=make).pack(pady=5)
    tk.Label(root,text="Choose a new output file; keep your old B01 asset backed up. Happy Gaming!").pack()
    root.mainloop()
if __name__=="__main__":main()
