import pathlib,subprocess,json,hashlib,sys
B=pathlib.Path(__file__).resolve().parent;W=B/'pocket_manager_work';D=W/'manager';SD=W/'test_sd';ROMS=pathlib.Path(r'C:\Users\bazba\Desktop\MisterCores\Shared Resources\roms')
exe=D/'PocketManager_next.exe'
def run(label,extra):
    p=W/(label+'.log')
    cmd=[str(exe),'--sd',str(SD),'--roms',str(ROMS),'--sandbox','1','--report',str(p)]+extra
    r=subprocess.run(cmd);print(label,'exit',r.returncode,flush=True);print(p.read_text(encoding='utf-8').splitlines()[-1],flush=True)
    return r.returncode
assert run('online_update_test',[])==0
assert run('verify_test',['--verify','1'])==0
assert run('idempotence_test',[])==0
cat=json.loads((D/'catalogue.json').read_text())
for core in cat['cores']:
    for f in core['files']+core['games']:
        p=SD/f.get('path',f.get('output'))
        assert p.exists() and hashlib.sha256(p.read_bytes()).hexdigest()==f['sha256'],str(p)
# Repair only one selected core, preserving unrelated and save sentinel.
f=next(x for x in cat['cores'] if x['id']=='asuka_and_asuka')['files'][0];p=SD/f['path'];p.write_bytes(b'REPAIR TEST')
assert run('repair_test',['--core','asuka_and_asuka'])==0
assert hashlib.sha256(p.read_bytes()).hexdigest()==f['sha256']
assert (SD/'Saves/safety-test.sav').read_text()=='DO NOT CHANGE'
assert (SD/'Cores/unrelated.core/keep.txt').read_text()=='DO NOT CHANGE'
print('PASS: all 262 ROMs exact SHA-256, all package entries verified, safety and repair passed.',flush=True)
