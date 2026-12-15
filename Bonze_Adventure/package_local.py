"""Build a ROM-free Pocket ZIP from a locally compiled compressed raw RBF."""
from pathlib import Path
import argparse, hashlib, json, zipfile
r=Path(__file__).resolve().parent
a=argparse.ArgumentParser();a.add_argument('--rbf',type=Path,required=True);a.add_argument('--output',type=Path,required=True);args=a.parse_args()
assert 0<args.rbf.stat().st_size<6*1024*1024 and args.rbf.suffix.lower()=='.rbf'
assert not args.output.exists()
data=args.rbf.read_bytes().translate(bytes(int(f'{i:08b}'[::-1],2) for i in range(256)))
with zipfile.ZipFile(args.output,'x',zipfile.ZIP_DEFLATED) as z:
 for f in sorted((r/'metadata').rglob('*')):
  if f.is_file():z.write(f,f.relative_to(r/'metadata').as_posix())
 z.writestr('Cores/bazset.BonzeAdventure/bitstream.rbf_r',data)
 z.write(r/'tools/rom_builder/BAZSET_BonzeAdventure_ROM_Builder.exe','BAZSET_BonzeAdventure_ROM_Builder.exe')
 for f in ('START_HERE.txt','NOTICE.txt'):z.write(r/f,f)
 for f in ('fx68k','ika87ad','jt2610','jt51'):z.write(r/'source/bonzeadv/baseline_source/rtl'/f/'LICENSE','licenses/'+f+'.txt')
with zipfile.ZipFile(args.output) as z:assert z.testzip() is None
print('ZIP',args.output,hashlib.sha256(args.output.read_bytes()).hexdigest())
