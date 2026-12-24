"""Reusable BAZSET ROM Builder engine. No game ROMs included."""
from pathlib import Path
import os, struct, zipfile, hashlib, zlib, xml.etree.ElementTree as ET, tempfile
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

def assemble_base(variant, archives):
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

def save_verified(path, data, supersedes=()):
    path.parent.mkdir(parents=True,exist_ok=True)
    if path.exists():
        existing=path.read_bytes()
        if existing==data: return 'Already present and verified'
        # Replace only a file proven to be this builder's own earlier output.
        if hashlib.sha256(existing).hexdigest() in supersedes:
            return replace_superseded(path,data)
        raise ValueError('Output already exists with different bytes. Choose another folder or rename the old ROM first.')
    fd,tmp=tempfile.mkstemp(prefix='.bazset-',suffix='.tmp',dir=path.parent)
    try:
        with os.fdopen(fd,'wb') as f: f.write(data)
        if Path(tmp).read_bytes()!=data: raise IOError('Output readback did not match')
        # Windows rename refuses overwrite. POSIX rename can overwrite, so reserve
        # the destination exclusively even on FAT/exFAT, with cleanup on failure.
        if os.name=='nt':
            os.rename(tmp,path)
        else:
            with path.open('xb') as dst:
                try:
                    dst.write(data);dst.flush();os.fsync(dst.fileno())
                except BaseException:
                    dst.close();path.unlink();raise
    finally:
        if Path(tmp).exists(): Path(tmp).unlink()
    if path.read_bytes()!=data: raise IOError('Output readback did not match')
    return 'Created and verified'

def replace_superseded(path, data):
    fd,tmp=tempfile.mkstemp(prefix='.bazset-',suffix='.tmp',dir=path.parent)
    try:
        with os.fdopen(fd,'wb') as f:
            f.write(data);f.flush();os.fsync(f.fileno())
        if Path(tmp).read_bytes()!=data: raise IOError('Output readback did not match')
        os.replace(tmp,path)
    finally:
        if Path(tmp).exists(): Path(tmp).unlink()
    if path.read_bytes()!=data: raise IOError('Output readback did not match')
    return 'Updated from the earlier BAZSET version and verified'

def decode(gfx,src,tbl,n,xor):
 def read(a):
  if not 0<=a<len(gfx):raise ValueError(f'out of ROM {a:x}')
  return gfx[a^xor]
 out=bytearray();last=0;start=src;table_reads=0;tokens=0
 while len(out)<n:
  q=read(src);src+=1
  if q&128:
   a=tbl+2*(q&127);seq=(read(a),read(a+1));table_reads+=2
  else:seq=(q,)
  for x in seq:
   tokens+=1
   if x&64:out.extend(bytes([last&63])*((x&63)+1))
   else:last=x;out.append(x)
   if len(out)>=n:break
 return out,src-start,table_reads,tokens

def assemble(variant, archives):
    # Reject obsolete P503 Third Strike Hot recipes even if supplied manually.
    if variant.get("id")=="sfiii3n" and (variant.get("format")!="standard" or variant.get("size")!=84410400 or variant.get("sha256")!="a27b5adb3f7ad93489a4b529495ac2c1a8481dac79fc18da5133b2d6d66958fa"):
        raise ValueError("P517 Third Strike requires the verified Standard raw ROM (84,410,400 bytes); P503 Hot SDR is incompatible.")
    if variant.get("format")=="standard":return assemble_base(variant,archives)
    base=dict(variant,size=variant['base_size'],sha256=variant['base_sha256'])
    raw=assemble_base(base,archives)
    return append_hot_verified(variant,raw)


def append_hot_verified(variant,raw):
    if len(raw)!=variant['base_size'] or hashlib.sha256(raw).hexdigest()!=variant['base_sha256']:
        raise ValueError('Base ROM checksum mismatch')
    gfx=raw[32+(0x880000 if variant["base_size"]==46661664 else 0x1080000):]
    compact=variant["format"]=="hot_sdr_ts_compact_p503"
    pp=bytearray(36928 if compact else 196672)
    for i,displacement in variant['hot_displacement'].items():
        struct.pack_into('>I',pp,64+int(i)*16+12,displacement)
    slots=variant['hot_slots']
    order=variant.get('hot_order') or sorted(slots,key=int)
    if len(order)!=len(slots):raise ValueError('Hot row order does not match the row table')
    for i in order:
        record=slots[str(i)]
        src,table,n=record
        payload,*_=decode(gfx,src,table,n,0)
        if len(payload)!=n:raise ValueError('Unexpected decoded row length')
        off=len(pp)
        struct.pack_into('>IIII',pp,(4160 if compact else 65600)+int(i)*16,src,table,n,off)
        pp.extend(payload);pp.extend(bytes((-n)%16))
    capacity=variant.get('pp_capacity',1048576 if compact else 2097152)
    if capacity not in (1048576,2097152,4194304,6291456) or capacity!=variant['size']-variant['base_size']:
        raise ValueError('Invalid PP capacity')
    if len(pp)>capacity:raise ValueError('Hot SDRAM image overflow')
    pp.extend(bytes(capacity-len(pp)))
    if hashlib.sha256(pp).hexdigest()!=variant['pp_sha256']:raise ValueError('Hot data checksum mismatch')
    swapped=bytearray(len(pp));swapped[::2]=pp[1::2];swapped[1::2]=pp[::2]
    raw.extend(swapped)
    patch=variant.get('final_patch')
    if patch:
        at=int(patch['offset']);old=bytes.fromhex(patch['expect_hex']);new=bytes.fromhex(patch['hex'])
        if at<variant['base_size'] or len(old)!=len(new) or raw[at:at+len(old)]!=old:raise ValueError('Final data patch does not apply')
        raw[at:at+len(new)]=new
    if len(raw)!=variant['size'] or hashlib.sha256(raw).hexdigest()!=variant['sha256']:
        raise ValueError('Final Hot SDR checksum mismatch')
    return raw
