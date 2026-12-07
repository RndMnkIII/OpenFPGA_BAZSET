from pathlib import Path
import argparse,hashlib,json,zipfile,zlib,xml.etree.ElementTree as ET
def sha(b):return hashlib.sha256(b).hexdigest()
def assemble(mra,archive):
    root=ET.parse(mra).getroot()
    rom=next(n for n in root.findall("rom") if n.get("index")=="0")
    with zipfile.ZipFile(archive) as z:
        bycrc={}
        for i in z.infolist():bycrc.setdefault(i.CRC,[]).append(i)
        def part(n):
            if "name" not in n.attrib:
                b=bytes.fromhex(n.text or "")
                return b*int(n.get("repeat","1"),0)
            crc=int(n.attrib["crc"],16)
            options=bycrc.get(crc,[])
            if not options:raise ValueError(f"{mra.name}: missing chip {n.get('name')} CRC {crc:08x}")
            i=next((i for i in options if Path(i.filename).name==n.get("name")),options[0])
            b=z.read(i);assert zlib.crc32(b)&0xffffffff==crc
            s=int(n.get("offset","0"),0);l=int(n.get("length",str(len(b)-s)),0)
            assert s+l<=len(b)
            return b[s:s+l]*int(n.get("repeat","1"),0)
        out=bytearray()
        for n in rom:
            if n.tag=="part":out.extend(part(n));continue
            if n.tag!="interleave":raise ValueError(n.tag)
            width=int(n.get("output"))//8
            parts=[(part(p),p.attrib["map"]) for p in n.findall("part")]
            assert all(len(m)==width for b,m in parts)
            streams=[]
            for j in reversed(range(width)):
                b,m=next((b,m) for b,m in parts if m[j]!="0")
                streams.append(b[int(m[j])-1::max(map(int,m))])
            assert len(set(map(len,streams)))==1
            inter=bytearray(len(streams[0])*width)
            for j,s in enumerate(streams):inter[j::width]=s
            out.extend(inter)
    assert len(out)==0xec220,(mra.name,len(out))
    return root.findtext("setname"),bytes(out)
def main():
    ap=argparse.ArgumentParser();ap.add_argument("archive",type=Path);ap.add_argument("mras",type=Path);ap.add_argument("out",type=Path);a=ap.parse_args()
    a.out.mkdir(parents=True,exist_ok=True)
    records={}
    for mra in sorted(a.mras.rglob("*.mra")):
        name,data=assemble(mra,a.archive); (a.out/(name+".rom")).write_bytes(data)
        records[name]={"length":len(data),"sha256":sha(data),"md5":hashlib.md5(data).hexdigest()}
        print(name,len(data),sha(data))
    assert len(records)==5
    return records
if __name__=="__main__":main()
