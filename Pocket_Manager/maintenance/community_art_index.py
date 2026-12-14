import json,pathlib,subprocess,urllib.request,concurrent.futures,hashlib
P=pathlib.Path(__file__).resolve().parents[1]
packs=[('dyreschlock/pocket-platform-images','Dyreschlock'),('Shissa43/Analogue-Pocket-Platform-Art','Shissa43'),('terminator2k2/Analogue-Pocket-Core-Art','Terminator2k2'),('syltendo/pocket-platform-images','Syltendo'),('Skyyblaze/Hyperdimension-Pocket-Core-Art','Skyyblaze')]
names={}; art={}
def fetch(url):
 req=urllib.request.Request(url,headers={'User-Agent':'BAZSET-Pocket-Manager'});return urllib.request.urlopen(req,timeout=20).read()
jobs=[]
for repo,label in packs:
 ref=subprocess.check_output(['gh','api','repos/'+repo+'/commits/HEAD','--jq','.sha'],text=True).strip(); t=json.loads(subprocess.check_output(['gh','api','repos/'+repo+'/git/trees/'+ref+'?recursive=1'],encoding='utf8')); assert not t.get('truncated')
 print(repo,ref,flush=True)
 for e in t['tree']:
  path=e['path']; seg=path.split('/'); ident=pathlib.PurePosixPath(path).stem.lower()
  if e.get('size')==171930 and len(seg)>=3 and seg[-3:-1]==['Platforms','_images'] and path.endswith('.bin'):
   variant='/'.join(seg[:-3]) or 'Original collection'
   art.setdefault(ident,[]).append({'label':label+' | '+variant,'repo':repo,'ref':ref,'path':path,'sha':e['sha']})
  if repo.startswith('dyreschlock/') and len(seg)==3 and seg[0] in ('arcade','home') and seg[1]=='Platforms' and path.endswith('.json'):
   jobs.append((ident,repo,ref,path,e['sha']))
def name(job):
 ident,repo,ref,path,sha=job
 try:
  b=fetch('https://raw.githubusercontent.com/'+repo+'/'+ref+'/'+path)
  assert hashlib.sha1(('blob %d\0'%len(b)).encode()+b).hexdigest()==sha
  n=json.loads(b)['platform']['name']; return ident,n
 except Exception as e: print('FAILED',ident,str(e),flush=True);return ident,None
with concurrent.futures.ThreadPoolExecutor(max_workers=12) as ex:
 for ident,n in ex.map(name,jobs):
  if n:names[ident]=n
  else: raise RuntimeError('Incomplete name catalogue: '+ident)
# Developer-confirmed names not yet represented by the art collection.
# https://github.com/mattpannella/pupdate/issues/421 (Surprise Attack, licensed/developer-only)
# https://github.com/mmmax4/openFPGA-MooBucky (developer description)
names.update({'jtsuratk':'Surprise Attack','moobucky':"Moo Mesa / Bucky O'Hare"})
assert names.get('jtbubl')=='Bubble Bobble',names.get('jtbubl')
assert len(art['jtbubl'])>=3
(P/'theme/community-platform-art.json').write_text(json.dumps({'names':names,'art':art},ensure_ascii=False,separators=(',',':'))+'\n',encoding='utf8')
print('Names',len(names),'Art platforms',len(art),'Variants',sum(map(len,art.values())),flush=True)
