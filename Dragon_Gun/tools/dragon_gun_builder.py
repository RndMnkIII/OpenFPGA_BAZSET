"""Local-only Dragon Gun DGR2 builder. ROM files and DVI LUT are supplied by the user."""
from pathlib import Path
import argparse, hashlib, json, struct, tempfile, zipfile, zlib, sys
import rom_prepare as prep
import build_local_dgr2 as dgr2
from dvi_preprocess import authenticate_lut
ROOT=Path(__file__).resolve().parent
RECIPE=ROOT/'Dragon Gun (builder input only).mra'
def get_lut(romdir,external):
 if external:
  b=external.read_bytes();authenticate_lut(b);return b
 for name in ('dragngun.zip','dragngunj.zip'):
  p=romdir/name
  if p.is_file():
   with zipfile.ZipFile(p) as z:
    for i in z.infolist():
     if i.file_size==1024 and i.CRC==0x2d049a30:
      b=z.read(i);authenticate_lut(b);return b
 raise ValueError('Missing authenticated dvi_decrypt.bin. Supply your own reconstructed DVI LUT file or an updated local archive that contains it.')
def build(romdir,out,region='Both',lutfile=None):
 dgr2.schema_check()
 if not romdir.is_dir() or not out.is_dir():raise ValueError('Select existing input and output directories.')
 lut=get_lut(romdir,lutfile); table=prep.load_descriptor()
 picks={'US':('dragngun',),'Japan':('dragngunj',),'Both':('dragngun','dragngunj')}[region]
 with tempfile.TemporaryDirectory(prefix='dragon_gun_local_') as wd:
  paths=[]
  for g in picks:
   flag=int(g=='dragngunj');r=dgr2.REGIONS[flag]
   data,receipt=prep.prepare(prep.assemble_mra(RECIPE,romdir,g),g,lut,table)
   seg=[data[n+'.bin'] for n,*_ in prep.MAP]+[data['dvi_decoded.bin']]
   blob=b'DGR1'+struct.pack('>I',flag)+b''.join(seg)
   if len(blob)!=dgr2.TOTAL or hashlib.sha256(blob).hexdigest()!=dgr2.DGR1_HASH[r]:raise ValueError('Authenticated DGR1 digest mismatch: '+r)
   p=Path(wd)/dgr2.name(r);p.write_bytes(blob);paths.append(p)
  return dgr2.publish_outputs(paths,out)
def gui():
 import tkinter as tk
 from tkinter import ttk,filedialog,messagebox
 from threading import Thread
 from queue import Queue,Empty
 app=tk.Tk();app.title('BAZSET Dragon Gun ROM Builder');app.resizable(True,False)
 body=ttk.Frame(app,padding=16);body.pack(fill='both',expand=True);body.columnconfigure(1,weight=1)
 fields={};q=Queue()
 def row(i,key,label,folder):
  var=tk.StringVar();fields[key]=var;ttk.Label(body,text=label).grid(row=i,column=0,sticky='w',pady=4);ttk.Entry(body,textvariable=var,width=48).grid(row=i,column=1,sticky='ew')
  def choose():
   path=filedialog.askdirectory() if folder else filedialog.askopenfilename(title='Select your own dvi_decrypt.bin',filetypes=[('Binary','*.bin'),('All files','*.*')])
   if path:var.set(path)
  ttk.Button(body,text='Browse',command=choose).grid(row=i,column=2,padx=5)
 row(0,'romdir','Local ROM archive folder',True);row(1,'lut','DVI LUT (if not in archive)',False);row(2,'out','Output folder',True)
 region=tk.StringVar(value='Both');ttk.Label(body,text='Region').grid(row=3,column=0,sticky='w');ttk.Combobox(body,textvariable=region,values=['Both','US','Japan'],state='readonly').grid(row=3,column=1,sticky='w')
 owned=tk.BooleanVar();ttk.Checkbutton(body,text='I own the local ROM inputs.',variable=owned).grid(row=4,column=0,columnspan=3,sticky='w',pady=6)
 status=tk.StringVar(value='Ready. No ROMs are supplied or downloaded.');ttk.Label(body,textvariable=status,wraplength=480).grid(row=6,column=0,columnspan=3,sticky='w',pady=8)
 def run():
  if not owned.get():messagebox.showerror('Confirmation required','Confirm you own the local ROM inputs.');return
  vals={k:v.get() for k,v in fields.items()};sel=region.get()
  if not vals['romdir'] or not vals['out']:messagebox.showerror('Missing input','Select archive and output folders.');return
  button.configure(state='disabled');status.set('Building and verifying DGR2 locally...')
  def worker():
   try:q.put((True,build(Path(vals['romdir']),Path(vals['out']),sel,Path(vals['lut']) if vals['lut'] else None)))
   except Exception as e:q.put((False,str(e)))
  Thread(target=worker,daemon=True).start()
 def poll():
  try:ok,result=q.get_nowait()
  except Empty:app.after(150,poll);return
  button.configure(state='normal')
  if ok:status.set('Success: '+', '.join(x['filename'] for x in result));messagebox.showinfo('Verified','All selected output digests matched.')
  else:status.set('Error: '+result);messagebox.showerror('Build failed',result)
  app.after(150,poll)
 button=ttk.Button(body,text='Build verified ROMs',command=run);button.grid(row=5,column=1,sticky='e');app.after(150,poll);app.mainloop()
def main():
 if len(sys.argv)==1:gui();return
 a=argparse.ArgumentParser(description=__doc__);a.add_argument('--romdir',type=Path);a.add_argument('--out-dir',type=Path);a.add_argument('--region',choices=['US','Japan','Both'],default='Both');a.add_argument('--lut',type=Path);a.add_argument('--confirm-owned-local-inputs',action='store_true');a.add_argument('--schema-check',action='store_true')
 n=a.parse_args()
 if n.schema_check:print(json.dumps(dgr2.schema_check()));return
 if not n.confirm_owned_local_inputs or not n.romdir or not n.out_dir:a.error('Select local dirs and confirm owned inputs.')
 print(json.dumps(build(n.romdir,n.out_dir,n.region,n.lut),indent=2))
if __name__=='__main__':main()

