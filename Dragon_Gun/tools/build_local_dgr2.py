#!/usr/bin/env python3
"""Dragon Gun DGR2 local ROM format converter; no ROM data embedded or fetched.

Standalone mode accepts already prepared, exact owner-supplied DGR1 images.
Optional MAME-archive mode invokes a separately supplied verified DGR1 compiler
on owner's local input archives, then applies the same DGR2 transformation.
The GUI (requires Tkinter) invokes these same functions. Output never overwrites.
"""
import argparse,hashlib,json,os,struct,subprocess,sys,tempfile,zlib
from pathlib import Path
TOTAL=42795016
SIZES=(2097152,65536,5505024,8388608,12582912,524288,524288,524288,12582912)
SPRITE_OFFSET=7667720
SPRITE_BYTES=8388608
ROW_BYTES=2048
ROWS=4096
DGR1_HASH={
    'US':'54bb0631ba688c3b41829da83e591f6c5955bb5ebd9ad99983770357d42699c1',
    'Japan':'85e5d1a83fdf050bbb2f960a4f6e070d05c0e41666d7c1c2402bf7bc5537d67f',
}
DGR2_HASH={
    'US':'1061d476e5825a18afafdff02650a57154e1a467776325cdd86bd1d239e7fc89',
    'Japan':'cea25fc7385c2a1cd5ee0c6bcff0793afcb15685f9bb75e96bc053799c18dadd',
}
SPRITE_DGR1_SHA='1f061097b2b4a0d33bb78e7d0a5f083170ee7a7e7cf6cb73dd09adc7510744c3'
SPRITE_DGR2_SHA='a3a0ceaa292874ec5448b1895defb0c621ff20e4b274c14637a98b17d94ba72e'
SPRITE_DGR2_CRC=0xc37a9ff2
BUILDER_FILES={
    'build_q030_single_rom.py':'6a8aea18a7e9f9a3514e93814a930fc710dd060c2785757e759cef49694f106c',
    'boot_assets_prepare_q005.py':'c3c645c6f41963ad87f8291bceeb7977811c86a5181b3e16d15bb7734e43ea57',
    'rom_prepare.py':'f8377a759be61878e2eccb05c5b10e232844db7ec7c10644ec2cb1c66019aed8',
    'dvi_preprocess.py':'dc0d63e689ffc6e274995134c9861adf43c9016f8e4147751c2fb6cea84b1ca3',
    'deco74_descriptor.hex':'855532c81395ed564c6ecb964b46c9b22a838044e44104b50288617c7fad48a7',
}
REGIONS=('US','Japan')
FROZEN_ARCHIVE_MESSAGE=('The Windows executable converts verified local DGR1 images only. '
    'To build from local archives, run build_local_dgr2.py with a separately installed Python '
    'interpreter and the verified DGR1 dependencies; then convert the resulting DGR1 locally.')
def is_frozen():
    return bool(getattr(sys,'frozen',False))
def routed_argv(argv=None):
    args=list(sys.argv[1:] if argv is None else argv)
    # A normal script invocation remains a strict CLI. A double-clicked
    # frozen executable has no arguments and should open its GUI instead.
    return ['gui'] if is_frozen() and not args else args
def need(ok,msg):
    if not ok: raise ValueError(msg)
