from pathlib import Path
import zipfile,sys
p=Path(__file__).resolve().parent
rbf,out=map(Path,sys.argv[1:])
assert out.resolve()!=(p/'MugSmashers_Pocket.zip').resolve()
raw=rbf.read_bytes();assert 1000000<len(raw)<4000000
table=bytes(int(f'{n:08b}'[::-1],2) for n in range(256))
with zipfile.ZipFile(p/'MugSmashers_Pocket.zip') as z:files={n:z.read(n) for n in z.namelist()}
files['Cores/bazset.MugSmashers/bitstream.rbf_r']=raw.translate(table)
with zipfile.ZipFile(out,'x',zipfile.ZIP_DEFLATED) as z:
 for n,b in files.items():z.writestr(n,b)
with zipfile.ZipFile(out) as z:assert z.testzip() is None
print(out)
