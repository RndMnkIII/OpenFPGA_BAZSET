from pathlib import Path
import shutil,json,hashlib
b=Path.cwd().parent
a=b/'P004';p=b/'P005'
assert not p.exists();p.mkdir()
for n in ('apf','core','docs','reference','rtl','tools','metadata'):
 shutil.copytree(a/n,p/n)
# Verification/reference only; keep prior vendor attempts in P004, not P005.
shutil.copytree(a/'verification',p/'verification',ignore=shutil.ignore_patterns('map_once','map_admission_transient1','P004_MAP_SOURCE_LOCK.json','real_boot*','tb_sprite_line*'))
for n in ('LICENSE','ap_core.qpf','ap_core.qsf','microrom.mem','nanorom.mem'):
 shutil.copy2(a/n,p/n)
sha=lambda path:hashlib.sha256(path.read_bytes()).hexdigest()
candidate=a/'verification/PSRAM_QUARTUS17_CANDIDATE.sv'
assert sha(candidate)=='ac801315cd15787d30ad541e975aa4e26856f8bc75adf63c0653fcd179a214f3'
shutil.copy2(candidate,p/'rtl/expro02_pocket_psram_phy.sv')
old=json.loads((a/'verification/P004_MAP_SOURCE_LOCK.json').read_text())
diff=[n for n,h in old['files'].items() if sha(p/n)!=h]
assert diff==['rtl/expro02_pocket_psram_phy.sv'],diff
f=p/'tools/lock_p005_map.py'
f.write_text((p/'tools/lock_p004_map.py').read_text().replace('P004_MAP_SOURCE_LOCK.json','P005_MAP_SOURCE_LOCK.json'),encoding='utf-8')
note={'candidate':'P005','parent':'P004','parent_lock_sha256':sha(a/'verification/P004_MAP_SOURCE_LOCK.json'),'parent_failure':'Quartus17 error 10818/10822 rsp outside canonical async reset','one_changed_file':diff,'new_phy_sha256':sha(candidate),'fit_authorized':False}
(p/'verification/P005_ASYNC_RESET_SYNTAX_FIX.json').write_text(json.dumps(note,indent=2)+'\n')
print('P005 created; one RTL file changes, all other 51 original inputs unchanged')
