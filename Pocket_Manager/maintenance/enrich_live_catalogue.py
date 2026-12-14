#!/usr/bin/env python3
"""Prepare schema-1 live catalogue metadata after updating ROM builder and release manifests.
Run from source repo: python maintenance/enrich_live_catalogue.py
For release validation use --previous <last published catalogue.json>.
Artwork source is the existing website-derived theme/cards.json and theme/marquees/*.jpg.
Do not publish until adapter, package, canonical ROM output and APF verification has passed.
"""
import argparse, datetime as dt, hashlib, json, pathlib, shutil, subprocess, urllib.parse
P=pathlib.Path(__file__).resolve().parents[1]
ap=argparse.ArgumentParser();ap.add_argument('--previous',type=pathlib.Path);args=ap.parse_args()
p=P/'catalogue.json';cat=json.loads(p.read_text(encoding='utf8'));assert cat['schema']==1
meta=json.loads((P/'theme/cards.json').read_text(encoding='utf8'))
prior={} if not args.previous else {c['id']:c for c in json.loads(args.previous.read_text(encoding='utf8'))['cores']}
art=P/'theme/live-art';art.mkdir(exist_ok=True)
registry_path=P/'first-release-dates.json';first_dates=json.loads(registry_path.read_text(encoding='utf8')) if registry_path.exists() else {}
def hashfile(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def freeze(rel,h):
 src=P/rel;assert hashfile(src)==h,rel
 name=f'adapters/by-sha256/{h}/{src.name}';dst=P/name;dst.parent.mkdir(parents=True,exist_ok=True)
 if not dst.exists():shutil.copy2(src,dst)
 assert hashfile(dst)==h
 return name

for c in cat['cores']:
 old=prior.get(c['id'])
 # Preserve first public release permanently, even when a core ZIP/version changes.
 if c['id'] not in first_dates:
  prior_date=(old or {}).get('first_release_at') or c.get('first_release_at')
  if prior_date:first_dates[c['id']]={'first_release_at':prior_date,'source':'previous catalogue'}
  else:
   path=urllib.parse.unquote(c['url'].split('/',6)[6]);folder=path.split('/')[0]
   history=subprocess.check_output(['git','log','--format=%cI %H','--diff-filter=A','--',folder+'/*.zip'],cwd=P.parent,encoding='utf8').splitlines()
   if history:
    t,commit=history[-1].split();first_dates[c['id']]={'first_release_at':dt.datetime.fromisoformat(t).astimezone(dt.timezone.utc).isoformat(),'source':'public ZIP first added at commit '+commit}
   else:first_dates[c['id']]={'first_release_at':dt.datetime.now(dt.timezone.utc).isoformat(),'source':'initial release preparation'}
 c['first_release_at']=first_dates[c['id']]['first_release_at']
 assert old is None or old['version']!=c['version'] or old['games']==c['games'], c['id']+': changed ROM support needs a new core version.'
 assert c['id'] in meta,c['id']+': missing card artwork metadata'
 m=meta[c['id']];f=P/'theme'/m['marquee'];assert f.is_file() and f.suffix.lower()=='.jpg'
 sha=hashfile(f);dst=art/(sha+'.jpg')
 if not dst.exists():shutil.copy2(f,dst)
 assert hashfile(dst)==sha
 assert hashfile(P/c['adapter'])==c['adapter_sha256'],c['id']+': adapter missing or hash mismatch'
 c['adapter']=freeze(c['adapter'],c['adapter_sha256'])
 for e in c['extras']:e['path']=freeze(e['path'],e['sha256'])
 assert all(g.get('canonical_output','').endswith('.rom') and len(g['sha256'])==64 for g in c['games'])
 c.update(studio=m['studio'],description=m['description'],artwork_sha256=sha,artwork_size=f.stat().st_size,artwork_url='https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager/theme/live-art/'+sha+'.jpg')
registry_path.write_text(json.dumps(first_dates,indent=2)+'\n',encoding='utf8')
cat['generated_at']=dt.datetime.now(dt.timezone.utc).isoformat()
tmp=p.with_suffix('.tmp');tmp.write_text(json.dumps(cat,ensure_ascii=False,indent=2)+'\n',encoding='utf8');tmp.replace(p)
print('Prepared stable schema-1 catalogue:',len(cat['cores']),'cores;',sum(len(c['games']) for c in cat['cores']),'game sets. Commit catalogue, content-addressed art, adapters and source together.')
