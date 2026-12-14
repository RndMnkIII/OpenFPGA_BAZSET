import pathlib,json,hashlib,shutil
B=pathlib.Path(__file__).resolve().parent;W=B/'pocket_manager_work';D=W/'manager'; SD=W/'test_sd'
p=D/'catalogue.json';c=json.loads(p.read_text())
for core in c['cores']:
    core['adapter_sha256']=hashlib.sha256((D/core['adapter']).read_bytes()).hexdigest()
    for g in core['games']:
        f=SD/g['output']
        if not g['sha256'] and f.is_file():
            g['sha256']=hashlib.sha256(f.read_bytes()).hexdigest();g['size']=f.stat().st_size
        if core['id']=='bonze_adventure' and 'Jigoku' in g['title']:
            f=W/'direct_test'/g['output']
            assert f.exists() and hashlib.sha256(f.read_bytes()).hexdigest()==g['sha256']
            # Actual test of adapter passed; full install run will check again.
p.write_text(json.dumps(c,indent=2),encoding='utf-8')
print('cores',len(c['cores']),'games',sum(len(x['games']) for x in c['cores']),'pinned hashes',sum(bool(g['sha256']) for x in c['cores'] for g in x['games']))