def sha(b):return hashlib.sha256(b).hexdigest()
def row_map(row):return row^((row&3)<<7)
def name(region):return 'Dragon Gun ('+region+').rom'
def schema_check():
    need(sum(SIZES)+8==TOTAL,'not exactly the documented nine-slot layout')
    need(sum(SIZES[:3])+8==SPRITE_OFFSET and SIZES[3]==SPRITE_BYTES,'slot 3 dimensions disagree')
    need(SPRITE_BYTES==ROW_BYTES*ROWS,'row geometry disagreement')
    need(sorted(row_map(i) for i in range(ROWS))==list(range(ROWS)),'row permutation is not bijective')
    need(all(row_map(row_map(i))==i for i in range(ROWS)),'row mapping not an involution')
    need(all(len(h)==64 and all(c in '0123456789abcdef' for c in h) for h in (*DGR1_HASH.values(),*DGR2_HASH.values(),SPRITE_DGR1_SHA,SPRITE_DGR2_SHA,*BUILDER_FILES.values())),'invalid checksum schema')
    return {'status':'SCHEMA_PASS_ONLY','layout':'DGR2','bytes':TOTAL,'slots':len(SIZES),'sprite_offset':SPRITE_OFFSET,'sprite_bytes':SPRITE_BYTES,'rows':ROWS,'row_bytes':ROW_BYTES,'rom_data_read':False,'rom_data_written':False}
def archive_dependency_check(builder):
    builder=builder.resolve(strict=True)
    need(builder.name=='build_q030_single_rom.py','select the verified existing DGR1 converter')
    for filename,h in BUILDER_FILES.items():
        f=builder.parent/filename
        need(f.is_file() and sha(f.read_bytes())==h,'local DGR1 dependency absent or changed: '+filename)
    return builder
def convert_bytes(src):
    # Strict owner-input authentication; no extraction or downloading.
    need(src.is_file() and src.stat().st_size==TOTAL,'input must be an exact 42,795,016-byte DGR1 .rom file')
    b=src.read_bytes()
    need(len(b)==TOTAL and b[:4]==b'DGR1','not DGR1; raw MAME ZIP and DGR2 are distinct formats')
    flag=struct.unpack('>I',b[4:8])[0]
    need(flag in (0,1),'unknown region word')
    region=REGIONS[flag]
    need(sha(b)==DGR1_HASH[region],'input digest rejected for '+region+' (use exact verified local DGR1)')
    off=SPRITE_OFFSET; end=off+SPRITE_BYTES
    sprite=b[off:end]
    need(sha(sprite)==SPRITE_DGR1_SHA,'input sprite segment mismatch')
    packed=bytearray(SPRITE_BYTES)
    for row in range(ROWS):
        dst=row_map(row)
        packed[dst*ROW_BYTES:(dst+1)*ROW_BYTES]=sprite[row*ROW_BYTES:(row+1)*ROW_BYTES]
    need(sha(packed)==SPRITE_DGR2_SHA and zlib.crc32(packed)&0xffffffff==SPRITE_DGR2_CRC,'packed sprite digest mismatch')
    # Accept only the documented exact renderer-visible page mapping.
    for row in range(ROWS):
        dst=row_map(row)
        need(packed[dst*ROW_BYTES:(dst+1)*ROW_BYTES]==sprite[row*ROW_BYTES:(row+1)*ROW_BYTES],'row round-trip mismatch')
    result=b'DGR2'+b[4:off]+packed+b[end:]
    need(len(result)==TOTAL and result[4:off]==b[4:off] and result[end:]==b[end:],'unexpected payload difference')
    need(sha(result)==DGR2_HASH[region],'final DGR2 digest mismatch')
    return region,result
