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

def interleave(chips):
    if not chips or len(set(map(len,chips)))!=1:raise ValueError('Invalid chip lane sizes')
    out=bytearray(len(chips)*len(chips[0]))
    for lane,chip in enumerate(chips):out[lane::len(chips)]=chip
    return out

def assemble(variant, archives):
    found={}
    with ExitStack() as stack:
        zips=[]
        for p in archives:
            try:zips.append(stack.enter_context(zipfile.ZipFile(p)))
            except (OSError,zipfile.BadZipFile):continue
        for ch in variant['chips']:
            size=int(ch['size']);crc=int(ch['crc'],16);verified=None
            for z in zips:
                for e in z.infolist():
                    if e.file_size!=size or e.CRC!=crc:continue
                    try:data=z.read(e)
                    except (OSError,RuntimeError,zipfile.BadZipFile):continue
                    if len(data)==size and zlib.crc32(data)&0xffffffff==crc and hashlib.sha1(data).hexdigest()==ch['sha1']:
                        verified=data;break
                if verified is not None:break
            if verified is None:raise ValueError('Missing or invalid ROM chip: '+ch['name']+' (CRC '+ch['crc']+')')
            found[ch['region']]=verified
    out=bytearray.fromhex(variant['header_hex']);out+=found['bios']
    for simm in (1,2):
        lanes=[found.get(f'simm{simm}.{j}') for j in (1,0,3,2)]
        if all(x is None for x in lanes):continue
        if any(x is None for x in lanes):raise ValueError('Incomplete program lanes')
        out+=interleave(lanes)
    for simm in (3,4,5,6):
        lanes=[found[f'simm{simm}.{j}'] for j in range(8) if f'simm{simm}.{j}' in found]
        if len(lanes)%2:raise ValueError('Incomplete graphics lane pair')
        for j in range(0,len(lanes),2):out+=interleave(lanes[j:j+2])
    if len(out)!=variant['size'] or hashlib.sha256(out).hexdigest()!=variant['sha256']:
        raise ValueError('Packed ROM checksum mismatch. Nothing written.')
    return out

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
