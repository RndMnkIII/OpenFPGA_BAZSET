from pathlib import Path
import re
b=Path.home()/'Desktop/MisterCores/BAZSET'
a=(b/'EXPRO02_Pocket/P002/ap_core.qsf').read_text(encoding='utf-8-sig')
s=(b/'Seta_68K_Pocket/P058_BOOT_CANDIDATE_PRIVATE_DO_NOT_PUBLISH/framework/ap_core.qsf').read_text(encoding='utf-8-sig')
def kv(t):
 d={}
 for k,v in re.findall(r'^\s*set_global_assignment\s+-name\s+(\w+)\s+(.+)$',t,re.M):
  if not k.endswith('_FILE'):d.setdefault(k,set()).add(v.strip())
 return d
A,S=kv(a),kv(s)
for k in sorted(A):
 if A[k]!=S.get(k):print(k,'P002',A[k],'SETAP058',S.get(k))
def pp(t):
 return {k:v for v,k in re.findall(r'^\s*set_location_assignment\s+(\S+)\s+-to\s+(\S+)',t,re.M)}
x,y=pp(a),pp(s)
print('pins',len(x),len(y),'diff',[(k,x.get(k),y.get(k)) for k in x.keys()|y.keys() if x.get(k)!=y.get(k)][:20])
def inst(t):
 return set(re.findall(r'^\s*set_instance_assignment\s+-name\s+(\w+)',t,re.M))
print('instance names only P002:',inst(a)-inst(s),'only Seta:',inst(s)-inst(a))
