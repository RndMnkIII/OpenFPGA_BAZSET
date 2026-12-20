#!/usr/bin/env python3
"""Local-only EXPRO02 Pocket ROM builder GUI."""
# SPDX-License-Identifier: GPL-3.0-only
from pathlib import Path
import queue
import threading
import tkinter as tk
from tkinter import ttk, filedialog, messagebox
import rom_builder as builder


def main():
    root = tk.Tk()
    root.title("BAZSET EXPRO02 ROM Builder")
    root.minsize(660, 520)
    try:
        rows = sorted(builder.catalog().values(), key=lambda r: r["name"].casefold())
    except Exception as e:
        messagebox.showerror("Builder catalog", str(e))
        root.destroy()
        return

    frame = ttk.Frame(root, padding=16)
    frame.pack(fill="both", expand=True)
    frame.columnconfigure(1, weight=1)
    frame.rowconfigure(4, weight=1)

    rom_dir = tk.StringVar()
    out_dir = tk.StringVar()
    info_var = tk.StringVar(value="Select the local MAME ROM folder and Pocket asset output folder.")
    result_var = tk.StringVar(value="")

    def choose(var, title):
        location = filedialog.askdirectory(title=title, mustexist=True)
        if location:
            var.set(location)

    for idx, (label, var, title) in enumerate((
        ("MAME ROM ZIP folder", rom_dir, "Choose local MAME ROM ZIP folder"),
        ("Pocket output folder", out_dir, "Choose Assets/expro02/common or another output folder"),
    )):
        ttk.Label(frame, text=label).grid(row=idx, column=0, sticky="w", pady=5)
        ttk.Entry(frame, textvariable=var).grid(row=idx, column=1, sticky="ew", padx=8)
        ttk.Button(frame, text="Browse…", command=lambda v=var,t=title: choose(v,t)).grid(row=idx, column=2)

    ttk.Label(frame, text="Choose the games to build").grid(row=2, column=0, sticky="w", pady=(14,4))
    ttk.Label(frame, text="Use your own ROM dumps. No ROMs are included.").grid(row=3, column=0, columnspan=3, sticky="w")
    games = tk.Listbox(frame, selectmode="extended", exportselection=False, height=13)
    games.grid(row=4, column=0, columnspan=2, sticky="nsew", pady=(6,5))
    scrollbar = ttk.Scrollbar(frame, orient="vertical", command=games.yview)
    scrollbar.grid(row=4, column=2, sticky="ns", pady=(6,5))
    games.configure(yscrollcommand=scrollbar.set)
    for row in rows:
        games.insert("end", f'{row["name"]}  [{row["setname"]}]')
    games.selection_set(0, "end")

    controls = ttk.Frame(frame)
    controls.grid(row=5, column=0, columnspan=3, sticky="ew", pady=6)
    select_all = ttk.Button(controls, text="Select all", command=lambda: games.selection_set(0, "end"))
    clear = ttk.Button(controls, text="Clear", command=lambda: games.selection_clear(0, "end"))
    select_all.pack(side="left", padx=(0,6))
    clear.pack(side="left")
    progress = ttk.Progressbar(frame, mode="determinate")
    progress.grid(row=6, column=0, columnspan=3, sticky="ew", pady=7)
    ttk.Label(frame, textvariable=info_var, wraplength=600).grid(row=7, column=0, columnspan=3, sticky="w")
    ttk.Label(frame, textvariable=result_var, wraplength=600).grid(row=8, column=0, columnspan=3, sticky="w", pady=(5,0))

    events = queue.Queue()
    building = False

    def enable_buttons(enabled):
        state = "normal" if enabled else "disabled"
        for w in (select_all, clear, start):
            w.configure(state=state)

    def worker(selected, src_path, dest, overwrite):
        errors = []
        try:
            source = builder.RomSource(src_path)
            for idx, row in enumerate(selected, 1):
                events.put(("status", f'Building {idx}/{len(selected)} — {row["name"]}'))
                try:
                    header, payload = builder.build_asset(row, source)
                    builder.save_asset(dest / builder.output_filename(row), header, payload, overwrite)
                except Exception as e:
                    errors.append(f'{row["name"]}: {e}')
                events.put(("progress", idx))
        except Exception as e:
            errors.append(str(e))
        events.put(("complete", (len(selected), errors)))

    def poll():
        nonlocal building
        try:
            while True:
                kind, payload = events.get_nowait()
                if kind == "status":
                    info_var.set(payload)
                elif kind == "progress":
                    progress.configure(value=payload)
                elif kind == "complete":
                    total, errors = payload
                    building = False
                    enable_buttons(True)
                    if errors:
                        info_var.set("Completed with failures; check the result.")
                        result_var.set(f"{len(errors)} error(s). Existing valid outputs were not removed.")
                        messagebox.showerror("Build results", "\n".join(errors[:10]) +
                                             ("\n… additional failures" if len(errors) > 10 else ""))
                    else:
                        info_var.set("Build complete.")
                        result_var.set(f"{total}/{total} Pocket assets built successfully.")
        except queue.Empty:
            pass
        if building:
            root.after(80, poll)

    def launch():
        nonlocal building
        if building:
            return
        selected = [rows[i] for i in games.curselection()]
        if not selected:
            messagebox.showwarning("ROM builder", "Please select at least one game.")
            return
        if not rom_dir.get().strip() or not out_dir.get().strip():
            messagebox.showwarning("ROM builder", "Select both folders before building.")
            return
        src_path, dest = Path(rom_dir.get()), Path(out_dir.get())
        if not src_path.is_dir() or not dest.is_dir():
            messagebox.showwarning("ROM builder", "Both folders must exist.")
            return
        existing = [r for r in selected if (dest / builder.output_filename(r)).exists()]
        overwrite = False
        if existing:
            overwrite = messagebox.askyesno("Replace assets?", f"{len(existing)} selected output file(s) already exist. Replace them?")
            if not overwrite:
                return
        building = True
        progress.configure(maximum=len(selected), value=0)
        result_var.set("")
        enable_buttons(False)
        threading.Thread(target=worker, args=(selected, src_path, dest, overwrite), daemon=True).start()
        root.after(80, poll)

    start = ttk.Button(controls, text="Build selected", command=launch)
    start.pack(side="right")

    def close():
        if building:
            messagebox.showinfo("ROM builder", "Wait for the current build to finish before closing.")
        else:
            root.destroy()

    root.protocol("WM_DELETE_WINDOW", close)
    root.mainloop()


if __name__ == "__main__":
    main()
