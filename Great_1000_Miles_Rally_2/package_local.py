from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
r=Path(__file__).resolve().parent
bit=r/"source"/"output_files"/"rally2_pocket_compressed.rbf"
builder=r/"tools"/"rom_builder"/"BAZSET_Rally2_ROM_Builder.exe"
lut=bytes(int(f"{x:08b}"[::-1],2) for x in range(256))
with ZipFile(r/"Great1000MilesRally2_Local.zip","w",ZIP_DEFLATED) as z:
    z.writestr("Assets/gtmr2/common/",b"")
    for f in (r/"metadata").rglob("*"):
        if f.is_file():z.write(f,f.relative_to(r/"metadata").as_posix())
    z.writestr("Cores/bazset.Rally2/bitstream.rbf_r",bit.read_bytes().translate(lut))
    z.write(builder,builder.name)
    z.write(r/"START_HERE.txt","START_HERE.txt")
    for n in ("LICENSE","MAME-BSD-3-Clause.txt","NOTICE.txt"):z.write(r/n,"Cores/bazset.Rally2/"+n)
print("Local ROM-free package created; validate before testing.")
