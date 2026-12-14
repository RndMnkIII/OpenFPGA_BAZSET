import pathlib,json,shutil,hashlib,subprocess,os,datetime,uuid,zipfile
B=pathlib.Path(__file__).resolve().parents[2];P=B/'BAZSET_Pocket_Manager_Source';W=B/'pocket_manager_work';exe=P/'BAZSET_Pocket_Manager.exe';cat=json.loads((P/'catalogue.json').read_text(encoding='utf8'))
S=W/'naming_migration_sd';T=W/('v03_qualification_'+uuid.uuid4().hex[:8]);T.mkdir();data=T/'manager-data';data.mkdir()
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def run(label,sd,args,code=0,isolated=False):
 rep=T/(label+'.log');cmd=[str(exe),'--sd',str(sd),'--roms','','--sandbox','1','--report',str(rep)]
 if isolated:cmd+=['--test-data',str(data)]
 pr=subprocess.run(cmd+args,timeout=240);out=rep.read_text(encoding='utf8');print(label,pr.returncode,'\n'+'\n'.join(out.splitlines()[-3:]),flush=True);assert pr.returncode==code,(label,out[-3000:]);return out
# full canonical naming and APF verification; no writes
out=run('all_verify',S,['--verify','1']);assert '262 verified games, 0 skipped/unverified games, 0 errors' in out
a=next(c for c in cat['cores'] if c['id']=='asuka_and_asuka')
for c in cat['cores']:
 for g in c['games']:assert sha(S/g['canonical_output'])==g['sha256']
 for f in c['files']:assert sha(S/f['path'])==f.get('named_sha256',f['sha256'])
# Art repair: actual corrupt test files only. Restore verified bytes automatically.
arts=[f for f in a['files'] if f['path'].startswith('Platforms/_images/') or f['path'].endswith('/icon.bin')];assert len(arts)==2
for f in arts:(S/f['path']).write_bytes(b'CORRUPTED TEST ARTWORK')
out=run('art_offline_repair',S,['--art','1','--art-offline','1']);assert '62 images/icons checked, 2 updated, 0 errors' in out
for f in arts:assert sha(S/f['path'])==f['sha256']
out=run('art_online_check',S,['--check-art','1']);assert '62 images/icons checked, 0 updated, 0 errors' in out
# Fresh local package install: completely isolated cache, no network.
fresh=T/'fresh_sd';fresh.mkdir();rom=pathlib.Path.home()/'Desktop/MisterCores/Shared Resources/roms';assert rom.is_dir()
out=run('offline_local_install',fresh,['--core',a['id'],'--offline',str(W/'test_packages'),'--roms',str(rom)],isolated=True)
assert 'Using verified local release ZIP' in out and '5 verified games, 0 skipped/unverified games, 0 errors' in out
for g in a['games']:assert sha(fresh/g['canonical_output'])==g['sha256']
# Safe installed removal: create unrelated core, saves, per-platform assets and third-party sentinel.
for rel in ['Cores/otherdev.core/keep.txt','Saves/asuka/keep.sav','Memories/asuka/keep.sav','Assets/asuka/otherdev.core/keep.json']:
 f=fresh/rel;f.parent.mkdir(parents=True,exist_ok=True);f.write_bytes(b'KEEP')
before={f.relative_to(fresh).as_posix():sha(f) for f in fresh.rglob('*') if f.is_file()}
out=run('remove_asuka',fresh,['--core',a['id'],'--remove','1'],isolated=True)
after={f.relative_to(fresh).as_posix():sha(f) for f in fresh.rglob('*') if f.is_file()}
owned={k:v for k,v in before.items() if k.startswith('Cores/'+a['core_ids'][0]+'/')}
assert owned and after=={k:v for k,v in before.items() if k not in owned}
backups=list((data/'removed-cores').glob('*/'+a['id']));assert len(backups)==1
assert all(sha(backups[0]/k)==v for k,v in owned.items())
assert not (fresh/'Cores'/a['core_ids'][0]).exists()
out=run('removed_status',fresh,['--installed-versions','1','--core',a['id']],isolated=True);assert 'Not installed' in out
out=run('offline_reinstall',fresh,['--core',a['id'],'--force-offline','1','--roms',str(rom)],isolated=True);assert '5 verified games, 0 skipped/unverified games, 0 errors' in out
assert all(sha(fresh/k)==v for k,v in before.items())
# Check old/current/newer version recognition on a minimal independent SD fixture
versions=T/'versions_sd';versions.mkdir()
for id,version in [('asuka_and_asuka','1.0.2'),('gorf','9.0.0'),('blood_warrior',None)]:
 c=next(c for c in cat['cores'] if c['id']==id);f=versions/'Cores'/c['core_ids'][0]/'core.json';f.parent.mkdir(parents=True);j=json.loads((S/'Cores'/c['core_ids'][0]/'core.json').read_text(encoding='utf-8-sig'));j['core']['metadata']['version']=version or c['version'];f.write_text(json.dumps(j),encoding='utf8')
out=run('versions',versions,['--installed-versions','1','--core','asuka_and_asuka,gorf,blood_warrior'],isolated=True)
assert 'asuka_and_asuka | 1.0.2 | Update available' in out and 'gorf | 9.0.0 | Installed - newer' in out and 'Installed - current' in out
# Cache fallback and forward-compatible additional manifest fields
cached=dict(cat);cached['generated_at']=(datetime.datetime.now(datetime.timezone.utc)+datetime.timedelta(hours=1)).isoformat();cached['future_field']='ignored';(data/'catalogue.json').write_text(json.dumps(cached),encoding='utf8')
out=run('cached_catalogue',fresh,['--cached-catalogue','1'],isolated=True);assert cached['generated_at'] in out
(data/'catalogue.json').write_text('invalid JSON',encoding='utf8')
out=run('invalid_cache_fallback',fresh,['--cached-catalogue','1'],isolated=True);assert cat['generated_at'] in out
# Verify that every shipped art URL is content-addressed and ready for future clients.
for c in cat['cores']:
 h=c['artwork_sha256'];assert c['artwork_url'].endswith('/'+h+'.jpg') and sha(P/'theme/live-art'/(h+'.jpg'))==h and sha(P/'theme/marquees'/(c['id']+'.jpg'))==h
print('PASS: 262 games, 926 APF assets; 62 artwork checks & repairs; local offline install, backed-up removal and reinstall; version detection and cache fallback; 31 content-addressed marquees.',flush=True)
print('TEST_OUTPUT='+str(T),flush=True)


