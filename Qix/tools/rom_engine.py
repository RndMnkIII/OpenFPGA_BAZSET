"""Reusable BAZSET ROM Builder engine. No game ROMs included."""
from pathlib import Path
import os, zipfile, hashlib, zlib, xml.etree.ElementTree as ET, tempfile
from contextlib import ExitStack

def find_archives(location, variant):
    src=Path(location)
    names=[n.casefold() for n in variant['archives']]
    if src.is_file():
        if src.name.casefold() not in names:
            raise ValueError('Wrong ZIP name. Use: '+', '.join(variant['archives']))
        result=[src]
        result += sorted((p for p in src.parent.iterdir() if p.is_file() and p!=src and p.name.casefold() in names),key=lambda p:names.index(p.name.casefold()))
    elif src.is_dir():
        result=[]
        for root, dirs, files in os.walk(src, followlinks=False):
            dirs.sort()
            for name in sorted(files):
                if name.casefold() in names: result.append(Path(root)/name)
        result.sort(key=lambda p:(names.index(p.name.casefold()),len(p.parts),str(p).casefold()))
    else: raise ValueError('Select an existing ZIP or ROM folder.')
    if not result: raise ValueError('No matching MAME ZIP found. Looking only for: '+', '.join(variant['archives']))
    return result

def assemble(variant, archives):
    rom=ET.fromstring(variant['recipe'])
    index={}; bad=[]
    with ExitStack() as stack:
        for path in archives:
            try:
                z=stack.enter_context(zipfile.ZipFile(path))
                for info in z.infolist():
                    if not info.is_dir() and info.file_size <= 64*1024*1024:
                        index.setdefault(info.CRC,[]).append((z,info))
            except (OSError,zipfile.BadZipFile) as e: bad.append(path.name+': '+str(e))
        cache={}
        def part(n):
            repeat=int(n.get('repeat','1'),0)
            if n.get('name') is None: return bytes.fromhex(n.text or '')*repeat
            crc=int(n.get('crc'),16)
            if crc not in cache:
                options=sorted(index.get(crc,[]),key=lambda item:Path(item[1].filename.replace('\\','/')).name!=n.get('name'))
                for z,info in options:
                    try:
                        data=z.read(info)
                        if zlib.crc32(data)&0xffffffff==crc: cache[crc]=data; break
                    except (OSError,RuntimeError,zipfile.BadZipFile): continue
                if crc not in cache:
                    raise ValueError(f"Missing or invalid chip: {n.get('name')} (CRC {crc:08X}). Check that your MAME set is complete." + ('\n'+ '\n'.join(bad) if bad else ''))
            data=cache[crc]
            if n.get('length') is not None and n.get('offset') is None and len(data)!=int(n.get('length'),0): raise ValueError('Unexpected chip size: '+n.get('name'))
            start=int(n.get('offset','0'),0)
            length=int(n.get('length',str(len(data)-start)),0)
            if start<0 or length<0 or start+length>len(data): raise ValueError('Invalid chip range: '+n.get('name'))
            return data[start:start+length]*repeat
        out=bytearray()
        for node in rom:
            if node.tag=='part': out.extend(part(node)); continue
            if node.tag!='interleave': raise ValueError('Unsupported recipe element: '+node.tag)
            width=int(node.get('output'))//8
            parts=[(part(n),n.get('map')) for n in node.findall('part')]
            if width<1 or any(len(m)!=width for _,m in parts): raise ValueError('Invalid interleave map')
            streams=[]
            for j in reversed(range(width)):
                candidates=[(b,m) for b,m in parts if m[j]!='0']
                if len(candidates)!=1: raise ValueError('Invalid interleave lane')
                b,m=candidates[0]
                streams.append(b[int(m[j])-1::max(map(int,m))])
            if len(set(map(len,streams)))!=1: raise ValueError('Mismatching interleave sizes')
            data=bytearray(len(streams[0])*width)
            for j,stream in enumerate(streams): data[j::width]=stream
            out.extend(data)
        data=bytes(out)
        if len(data)!=variant['size'] or (variant.get('sha256') is not None and hashlib.sha256(data).hexdigest()!=variant['sha256']):
            raise ValueError('Output failed the known-good core ROM checksum. Nothing was written.')
        return data

def output_path(root, manifest, variant):
    root=Path(root)
    rel=Path(manifest['asset_directory'])
    if tuple(x.casefold() for x in root.parts[-len(rel.parts):])==tuple(x.casefold() for x in rel.parts):
        return root/variant['output']
    return root/rel/variant['output']

def save_verified(path, data):
    path.parent.mkdir(parents=True,exist_ok=True)
    if path.exists():
        if path.read_bytes()==data: return 'Already present and verified'
        raise ValueError('Output already exists with different bytes. Choose another folder or rename the old ROM first.')
    fd,tmp=tempfile.mkstemp(prefix='.bazset-',suffix='.tmp',dir=path.parent)
    try:
        with os.fdopen(fd,'wb') as f: f.write(data)
        if Path(tmp).read_bytes()!=data: raise IOError('Output readback did not match')
        # Windows rename refuses to overwrite a new destination file.
        os.rename(tmp,path)
    finally:
        if Path(tmp).exists(): Path(tmp).unlink()
    if path.read_bytes()!=data: raise IOError('Output readback did not match')
    return 'Created and verified'