def publish_outputs(inputs,out):
    schema_check()
    need(out.is_dir(),'select an existing output directory')
    validated=[convert_bytes(Path(x)) for x in inputs]
    need(len({r for r,_ in validated})==len(validated),'duplicate region input')
    targets=[(out/name(r),r,b) for r,b in validated]
    for dest,region,b in targets:
        need(not os.path.lexists(dest),'refusing to overwrite '+str(dest))
    # Stage in output filesystem, then hardlink atomically without replacing any
    # existing path. Roll back only newly-created outputs if a later write fails.
    staged=[];created=[]
    with tempfile.TemporaryDirectory(prefix='.dgr2_stage_',dir=out) as tmp:
        try:
            for dest,region,b in targets:
                f=Path(tmp)/name(region)
                with f.open('xb') as stream:
                    stream.write(b);stream.flush();os.fsync(stream.fileno())
                need(sha(f.read_bytes())==DGR2_HASH[region],'staged output failed hash')
                staged.append((f,dest,region))
            for f,dest,region in staged:
                # NTFS supports hardlinks, but Pocket SD usually FAT/exFAT.
                # The fallback reserves a NEW exclusive file and deletes only
                # the file it created if transfer or verification fails.
                try:
                    os.link(f,dest)
                    created.append(dest)
                except FileExistsError:raise
                except OSError:
                    with dest.open('xb') as stream, f.open('rb') as reader:
                        created.append(dest)
                        while True:
                            block=reader.read(1024*1024)
                            if not block:break
                            stream.write(block)
                        stream.flush();os.fsync(stream.fileno())
                need(sha(dest.read_bytes())==DGR2_HASH[region],'output digest mismatch')
        except Exception:
            for dest in created:
                dest.unlink(missing_ok=True)
            raise
    return [{'region':r,'filename':name(r),'bytes':TOTAL,'sha256':DGR2_HASH[r]} for r,_ in validated]
def from_local_archives(romdir,mra,builder,out):
    # In a frozen app sys.executable is this EXE, not a Python interpreter.
    # Fail before touching archive paths; do not recursively launch ourselves.
    need(not is_frozen(),FROZEN_ARCHIVE_MESSAGE)
    schema_check()
    need(romdir.is_dir() and mra.is_file(),'local MAME directory and MRA recipe required')
    builder=archive_dependency_check(builder)
    need(out.is_dir(),'select an existing output directory')
    for region in REGIONS:
        need(not os.path.lexists(out/name(region)),'refusing to overwrite '+str(out/name(region)))
    # The separately supplied, hash-verified compiler writes only a private
    # temporary working directory. Never invoke the historical Q152 script,
    # which intentionally edits its internal project candidate and manifest.
    with tempfile.TemporaryDirectory(prefix='dgr2_from_owned_local_inputs_') as d:
        work=Path(d); inter=work/'intermediate_dgr1'
        subprocess.run([sys.executable,'-B',str(builder),'--romdir',str(romdir.resolve()),'--mra',str(mra.resolve()),'--out',str(inter)],cwd=work,check=True)
        return publish_outputs([inter/name(r) for r in REGIONS],out)
