"""BAZSET Pocket ROM Builder - reusable desktop frontend."""
from pathlib import Path
import sys, json, os, subprocess, threading, queue, tempfile, hashlib, tkinter as tk
from tkinter import ttk, filedialog, messagebox
from rom_engine import find_archives, assemble, output_path, save_verified
ROOT=Path(__file__).resolve().parent
M=json.loads((ROOT/'manifest.json').read_text(encoding='utf-8'))
BG='#0B1727'; PANEL='#142C43'; INK='#EAF2F9'; MUTED='#A6B9CC'; GOLD='#F5BC2B'; BLUE='#284E70'
class Builder:
    def __init__(self,root):
        self.root=root; self.jobs=queue.Queue(); self.busy=False; self.last=None
        root.title('BAZSET ROM BUILDER | '+M['game']); root.configure(bg=BG); root.geometry('910x760'); root.minsize(800,700)
        try: root.iconbitmap(str(ROOT/'app.ico'))
        except tk.TclError: pass
        style=ttk.Style(root); style.theme_use('clam')
        style.configure('TCombobox',fieldbackground='#EAF2F9',background=BLUE,foreground=BG,padding=7,font=('Segoe UI',11))
        f=tk.Frame(root,bg=BG,padx=24,pady=18); f.pack(fill='both',expand=True)
        header=tk.Frame(f,bg=BG); header.pack(fill='x')
        self.logo=tk.PhotoImage(file=str(ROOT/'logo.png'))
        tk.Label(header,image=self.logo,bg=BG,borderwidth=0).pack(side='left',padx=(0,22))
        hh=tk.Frame(header,bg=BG);hh.pack(side='left',fill='x',expand=True)
        self.label(hh,'BAZSET  /  POCKET TOOLKIT',GOLD,13,True).pack(anchor='w')
        self.label(hh,'ROM BUILDER',INK,29,True).pack(anchor='w')
        self.label(hh,M['game']+'  |  '+M['publisher']+'  |  '+M['core_version'],MUTED,12).pack(anchor='w')
        self.label(hh,'MAME ZIP  >  CRC CHECK  >  .ROM',GOLD,11,True).pack(anchor='w',pady=(9,0))
        panel=tk.Frame(f,bg=PANEL,padx=18,pady=12);panel.pack(fill='x',pady=(16,10))
        self.label(panel,'01   CHOOSE YOUR GAME',GOLD,11,True).pack(anchor='w')
        self.variant=tk.StringVar(value=M['variants'][0]['title'])
        self.combo=ttk.Combobox(panel,textvariable=self.variant,values=[v['title'] for v in M['variants']],state='readonly',font=('Segoe UI',11));self.combo.pack(fill='x',pady=(7,4))
        self.combo.bind('<<ComboboxSelected>>',self.change_variant)
        self.req=tk.StringVar()
        self.label(panel,'',INK,10,textvariable=self.req,wraplength=820).pack(anchor='w',pady=(0,2))
        self.label(panel,'02   LOCATE THE MAME ROM ZIP',GOLD,11,True).pack(anchor='w',pady=(8,0))
        self.source=tk.StringVar(); row=tk.Frame(panel,bg=PANEL);row.pack(fill='x',pady=(6,2))
        self.entry(row,self.source).pack(side='left',fill='x',expand=True)
        self.btn(row,'Choose ZIP',self.choose_zip).pack(side='left',padx=(6,0))
        self.btn(row,'Find in folder',self.choose_folder).pack(side='left',padx=(6,0))
        self.btn(row,'Instructions',self.show_help).pack(side='left',padx=(6,0))
        self.label(panel,'Search filters out unrelated ROMs, including in subfolders.',MUTED,10).pack(anchor='w')
        self.label(panel,'03   CHOOSE AN OUTPUT / POCKET SD ROOT',GOLD,11,True).pack(anchor='w',pady=(8,0))
        self.dest=tk.StringVar(value=str(Path.home()/'Desktop'/'BAZSET_ROM_Output'))
        row=tk.Frame(panel,bg=PANEL);row.pack(fill='x',pady=(6,2))
        self.entry(row,self.dest).pack(side='left',fill='x',expand=True)
        self.btn(row,'Browse',self.choose_dest).pack(side='left',padx=(6,0))
        self.path_text=tk.StringVar()
        self.label(panel,'',INK,10,textvariable=self.path_text,wraplength=820).pack(anchor='w')
        self.dest.trace_add('write',lambda *_:self.update_path())
        action=tk.Frame(f,bg=BG);action.pack(fill='x',pady=(0,6))
        self.build=self.btn(action,'VERIFY & BUILD ROM',self.start_build,primary=True);self.build.pack(side='left')
        self.btn(action,'Copy SD path',self.copy_path).pack(side='left',padx=8)
        self.btn(action,'Open output',self.open_output).pack(side='left')
        self.status=tk.StringVar(value='Ready. Select your source ZIP or MAME ROM collection.')
        self.label(f,'',GOLD,10,True,textvariable=self.status,wraplength=830).pack(anchor='w')
        self.log=tk.Text(f,height=6,wrap='word',bg='#08131F',fg=INK,insertbackground=INK,font=('Consolas',10),borderwidth=0,padx=10,pady=8);self.log.pack(fill='both',expand=True,pady=(4,6));self.log.configure(state='disabled')
        self.label(f,'BAZSET   |   patreon.com/bazset   |   x.com/bazset_   |   Happy Gaming!',MUTED,10).pack(anchor='w')
        self.change_variant()
        root.after(100,self.poll)
    def label(self,p,t,c,s,b=False,**kw):
        return tk.Label(p,text=t,fg=c,bg=p.cget('bg'),font=('Segoe UI',s,'bold' if b else 'normal'),justify='left',anchor='w',**kw)
    def btn(self,p,t,cmd,primary=False):
        return tk.Button(p,text=t,command=cmd,bg=GOLD if primary else BLUE,fg=BG if primary else INK,activebackground='#FFD65D',activeforeground=BG,relief='flat',padx=13,pady=8,font=('Segoe UI',10,'bold'),cursor='hand2')
    def entry(self,p,var):
        return tk.Entry(p,textvariable=var,font=('Segoe UI',11),bg='#EAF2F9',fg=BG,relief='flat',insertbackground=BG)
    def current(self): return next(v for v in M['variants'] if v['title']==self.variant.get())
    def change_variant(self,*_):
        v=self.current(); names=v['archives']
        text='Required: '+names[0] if len(names)==1 else 'Required: '+names[0]+' (standalone), '+names[0]+' + '+names[1]+' (split), or '+names[1]+' (merged)'
        self.req.set(text+'  |  MAME '+M['mame_version']+' reference'+('  |  RAW ONLY; retain selected ROM on SD' if v['id']=='sfiii3n' else ''))
        self.update_path()
    def update_path(self):
        self.path_text.set('Pocket SD location: /'+M['asset_directory']+'/'+self.current()['output'])
    def note(self,msg):
        self.log.configure(state='normal');self.log.insert('end',msg+'\n');self.log.see('end');self.log.configure(state='disabled')
    def choose_zip(self):
        if self.busy:return
        names=self.current()['archives']
        path=filedialog.askopenfilename(title='Select only the required MAME ZIP',filetypes=[('Required MAME ZIPs',tuple(names))])
        if path:self.source.set(path);self.start_scan()
    def choose_folder(self):
        if self.busy:return
        path=filedialog.askdirectory(title='Select MAME ROM collection (subfolders searched)')
        if path:self.source.set(path);self.start_scan()
    def choose_dest(self):
        if self.busy:return
        path=filedialog.askdirectory(title='Choose Pocket SD card root or staging folder')
        if path:self.dest.set(path)
    def copy_path(self):
        self.root.clipboard_clear();self.root.clipboard_append('/'+M['asset_directory']+'/'+self.current()['output']);self.status.set('SD card path copied.')
    def open_output(self):
        path=output_path(self.dest.get(),M,self.current()).parent
        if path.exists():
            if sys.platform=='darwin':subprocess.Popen(['open',str(path)])
            elif sys.platform=='win32':os.startfile(str(path))
            else:subprocess.Popen(['xdg-open',str(path)])
        else:messagebox.showinfo('Output folder','Build the ROM first.')
    def show_help(self):
        v=self.current(); names=v['archives']
        w=tk.Toplevel(self.root); w.title('BAZSET ROM Builder - Instructions');w.geometry('760x620')
        content=tk.Text(w,wrap='word',padx=16,pady=16,font=('TkDefaultFont',11));content.pack(fill='both',expand=True)
        required=(names[0]+' (complete standalone), or '+names[0]+' + '+names[1]+' (split), or '+names[1]+' (merged containing the selected revision)') if len(names)>1 else names[0]+' (complete archive)'
        lines=[v['title'],'','MAME reference: '+M['mame_version'],'Archive(s): '+required,'',
            '1. Select the exact game and revision above. One verified ROM per game is provided, with its matching memory layout selected automatically. Do not retain old alternate ROMs.',
            '2. Use your own MAME ZIP archives; leave them zipped. For split sets, put both parent and clone in the same directory or choose Find in folder.',
            '3. Choose the Pocket SD card root (Windows drive or macOS /Volumes/<SD card>) or a staging folder. The builder creates the required folders.',
            '4. Click VERIFY & BUILD ROM. All required chips are checked by size, CRC and SHA-1, and the completed image by SHA-256. Invalid inputs are refused.',
            '5. Install BAZSET Capcom CPS3 1.0.0 or later on the Pocket, then select the generated ROM in openFPGA. A 2nd Impact ROM made for the 0.1240.0 preview is updated in place. If staging, copy the generated Assets folder to the SD root.',
            '', 'Exact output: /'+M['asset_directory']+'/'+v['output'], 'Output size: '+str(v['size'])+' bytes', '',
            'Required chip identities (archive filenames may differ; the checksums must match):']
        lines.extend(f"{ch['name']}    CRC {ch['crc']}    {ch['size']} bytes" for ch in v['chips'])
        content.insert('1.0','\n'.join(lines));content.configure(state='disabled')
        tk.Button(w,text='Close',command=w.destroy).pack(pady=8)
    def start_scan(self):self.launch(False)
    def start_build(self):self.launch(True)
    def launch(self,build):
        if self.busy:return
        source=self.source.get().strip(); dest=self.dest.get().strip(); v=dict(self.current())
        if not source or (build and not dest):messagebox.showerror('Missing location','Choose a MAME ZIP or folder and an output location.');return
        self.busy=True;self.build.configure(state='disabled');self.combo.configure(state='disabled')
        self.status.set('Scanning for required ZIP names...')
        def work():
            try:
                paths=find_archives(source,v)
                self.jobs.put(('log','Found: '+ '\n       '.join(str(p) for p in paths)))
                if not build:self.jobs.put(('done','Matching ZIP found. Click VERIFY & BUILD ROM.'));return
                self.jobs.put(('status','Checking chip CRCs and assembling ROM...'))
                data=assemble(v,paths)
                path=output_path(dest,M,v)
                result=save_verified(path,data,v.get('supersedes_sha256',()))
                self.jobs.put(('success',(result,path,v['size'])))
            except Exception as e:self.jobs.put(('error',str(e)))
        threading.Thread(target=work,daemon=True).start()
    def poll(self):
        while True:
            try:kind,value=self.jobs.get_nowait()
            except queue.Empty:break
            if kind=='log':self.note(value)
            elif kind=='status':self.status.set(value)
            else:
                self.busy=False;self.build.configure(state='normal');self.combo.configure(state='readonly')
                if kind=='success':
                    result,path,size=value;self.last=path
                    self.status.set('PASS  |  '+result+'  |  '+str(size)+' bytes')
                    self.note('SHA-256 verified against '+M['core_version']+' baseline.\n'+str(path))
                    messagebox.showinfo('ROM verified',str(path)+'\n\nPlace on Pocket SD at /'+M['asset_directory']+'/'+path.name+'\n\nHappy Gaming!')
                elif kind=='error':self.status.set('ERROR  |  ROM not created');self.note(value);messagebox.showerror('ROM not created',value)
                else:self.status.set(value)
        self.root.after(100,self.poll)

def verify_folder(source, receipt):
    results={}
    with tempfile.TemporaryDirectory() as d:
        for v in M['variants']:
            paths=find_archives(source,v); data=assemble(v,paths); out=output_path(d,M,v)
            assert save_verified(out,data)=='Created and verified'
            assert save_verified(out,data)=='Already present and verified'
            results[v['output']]={'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'bytes':len(data),'archive_names':[p.name for p in paths]}
    Path(receipt).write_text(json.dumps(results,indent=2),encoding='utf-8')
def main():
    if len(sys.argv)==4 and sys.argv[1]=='--verify-folder':
        verify_folder(sys.argv[2],sys.argv[3]);return
    root=tk.Tk(); app=Builder(root)
    if len(sys.argv)==3 and sys.argv[1]=='--gui-smoke':
        root.update(); Path(sys.argv[2]).write_text('GUI initialized: '+root.title()+'\n'+app.req.get()+'\n'+app.path_text.get(),encoding='utf-8');root.destroy();return
    root.mainloop()
if __name__=='__main__':main()
