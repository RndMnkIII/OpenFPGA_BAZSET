#!/usr/bin/env python3
"""Golden Rule 68 gate: every instance JSON in a Pocket ZIP has a same-named .mra beside it.
Usage: verify_mra_beside_json.py <zip> [...]   Exit 1 on any unpaired JSON not listed in mra/README.md as unsupported."""
import sys,re,zipfile,json,os
bad=0
for z in sys.argv[1:]:
    zf=zipfile.ZipFile(z); n=set(zf.namelist())
    readme=zf.read('mra/README.md').decode('utf-8','replace').lower() if 'mra/README.md' in n else ''
    js=[x for x in n if re.match(r'Assets/[^/]+/(?!common/)[^/]+/[^/]+\.json$',x)]
    miss=sorted(j for j in js if j[:-5]+'.mra' not in n)
    def stems(j):
        d=json.loads(zf.read(j))['instance'].get('data_slots',[])
        return [os.path.splitext(os.path.basename(x['filename']))[0].lower() for x in d if x.get('filename')]
    undocumented=[j for j in miss if not any(s and s in readme for s in stems(j))]
    for m in miss: print(f'{z}: no MRA beside {m}'+('' if m not in undocumented else '  <-- NOT documented'))
    if undocumented: bad=1
    print(f'{z}: {len(js)} instance JSON, {len(js)-len(miss)} paired')
sys.exit(bad)
