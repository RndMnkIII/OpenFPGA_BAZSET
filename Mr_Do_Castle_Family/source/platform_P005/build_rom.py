"""Local user-supplied ROM converter; no ROM files or game data bundled."""
import argparse, hashlib, pathlib, struct, xml.etree.ElementTree as ET, zipfile, zlib
SIZE=0x48400
def build(mra, romdir, out):
    root=ET.parse(mra).getroot()
    source=root.find("./rom[@index='0']")
    ident=int(root.find("./rom[@index='1']/part").text.strip(),16)
    dips=bytes.fromhex(root.find("switches").attrib["default"].replace(","," "))
    if ident not in range(10) or len(dips)!=2: raise ValueError("invalid profile")
    parts={}
    for name in source.attrib["zip"].split("|"):
        path=romdir/name
        if path.exists():
            with zipfile.ZipFile(path) as z:
                for info in z.infolist():
                    if not info.is_dir():
                        parts.setdefault(info.CRC,[]).append((path,info.filename,info.file_size))
    data=bytearray()
    for part in source:
        if part.tag!="part": raise ValueError("unsupported MRA directive")
        if "name" in part.attrib:
            crc=int(part.attrib["crc"],16)
            candidates=parts.get(crc,[])
            if not candidates: raise ValueError(f"missing verified ROM {part.attrib['name']} CRC {crc:08x}")
            path,name,length=candidates[0]
            if length>SIZE-len(data): raise ValueError("oversize ROM")
            with zipfile.ZipFile(path) as z: chunk=z.read(name)
            if zlib.crc32(chunk)!=crc: raise ValueError("ROM CRC mismatch")
            data.extend(chunk)
        else:
            data.extend(bytes.fromhex(part.text or "")*int(part.attrib.get("repeat","1")))
        if len(data)>SIZE: raise ValueError("oversize image")
    if len(data)!=SIZE: raise ValueError(f"incorrect image size {len(data):#x}")
    if hashlib.md5(data).hexdigest()!=source.attrib["md5"].lower(): raise ValueError("full MRA image MD5 mismatch")
    packed=bytes([ident])+dips+b"\0"+data
    packed+=struct.pack(">I",zlib.crc32(packed))
    out.write_bytes(packed)
    return len(packed),hashlib.sha256(packed).hexdigest()
if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("mra",type=pathlib.Path);p.add_argument("romdir",type=pathlib.Path);p.add_argument("output",type=pathlib.Path)
    a=p.parse_args()
    if a.output.suffix.lower()!=".rom": p.error("output must end in .rom")
    print(build(a.mra,a.romdir,a.output))
