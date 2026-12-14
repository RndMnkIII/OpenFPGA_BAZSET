import pathlib,subprocess,json,hashlib,shutil
B=pathlib.Path(__file__).resolve().parent;W=B/'pocket_manager_work';D=W/'manager';SD=W/'test_sd';ROM=r'C:\Users\bazba\Desktop\MisterCores\Shared Resources\roms'; EXE=D/'BAZSET_Pocket_Manager.exe'
def run(label,sd,rom,extra):
    path=W/(label+'.log');r=subprocess.run([str(EXE),'--sd',str(sd),'--roms',str(rom),'--sandbox','1','--report',str(path)]+extra)
    txt=path.read_text(encoding='utf-8');print(label,r.returncode,txt.splitlines()[-1],flush=True);return r.returncode,txt
r,t=run('final_verify_no_mame',SD,'',['--verify','1']);assert r==0 and '262 verified games, 0 skipped/unverified games, 0 errors' in t
missing=W/'test_missing_sd';missing.mkdir(exist_ok=True);empty=W/'empty_mame';empty.mkdir(exist_ok=True)
r,t=run('missing_rom_test',missing,empty,['--core','asuka_and_asuka']);assert r==0 and '0 verified games, 5 skipped/unverified games, 0 errors' in t
cat=json.loads((D/'catalogue.json').read_text());c=next(x for x in cat['cores'] if x['id']=='asuka_and_asuka');c['package_sha256']='0'*64
bad=W/'bad_catalogue.json';bad.write_text(json.dumps({'schema':1,'revision':'test','cores':[c]}))
r,t=run('bad_zip_test',missing,empty,['--catalog',str(bad),'--offline',str(W/'test_packages')]);assert r==1 and 'wrong SHA-256' in t
print('PASS: final binary verification without MAME, missing-ROM handling and rejection of mismatched ZIP.',flush=True)
