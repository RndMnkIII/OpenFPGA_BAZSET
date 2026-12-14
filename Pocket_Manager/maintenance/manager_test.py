import pathlib,json,subprocess,shutil,os,time
B=pathlib.Path(__file__).resolve().parent; W=B/'pocket_manager_work'; D=W/'manager'; SD=W/'test_sd'; OFF=W/'test_packages';OFF.mkdir(exist_ok=True);SD.mkdir(exist_ok=True)
cat=json.loads((D/'catalogue.json').read_text())
for c in cat['cores']:
    src=B/'audit_release_zips'/(c['id']+'.zip')
    if c['id']=='gorf':src=B/'audit_site_20261213/Gorf/Gorf_Pocket.zip'
    dst=OFF/(c['id']+'.zip')
    if not dst.exists():shutil.copy2(src,dst)
for p in (SD/'Saves/safety-test.sav',SD/'Cores/unrelated.core/keep.txt'):
    p.parent.mkdir(parents=True,exist_ok=True);p.write_text('DO NOT CHANGE')
rom=pathlib.Path(r'C:\Users\bazba\Desktop\MisterCores\Shared Resources\roms')
cmd=[str(D/'BAZSET_Pocket_Manager.exe'),'--sd',str(SD),'--roms',str(rom),'--offline',str(OFF),'--sandbox','1','--report',str(W/'install_test.log')]
print('START',len(cat['cores']),flush=True)
r=subprocess.run(cmd)
print('EXIT',r.returncode,'SAFETY',all(p.read_text()=='DO NOT CHANGE' for p in (SD/'Saves/safety-test.sav',SD/'Cores/unrelated.core/keep.txt')),flush=True)
