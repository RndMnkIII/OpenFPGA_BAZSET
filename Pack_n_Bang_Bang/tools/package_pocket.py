# Modified 2026-12-10 by Javier (RndMnkIII): Packaging asserts cartridge_adapter == 0 (Analogizer drives the cartridge port). Analogizer support only; core logic unchanged. See Analogizer.md.
from pathlib import Path
import sys,zipfile,json,hashlib
R=Path(__file__).resolve().parent.parent; S=R/'source'; M=S/'metadata'
rbf,exe,out=map(Path,sys.argv[1:4]); assert rbf.is_file() and exe.is_file()
prefix='Cores/bazset.PackNBangBang/'
rev=bytes(int(f'{n:08b}'[::-1],2) for n in range(256))
assert json.loads((M/'core.json').read_text())['core']['framework']['hardware']['cartridge_adapter']==0
files={prefix+n:(M/n).read_bytes() for n in ('core.json','data.json','input.json','interact.json','video.json','audio.json','variants.json','info.txt','icon.bin')}
files[prefix+'bitstream.rbf_r']=rbf.read_bytes().translate(rev)
files[prefix+'LICENSE']=(R/'LICENSE').read_bytes()
files[prefix+'NOTICE.txt']=(R/'NOTICE.txt').read_bytes()
files['Platforms/packbang.json']=(M/'platform.json').read_bytes()
files['Platforms/_images/packbang.bin']=(M/'platform.bin').read_bytes()
files['Assets/packbang/common/README.txt']=(R/'tools/asset_readme.txt').read_bytes()
files['BAZSET-logo.jpg']=(R/'tools/rom_builder/logo.jpg').read_bytes()
files['BAZSET_PackNBangBang_Pocket_ROM_Builder.exe']=exe.read_bytes()
files['START_HERE.txt']=(R/'START_HERE.txt').read_bytes()
assert not any(n.lower().endswith(('.rom','.sof','.zip','.7z')) for n in files)
with zipfile.ZipFile(out,'x',zipfile.ZIP_DEFLATED) as z:
 for n,b in sorted(files.items()):z.writestr(n,b)
with zipfile.ZipFile(out) as z:
 assert z.testzip() is None
 for n,b in files.items():assert z.read(n)==b,n
print(out,hashlib.sha256(out.read_bytes()).hexdigest())
