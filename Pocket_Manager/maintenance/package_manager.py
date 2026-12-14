#!/usr/bin/env python3
"""Build a ROM-free manager release ZIP from the already-built official executable.
Manifest is written beside the ZIP (not live) until the public downloaded asset is verified.
"""
import argparse, hashlib, json, pathlib, re, zipfile
P=pathlib.Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--out',type=pathlib.Path,required=True);a=p.parse_args()
a.out.mkdir(parents=True,exist_ok=True)
v=re.search(r'AssemblyVersion\("(\d+\.\d+\.\d+)\.0"\)',(P/'AssemblyInfo.cs').read_text(encoding='utf8'))[1]
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
cat=json.loads((P/'catalogue.json').read_text(encoding='utf8'))
files={'BAZSET_Pocket_Manager.exe':P/'BAZSET_Pocket_Manager.exe','catalogue.json':P/'catalogue.json','README.txt':P/'README.md'}
for c in cat['cores']+cat.get('previews',[]):
 for a0 in [{'path':c['adapter'],'sha256':c['adapter_sha256']}]+c['extras']:
  src=P/a0['path'];assert src.is_file() and sha(src)==a0['sha256'],a0['path'];files[a0['path']]=src
for f in (P/'theme').rglob('*'):
 if f.is_file() and 'live-art' not in f.parts:files[f.relative_to(P).as_posix()]=f
allowed={'.exe','.json','.mra','.txt','.md','.ttf','.png','.jpg','.svg','.ico','.otf'}
assert all(pathlib.Path(n).suffix.lower() in allowed for n in files)
dest=a.out/'BAZSET_Pocket_Manager.zip'
with zipfile.ZipFile(dest,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
 for rel,f in files.items():z.write(f,'BAZSET Pocket Manager/'+rel)
with zipfile.ZipFile(dest) as z:
 assert z.testzip() is None and len(z.namelist())==len(files)
 assert not any(n.lower().endswith(('.rom','.rbf','.rbf_r','.bin')) for n in z.namelist())
m={'version':v,'url':'https://github.com/bazset/OpenFPGA_BAZSET/releases/download/pocket-manager-v'+v+'/'+dest.name,'sha256':sha(dest),'size':dest.stat().st_size}
(a.out/'manager-release.candidate.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf8')
print('ROM-free ZIP:',dest,'|',len(files),'files |',m['size'],'bytes |',m['sha256'])
print('Publish the asset first; verify its public download and only then promote manager-release.candidate.json to Pocket_Manager/manager-release.json.')
