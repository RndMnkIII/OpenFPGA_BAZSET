#!/usr/bin/env python3
"""BAZSET: ship one MRA beside every instance JSON in each *_Pocket.zip (and mirror into source Assets).
Single-slot cores (no instance JSONs): ship the core's mra/*.mra in Assets/<platform>/common/.
Usage: pack_mras.py <repo> [--apply] [core ...]   Bitstream and all other entries are copied byte-for-byte."""
import sys,os,re,json,glob,zipfile,hashlib,shutil
args=[a for a in sys.argv[1:] if a!='--apply']; apply='--apply' in sys.argv
repo=args[0]; only=args[1:]
def norm(s): return re.sub(r'[^a-z0-9]','',s.lower())
def sha(p): return hashlib.sha256(open(p,'rb').read()).hexdigest()
def minfo(p):
    t=open(p,encoding='utf-8',errors='replace').read()
    s=re.search(r'<setname>(.*?)</setname>',t); n=re.search(r'<name>(.*?)</name>',t)
    return norm(s.group(1) if s else os.path.basename(p)[:-4]), norm(n.group(1) if n else '')
report={'zips':{},'exceptions':[]}
for core in sorted(os.listdir(repo)):
    if only and core not in only: continue
    cd=os.path.join(repo,core)
    for zp in glob.glob(cd+'/*_Pocket.zip')+glob.glob(cd+'/*Pocket.zip'):
        zp=os.path.realpath(zp)
        if zp in report['zips'] or not os.path.isdir(cd): continue
        zf=zipfile.ZipFile(zp); names=zf.namelist()
        plat=next((m.group(1) for n in names for m in [re.match(r'Assets/([^/]+)/',n)] if m),None)
        if not plat: continue
        js=[n for n in names if re.match(r'Assets/[^/]+/(?!common/)[^/]+/[^/]+\.json$',n)]
        mra_files=sorted(glob.glob(cd+'/mra/*.mra'))
        adds={}  # zip entry -> source mra path
        if js:
            idx={}
            for p in mra_files:
                s,n=minfo(p); idx.setdefault(s,p); idx.setdefault(n,p); idx.setdefault(norm(os.path.basename(p)[:-4]),p)
            for j in js:
                d=json.loads(zf.read(j))
                stems=[norm(os.path.splitext(os.path.basename(x['filename']))[0]) for x in d['instance'].get('data_slots',[]) if x.get('filename')]
                cands=stems+[norm(os.path.basename(j)[:-5])]
                m=re.search(r'\[([^\]]+)\]\.json$',j)
                if m: cands.append(norm(m.group(1)))
                hit=next((idx[c] for c in cands if c in idx),None)
                if hit: adds[j[:-5]+'.mra']=hit
                else: report['exceptions'].append((core,os.path.basename(j),stems))
        adds={k:v for k,v in adds.items() if k not in names}
        # Rule 67: mra/ dir at zip root must equal the repo mra/ dir exactly
        mdir=cd+'/mra'; mfiles={}
        if os.path.isfile(mdir+'/README.md'):
            for root,_,fs in os.walk(mdir):
                for f in fs:
                    p=os.path.join(root,f); mfiles['mra/'+os.path.relpath(p,mdir).replace(os.sep,'/')]=p
        stale=[n for n in names if n.startswith('mra/') and not n.endswith('/') and (n not in mfiles or zf.read(n)!=open(mfiles[n],'rb').read())]
        newm={k:v for k,v in mfiles.items() if k not in names or k in stale}
        if mfiles and not stale and not newm and not adds: continue
        if not adds and not newm and not stale: continue
        allm=dict(adds); allm.update(newm)
        old=sha(zp)
        report['zips'][zp]={'core':core,'adds':len(adds),'mradir':len(newm),'old':old,'json':len(js)}
        if not apply: continue
        tmp=zp+'.tmp'
        with zipfile.ZipFile(tmp,'w') as out:
            for i in zf.infolist():
                if i.filename in stale: continue
                out.writestr(i,zf.read(i.filename),compress_type=i.compress_type)
            for k,v in allm.items():
                zi=zipfile.ZipInfo(k,date_time=(2026,12,19,0,0,0)); zi.compress_type=zipfile.ZIP_DEFLATED; zi.external_attr=0o644<<16
                out.writestr(zi,open(v,'rb').read())
        # verify every original entry identical
        a=zipfile.ZipFile(zp); b=zipfile.ZipFile(tmp)
        assert b.testzip() is None
        for i in a.infolist():
            if i.filename in stale: continue
            assert a.read(i.filename)==b.read(i.filename),i.filename
        a.close(); b.close(); zf.close(); os.replace(tmp,zp)
        report['zips'][zp]['new']=sha(zp)
        # mirror into source Assets
        for k,v in adds.items():
            rel=os.path.dirname(k)
            for src in glob.glob(cd+'/**/'+rel,recursive=True):
                if 'Pocket_Manager_Public' in src: continue
                shutil.copy(v,os.path.join(src,os.path.basename(k)))
for z,r in report['zips'].items(): print(f"{r['core']}: +{r['adds']} beside-JSON, mra/ files synced {r['mradir']} (json={r['json']})")
print('EXCEPTIONS (no expressible MRA):')
for e in report['exceptions']: print('  ',e)
json.dump(report,open(os.path.expanduser('~/pack_report.json'),'w'),indent=1)
