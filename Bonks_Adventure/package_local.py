from pathlib import Path
import zipfile
p=Path(__file__).resolve().parent
rbf=p/'source/output_files/bonk_pocket_compressed.rbf'
b=rbf.read_bytes()
assert 50000<len(b)<7*1024*1024
out=p/'BonksAdventure_Local.zip'
with zipfile.ZipFile(out,'x',zipfile.ZIP_DEFLATED) as z:
    for f in (p/'metadata').rglob('*'):
        if f.is_file():z.write(f,f.relative_to(p/'metadata').as_posix())
    z.writestr('Cores/bazset.BonksAdventure/bitstream.rbf_r',b.translate(bytes(int(f'{x:08b}'[::-1],2) for x in range(256))))
    exe=p/'tools/rom_builder/BAZSET_BonksAdventure_ROM_Builder.exe'
    z.write(exe,exe.name)
    z.write(p/'START_HERE.txt','START_HERE.txt')
print(out)
