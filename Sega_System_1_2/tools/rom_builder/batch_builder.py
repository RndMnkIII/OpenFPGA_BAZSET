"""Batch conversion of user-provided archive data via existing MRA recipes.
No game files supplied. P001 transport format is provisional."""
from pathlib import Path
from collections import defaultdict, Counter
import argparse, base64, hashlib, json, os, re, tempfile, zipfile, zlib
import xml.etree.ElementTree as ET

from pocket_decrypt_policy import apply as apply_pocket_decrypt
from pocket_geometry_policy import apply as apply_pocket_geometry

HERE=Path(__file__).resolve().parent
PAYLOAD=524288
ASSET_DIR=Path('Assets/segasys12/common')

def token(s):
    return base64.b64encode(s.encode('utf-8')).decode('ascii')

def canonical(e):
    attrs=';'.join(token(k)+':'+token(v) for k,v in sorted(e.attrib.items()))
    body=''.join(c for c in ''.join(e.itertext()) if not c.isspace())
    return '['+token(e.tag)+'|'+attrs+'|'+token(body)+'|'+''.join(canonical(n) for n in e)+']'

def load_profiles(directory):
    profiles=[]
    for path in sorted(Path(directory).glob('*.mra')):
        try:
            r=ET.parse(path).getroot()
            n=r.find("rom[@index='0']")
            m=r.find("rom[@index='1']")
            if n is None or m is None: raise ValueError('Missing payload or mode')
            digest=n.get('md5','').strip().lower()
            if digest not in ('','none') and not re.fullmatch(r'[0-9a-f]{32}',digest):raise ValueError('Malformed MRA reference MD5')
            name=r.findtext('setname') or ''
            if not re.fullmatch(r'[a-zA-Z0-9_-]+',name):raise ValueError('Invalid set name')
            mode=bytes.fromhex(' '.join(x.text or '' for x in m.findall('part')))
            if not 1<=len(mode)<=4:raise ValueError('Invalid mode length')
            switches=r.find('switches')
            dips=bytes.fromhex(switches.get('default','FF,FF').replace(',',' ')) if switches is not None else b'\xff\xff'
            if len(dips)!=2:raise ValueError('Invalid DIP defaults')
            names={s.strip().casefold() for s in n.get('zip','').split('|') if s.strip()}
            names.add(name.casefold()+'.zip')
            body=(canonical(n)+'|'+base64.b64encode(b'S1'+mode.ljust(4,b'\0')+dips).decode('ascii')).encode('utf-8')
            profiles.append(dict(title=r.findtext('name') or path.stem,name=name,archives=sorted(names),
                         recipe=n,mode=mode.ljust(4,b'\0'),dips=dips,source=path.name,
                         fingerprint=hashlib.sha256(body).hexdigest()))
        except Exception as e:
            profiles.append(dict(title=path.stem,source=path.name,error=str(e)))
    seen=set(); unique=[]
    for p in profiles:
        if 'error' not in p:
            sig=(p['name'].casefold(),p['fingerprint'])
            if sig in seen: continue
            seen.add(sig)
        unique.append(p)
    counts=Counter(p['name'].casefold() for p in unique if 'name' in p)
    for p in unique:
        if 'name' in p:
            suffix='-'+p['fingerprint'][:10] if counts[p['name'].casefold()]>1 else ''
            p['output']=(p['title'] if p['name'] in ('nprinceso','sscandal') else p['name'])+suffix+'.rom'
    collisions=Counter(p['output'].casefold() for p in unique if 'output' in p)
    for p in unique:
        if 'output' in p and collisions[p['output'].casefold()]>1:
            p['error']='Ambiguous output filename '+p.pop('output')
    return unique

def scan_folder(folder,wanted):
    folder=Path(folder)
    if not folder.is_dir():raise ValueError('Select an existing MAME ROM folder')
    paths=defaultdict(list)
    for root,dirs,files in os.walk(folder,followlinks=False):
        dirs.sort()
        for filename in sorted(files):
            if filename.casefold() in wanted: paths[filename.casefold()].append(Path(root)/filename)
    return paths

class ArchiveCache:
    def __init__(self):
        self.index={}
    def get(self,path):
        if path not in self.index:
            bycrc=defaultdict(list)
            with zipfile.ZipFile(path) as z:
                for info in z.infolist():
                    if not info.is_dir() and info.file_size<=PAYLOAD:bycrc[info.CRC].append(info.filename)
            self.index[path]=bycrc
        return self.index[path]
    def chip(self,paths,crc):
        for path in paths:
            try:
                entries=self.get(path).get(crc,[])
                if entries:
                    with zipfile.ZipFile(path) as z:
                        for name in entries:
                            data=z.read(name)
                            if zlib.crc32(data)&0xffffffff==crc:return data
            except (OSError,RuntimeError,zipfile.BadZipFile):continue
        raise ValueError(f'Missing or invalid chip CRC {crc:08x}')

