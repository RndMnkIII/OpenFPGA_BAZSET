# Modified 2026-12-10 by Javier (RndMnkIII): Packaging asserts cartridge_adapter == 0 (Analogizer drives the cartridge port). Analogizer support only; core logic unchanged. See Analogizer.md.
from pathlib import Path
import zipfile, json
p=Path(__file__).resolve().parent
q=p/'source/output_files/bloodwar_pocket_compressed.rbf'
assert q.is_file() and 0<q.stat().st_size<7*1024*1024
exe=p/'tools/rom_builder/BAZSET_BloodWarrior_ROM_Builder.exe'
assert exe.is_file()
files={x.relative_to(p/'metadata').as_posix():x.read_bytes() for x in (p/'metadata').rglob('*') if x.is_file()}
assert not any(x.lower().endswith(('.rom','.zip','.nv','.eep')) for x in files)
core='Cores/bazset.BloodWarrior'
assert json.loads(files[core+'/core.json'])['core']['framework']['hardware']['cartridge_adapter']==0
files[core+'/bitstream.rbf_r']=q.read_bytes().translate(bytes(int(f'{i:08b}'[::-1],2) for i in range(256)))
files[exe.name]=exe.read_bytes()
files['START_HERE.txt']=(p/'START_HERE.txt').read_bytes()
for n,src in [('LICENSE.txt','LICENSE'),('NOTICE.txt','NOTICE.txt'),('MAME-BSD-3-Clause.txt','MAME-BSD-3-Clause.txt')]:files[core+'/'+n]=(p/src).read_bytes()
with zipfile.ZipFile(p/'BloodWarrior_Local.zip','x',zipfile.ZIP_DEFLATED) as z:
    for n,b in files.items():z.writestr(n,b)
with zipfile.ZipFile(p/'BloodWarrior_Local.zip') as z:assert z.testzip() is None
print('ROM-free local package created; run Library validator before installation.')
