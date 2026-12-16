from pathlib import Path
import sys,json
from dragon_gun_builder import build
def main():
 if len(sys.argv)!=4:raise ValueError('Usage: adapter <local archive directory> <SD root> <variant index>')
 romdir=Path(sys.argv[1]);root=Path(sys.argv[2]);i=int(sys.argv[3])
 if i not in (0,1):raise ValueError('Invalid variant')
 if not root.is_dir():raise ValueError('SD root missing')
 out=root/'Assets'/'dragngun'/'bazset.DragonGun';out.mkdir(parents=True,exist_ok=True)
 external=romdir/'dvi_decrypt.bin'
 print(json.dumps(build(romdir,out,('US','Japan')[i],external if external.is_file() else None)))
if __name__=='__main__':
 try:main()
 except Exception as e:print(str(e),file=sys.stderr);sys.exit(2)

