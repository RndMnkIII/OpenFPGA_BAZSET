from pathlib import Path
import tkinter as tk
from tkinter import filedialog, messagebox
from collections import Counter
import threading, queue, json
from batch_builder import HERE, batch

def main():
    root=tk.Tk(); root.title('BAZSET | Sega System 1 / 2 - Batch ROM Builder')
    bg='#0B1727'; gold='#F5BC2B'; ink='#EAF2F9'; blue='#284E70'
    root.configure(bg=bg);root.geometry('850x560');root.minsize(650,450)
    try:root.iconbitmap(str(HERE/'app.ico'))
    except tk.TclError:pass
    top=tk.Frame(root,bg=bg,padx=20,pady=14);top.pack(fill='x')
    try:
        from PIL import Image,ImageTk
        logo=ImageTk.PhotoImage(Image.open(HERE/'logo.jpg').resize((155,110)))
        tk.Label(top,image=logo,bg=bg).pack(side='left',padx=(0,15))
        root.logo=logo
    except Exception:pass
    tk.Label(top,text='BAZSET  /  POCKET TOOLKIT\nSEGA SYSTEM 1 / 2\nBATCH ROM BUILDER',font=('Segoe UI',17,'bold'),justify='left',fg=gold,bg=bg).pack(side='left')
    panel=tk.Frame(root,bg=bg,padx=20);panel.pack(fill='x')
    fields=[]
    for name,initial in [('MAME ROM folder',''),('Pocket SD card or staging folder',str(Path.home()/'Desktop'/'BAZSET_ROM_Output'))]:
        tk.Label(panel,text=name,bg=bg,fg=ink,anchor='w').pack(fill='x')
        row=tk.Frame(panel,bg=bg);row.pack(fill='x',pady=(2,8))
        var=tk.StringVar(value=initial);fields.append(var)
        tk.Entry(row,textvariable=var).pack(side='left',fill='x',expand=True)
        def browse(v=var):
            p=filedialog.askdirectory()
            if p:v.set(p)
        tk.Button(row,text='Browse...',command=browse).pack(side='left',padx=8)
    log=tk.Text(root,bg='#08131F',fg=ink,wrap='word',height=10,font=('Consolas',10))
    status=tk.StringVar(value='Select folders, then build all available supported profiles.')
    messages=queue.Queue()
    def start():
        src,dest=(v.get().strip() for v in fields)
        if not src or not dest:
            messagebox.showerror('Select folders','Choose source and output folders.');return
        button.configure(state='disabled');status.set('Scanning collection...')
        log.delete('1.0','end')
        def worker():
            try:
                rows=batch(src,dest,progress=lambda s:messages.put(('log',s)))
                messages.put(('done',dict(Counter(r['status'] for r in rows))))
            except Exception as e:messages.put(('error',str(e)))
        threading.Thread(target=worker,daemon=True).start()
    button=tk.Button(panel,text='BUILD ALL GAMES',command=start,bg=gold,fg=bg,font=('Segoe UI',12,'bold'))
    button.pack(pady=4,anchor='w')
    tk.Label(panel,textvariable=status,bg=bg,fg=ink,anchor='w').pack(fill='x')
    log.pack(fill='both',expand=True,padx=20,pady=8)
    tk.Label(root,text='BAZSET  |  patreon.com/bazset  |  x.com/bazset_  |  Happy Gaming!',bg=bg,fg=gold).pack(pady=7)
    def poll():
        while True:
            try:k,v=messages.get_nowait()
            except queue.Empty:break
            if k=='log':log.insert('end',v+'\n');log.see('end')
            elif k=='done':status.set('Finished: '+', '.join(f'{n} {s}' for s,n in v.items()));button.configure(state='normal')
            else:status.set(v);button.configure(state='normal')
        root.after(80,poll)
    root.after(80,poll);root.mainloop()
if __name__=='__main__':main()
