from pathlib import Path
import subprocess,sys,zipfile
root=Path(__file__).resolve().parent
subprocess.run([sys.executable,str(root/'verify_local_inputs.py')],check=True)
rbf=root/'source/Brap_Boys_Pocket_P001/fpga_m14_oe/output_files/brap_pocket.rbf'
raw=rbf.read_bytes()
assert 100000<len(raw)<5000000,'Unexpected raw RBF size'
table=bytes(int(f'{n:08b}'[::-1],2) for n in range(256))
dest=root/'BRapBoys_LOCAL_ONLY.zip'
with zipfile.ZipFile(dest,'x',zipfile.ZIP_DEFLATED) as z:
    for f in sorted((root/'metadata').rglob('*')):
        if f.is_file(): z.write(f,f.relative_to(root/'metadata').as_posix())
    z.writestr('Cores/bazset.BRapBoys/bitstream.rbf_r',raw.translate(table))
    tool=root/'tools/rom_builder'
    for name in ('BAZSET_BRapBoys_Pocket_ROM_Builder.exe','README.txt'):
        z.write(tool/name,'ROM Builder/'+name)
    z.writestr('LOCAL_ONLY.txt','Private local build. Contains game-derived initialization in FPGA configuration. Do not redistribute.')
with zipfile.ZipFile(dest) as z:
    assert z.testzip() is None
print('Verified local ZIP:',dest)
