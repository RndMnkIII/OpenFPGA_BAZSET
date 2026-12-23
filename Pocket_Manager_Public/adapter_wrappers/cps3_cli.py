import sys,json
from pathlib import Path
from rom_engine import find_archives,assemble,output_path,save_verified
root=Path(getattr(sys,'_MEIPASS',Path(__file__).resolve().parent))
m=json.loads((root/'manifest.json').read_text(encoding='utf8'))
if len(sys.argv)!=4:raise SystemExit('Usage: adapter ROM-folder output-root variant-index')
v=m['variants'][int(sys.argv[3])]
data=assemble(v,find_archives(sys.argv[1],v))
print(save_verified(output_path(sys.argv[2],m,v),data,v.get('supersedes_sha256',())))