def assemble(p,paths,cache):
    out=bytearray()
    recipe=p['recipe']
    # Only ordinary, existing wiring recipes; unsupported operations fail closed.
    if any(n.tag!='part' for n in recipe):raise ValueError('Recipe requires unsupported operation; not converted')
    for n in recipe:
        if n.get('name'):
            data=cache.chip(paths,int(n.get('crc'),16))
            start=int(n.get('offset','0'),0)
            size=int(n.get('length',str(len(data)-start)),0)
            if start<0 or size<0 or start+size>len(data):raise ValueError('Invalid part range')
            data=data[start:start+size]
        else:data=bytes.fromhex(n.text or '')
        repeat=int(n.get('repeat','1'),0)
        if repeat<0 or len(out)+len(data)*repeat>PAYLOAD:raise ValueError('Payload exceeds current P001 limit')
        out.extend(data*repeat)
    if not out:raise ValueError('Empty payload')
    md5=recipe.get('md5','').strip().lower()
    if re.fullmatch(r'[0-9a-f]{32}',md5):
        if hashlib.md5(out).hexdigest()!=md5:raise ValueError('Assembled MRA checksum mismatch')
        assurance='chip CRC + recipe MD5'
    else:assurance='chip CRC; recipe has no reference MD5'
    return b'S1'+p['mode']+p['dips']+bytes(out).ljust(PAYLOAD,b'\0'),assurance

def save(path,data):
    path.parent.mkdir(parents=True,exist_ok=True)
    if path.exists():
        if path.stat().st_size==len(data) and path.read_bytes()==data: return 'verified existing'
        raise ValueError('Different output already exists; not overwritten')
    fd,tmp=tempfile.mkstemp(prefix='.bazset-',dir=path.parent)
    try:
        with os.fdopen(fd,'wb') as f:f.write(data)
        if Path(tmp).read_bytes()!=data:raise IOError('Output readback mismatch')
        # Use a hard link for atomic no-overwrite; Windows FAT/exFAT fallback
        # uses exclusive creation, and removes only this invocation's partial file.
        try:os.link(tmp,path)
        except FileExistsError:raise ValueError('Output appeared while building; not overwritten')
        except OSError:
            f=None
            try:
                f=path.open('xb')
                with f: f.write(data)
            except BaseException:
                if f is not None:path.unlink(missing_ok=True)
                raise
        if path.read_bytes()!=data:raise IOError('Output readback mismatch')
        return 'built'
    finally:Path(tmp).unlink(missing_ok=True)

def batch(source,dest,profiles_dir=HERE/'profiles',progress=print):
    profiles=load_profiles(profiles_dir)
    if not profiles:raise ValueError('No supported profiles found')
    wanted={a for p in profiles for a in p.get('archives',[])}
    paths=scan_folder(source,wanted)
    cache=ArchiveCache(); results=[]
    target=Path(dest)
    if tuple(x.casefold() for x in target.parts[-3:])!=tuple(x.casefold() for x in ASSET_DIR.parts):target=target/ASSET_DIR
    for p in profiles:
        row=dict(title=p['title'],profile=p['source'])
        try:
            if 'error' in p:raise ValueError(p['error'])
            candidates=[x for a in p['archives'] for x in paths.get(a,[])]
            if not candidates:
                row.update(status='missing',detail='No matching ZIP')
            else:
                data,assurance=assemble(p,candidates,cache)
                data,postprocessed=apply_pocket_decrypt(p['name'],p['fingerprint'],data)
                if postprocessed:assurance+=' + Pocket decrypt transform verified (pre/post SHA256)'
                data,geometry_changed=apply_pocket_geometry(p['name'],p['fingerprint'],data)
                if geometry_changed:assurance+=' + MAME native 256-pixel geometry verified (pre/post SHA256)'
                path=target/p['output']
                status=save(path,data)
                row.update(status=status,output=str(path),bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),detail=assurance)
        except Exception as e:row.update(status='skipped',detail=str(e))
        results.append(row)
        progress(f"{row['status'].upper()}: {row['title']} - {row['detail']}")
    return results

def cli():
    a=argparse.ArgumentParser()
    a.add_argument('source',type=Path);a.add_argument('destination',type=Path)
    a.add_argument('--profiles',type=Path,default=HERE/'profiles')
    args=a.parse_args()
    rows=batch(args.source,args.destination,args.profiles)
    print(json.dumps(rows,indent=2))
    print(dict(Counter(r['status'] for r in rows)))
if __name__=='__main__':cli()