def gui():
    import tkinter as tk
    from tkinter import filedialog,messagebox,ttk
    from queue import Queue,Empty
    from threading import Thread
    app=tk.Tk(); app.title('Dragon Gun local DGR2 builder (preview)')
    form=ttk.Frame(app,padding=12);form.grid(sticky='nsew');form.columnconfigure(1,weight=1)
    mode=tk.StringVar(value='dgr1')
    ttk.Radiobutton(form,text='Convert authenticated DGR1 image',variable=mode,value='dgr1').grid(row=0,column=0,columnspan=3,sticky='w')
    archive_radio=ttk.Radiobutton(form,text='Build from local MAME archives (requires existing DGR1 tools + MRA)',variable=mode,value='mame')
    archive_radio.grid(row=1,column=0,columnspan=3,sticky='w')
    if is_frozen():archive_radio.state(['disabled'])
    data={}
    def path_row(row,key,label,kind,types=None):
        var=tk.StringVar();data[key]=var
        ttk.Label(form,text=label).grid(row=row,column=0,sticky='w',pady=3)
        ttk.Entry(form,textvariable=var,width=50).grid(row=row,column=1,sticky='ew')
        def choose():
            x=filedialog.askdirectory() if kind=='dir' else filedialog.askopenfilename(filetypes=types or [('All files','*.*')])
            if x:var.set(x)
        ttk.Button(form,text='Browse...',command=choose).grid(row=row,column=2,padx=4)
    path_row(2,'dgr1','DGR1 input (.rom)','file',[('ROM','*.rom')])
    path_row(3,'romdir','Local MAME directory','dir')
    path_row(4,'mra','Local verified MRA','file',[('MRA','*.mra')])
    path_row(5,'builder','Existing DGR1 script','file',[('Python','*.py')])
    path_row(6,'out','Existing output folder','dir')
    own=tk.BooleanVar()
    ttk.Checkbutton(form,text='I own or am authorized to use the local ROM inputs.',variable=own).grid(row=7,column=0,columnspan=3,sticky='w')
    q=Queue(); status=tk.StringVar(value=FROZEN_ARCHIVE_MESSAGE if is_frozen() else 'Select local files. No downloading, no overwrite.')
    ttk.Label(form,textvariable=status,wraplength=520).grid(row=9,column=0,columnspan=3,sticky='w',pady=3)
    def launch():
        if not own.get():messagebox.showerror('Local inputs','Confirm you are authorized to use your own local inputs.');return
        chosen=mode.get()
        if chosen=='mame' and is_frozen():messagebox.showerror('Source Python required',FROZEN_ARCHIVE_MESSAGE);return
        vals={k:v.get().strip() for k,v in data.items()}
        keys=('dgr1','out') if chosen=='dgr1' else ('romdir','mra','builder','out')
        if any(not vals[k] for k in keys):messagebox.showerror('Missing inputs','Select all applicable local paths.');return
        paths={k:Path(v) for k,v in vals.items() if v}
        button.state(['disabled']);status.set('Processing local data and verifying hashes...')
        def work():
            try:
                results=publish_outputs([paths['dgr1']],paths['out']) if chosen=='dgr1' else from_local_archives(paths['romdir'],paths['mra'],paths['builder'],paths['out'])
                q.put((True,'Verified: '+', '.join(x['filename'] for x in results)))
            except Exception as e:q.put((False,str(e)))
        Thread(target=work,daemon=False).start()
        app.after(100,poll)
    def poll():
        try:good,msg=q.get_nowait()
        except Empty:app.after(100,poll);return
        button.state(['!disabled']);status.set(msg)
        if good: messagebox.showinfo('Complete',msg)
        else: messagebox.showerror('Build stopped',msg)
    button=ttk.Button(form,text='Build verified local DGR2',command=launch)
    button.grid(row=8,column=0,columnspan=3,pady=8)
    app.mainloop()
def main():
    p=argparse.ArgumentParser(description=__doc__)
    s=p.add_subparsers(dest='command',required=True)
    s.add_parser('schema-check',help='validate integer layout/checksum schema only; no ROMs read')
    s.add_parser('gui',help='start optional Tkinter GUI')
    c=s.add_parser('convert',help='transform existing authenticated DGR1 region image(s)')
    c.add_argument('--input',type=Path,action='append',required=True)
    c.add_argument('--out-dir',type=Path,required=True)
    c.add_argument('--confirm-owned-local-inputs',action='store_true',required=True)
    m=s.add_parser('build-local',help='optional verified local DGR1 compiler + original MRA, then DGR2')
    m.add_argument('--romdir',type=Path,required=True)
    m.add_argument('--mra',type=Path,required=True)
    m.add_argument('--dgr1-builder',type=Path,required=True)
    m.add_argument('--out-dir',type=Path,required=True)
    m.add_argument('--confirm-owned-local-inputs',action='store_true',required=True)
    a=p.parse_args(routed_argv())
    try:
        if a.command=='schema-check':print(json.dumps(schema_check(),indent=2))
        elif a.command=='gui':gui()
        elif a.command=='convert':print(json.dumps(publish_outputs(a.input,a.out_dir),indent=2))
        elif a.command=='build-local':print(json.dumps(from_local_archives(a.romdir,a.mra,a.dgr1_builder,a.out_dir),indent=2))
        return 0
    except Exception as e:print('ERROR: '+str(e),file=sys.stderr);return 1
if __name__=='__main__':sys.exit(main())
