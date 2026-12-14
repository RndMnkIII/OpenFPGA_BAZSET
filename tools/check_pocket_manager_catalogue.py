#!/usr/bin/env python3
"""Fail the existing catalogue CI check if Pocket Manager is stale or unsafe.
No ROM downloads, no conversion, no network. Update verified manifest/adapter metadata
rather than guessing ROM layouts or creating untested game recipes.
"""
from pathlib import Path
from urllib.parse import urlsplit, unquote
import hashlib, json, re, sys, zipfile, os, subprocess
ROOT=Path(__file__).resolve().parents[1]
P=ROOT/'Pocket_Manager'
def sha(p):
 h=hashlib.sha256()
 with p.open('rb') as f:
  for b in iter(lambda:f.read(1024*1024),b''):h.update(b)
 return h.hexdigest()
def validate():
 c=json.loads((P/'catalogue.json').read_text(encoding='utf8'))
 errors=[]; seen=set(); preview_seen=set()
 tracked=set(subprocess.check_output(['git','-C',str(ROOT),'ls-files','-z']).decode('utf8').split('\0'))
 def check(ok,msg):
  if not ok:errors.append(msg)
 def safe(root,rel):
  path=(root/rel).resolve()
  if not path.is_relative_to(root.resolve()):raise ValueError('Unsafe path '+rel)
  return path
 check(c.get('schema')==1,'Unexpected catalogue schema')
 t=(ROOT/'docs/index.html').read_text(encoding='utf8')
 released=set(re.findall(r'<article class="game-card"[^>]*id="([^"]+)"[^>]*data-status="Released"',t))
 check(len(released)>0,'Could not identify website released cards')
 previews=c.get('previews',[])
 for k in c.get('cores',[])+previews:
  cid=k['id'];check(cid not in seen and cid not in preview_seen,cid+': duplicate core')
  if k in previews:
   preview_seen.add(cid);check(bool(k.get('preview_status')) and bool(k.get('known_issues')) and cid not in released,cid+': invalid preview classification')
  else:
   seen.add(cid);check(not k.get('preview_status'),cid+': released core classified as preview')
  for core in k['core_ids']:
   icon=next((f for f in k['files'] if f['path']=='Cores/'+core+'/icon.bin'),None)
   check(icon is not None and icon.get('size')==2592 and icon.get('sha256')=='a44007aa5cd5fd9657830b2ec7f63812278f4e40d3fef0134d2699bf60062873',cid+': missing or incorrect standard BAZSET menu icon (Golden Rule 66)')
  try:
   u=urlsplit(k['url']);m=re.fullmatch(r'/bazset/OpenFPGA_BAZSET/([a-fA-F0-9]{40})/(.*\.zip)',unquote(u.path))
   check(u.scheme=='https' and u.netloc=='raw.githubusercontent.com' and m is not None,cid+': ZIP must be pinned to an official immutable commit')
   if not m:continue
   zpath=safe(ROOT,m[2])
   # Local sparse worktrees may use verified copies of omitted tracked ZIPs.
   # The git blob identity must agree with the index; CI uses full checkout.
   cache=os.environ.get('BAZSET_MANAGER_PACKAGE_CACHE')
   if not zpath.exists() and cache:
    candidate=Path(cache)/(cid+'.zip')
    if candidate.exists():
     idx=subprocess.check_output(['git','-C',str(ROOT),'ls-files','-s','--',m[2]],text=True).split()
     blob=subprocess.check_output(['git','hash-object',str(candidate)],text=True).strip()
     if len(idx)>1 and idx[1]==blob:zpath=candidate
   check(zpath.exists(),cid+': package missing from repository')
   if zpath.exists():
    check(zpath.stat().st_size==k['package_size'] and sha(zpath)==k['package_sha256'],cid+': release ZIP changed; requalify and refresh manager catalogue')
    with zipfile.ZipFile(zpath) as z:
     for core in k['core_ids']:
      md=json.loads(z.read('Cores/'+core+'/core.json').decode('utf-8-sig'))
      actual=md['core']['metadata']['version']
      check(str(actual)==str(k['version']),cid+': installed core metadata version differs: '+str(actual))
     for f in k['files']:
      try:
       entry=z.getinfo(f['path'])
       check(entry.file_size==f['size'] and hashlib.sha256(z.read(entry)).hexdigest()==f['sha256'],cid+': APF asset changed: '+f['path'])
      except KeyError:errors.append(cid+': APF file unavailable: '+f['path'])
   for dep in [{'path':k['adapter'],'sha256':k['adapter_sha256']}]+k['extras']:
    f=safe(P,dep['path']);check(f.exists() and sha(f)==dep['sha256'],cid+': missing or changed immutable adapter dependency: '+dep['path'])
    check(dep['path'].startswith('adapters/by-sha256/'+dep['sha256']+'/'),cid+': adapter dependency is not content-addressed')
    check('Pocket_Manager/'+dep['path'] in tracked,cid+': adapter dependency is not committed/tracked (check git ignore): '+dep['path'])
   h=k['artwork_sha256'];f=P/'theme/live-art'/(h+'.jpg')
   check(f.exists() and sha(f)==h and f.stat().st_size==k['artwork_size'],cid+': missing or altered artwork')
   check(k['artwork_url']=='https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager/theme/live-art/'+h+'.jpg',cid+': wrong art endpoint')
   check('Pocket_Manager/theme/live-art/'+h+'.jpg' in tracked,cid+': art is not committed/tracked')
   check(bool(k['games']),cid+': no verified games')
   for g in k['games']:
    check(g['canonical_output'].endswith('.rom') and bool(re.fullmatch(r'[0-9a-f]{64}',g['sha256'])) and g['size']>0,cid+': invalid verified ROM recipe')
  except Exception as ex:errors.append(cid+': '+str(ex))
 check(seen==released,'Released coverage mismatch: missing '+str(sorted(released-seen))+'; unexpected '+str(sorted(seen-released)))
 mp=P/'manager-release.json'
 if mp.exists():
  m=json.loads(mp.read_text(encoding='utf8'));v=m['version']
  check(bool(re.fullmatch(r'\d+\.\d+\.\d+',v)),'Invalid manager version')
  check(m['url']=='https://github.com/bazset/OpenFPGA_BAZSET/releases/download/pocket-manager-v'+v+'/BAZSET_Pocket_Manager.zip','Wrong manager release asset URL')
  check(bool(re.fullmatch(r'[0-9a-f]{64}',m['sha256'])) and m['size']>0,'Invalid manager release integrity metadata')
  check('AssemblyVersion("'+v+'.0")' in (P/'AssemblyInfo.cs').read_text(encoding='utf8'),'Public app version differs from committed source')
 print('Pocket Manager:',len(seen),'released packages;',sum(len(k['games']) for k in c['cores']),'game sets;',len(preview_seen),'opt-in previews;',len(errors),'consistency errors')
 for e in errors:print('ERROR:',e)
 return bool(errors)
if __name__=='__main__':sys.exit(validate())
