from pathlib import Path
import shutil,re,hashlib,json
b=Path.cwd().parent
a=b/'P003';p=b/'P004';assert not p.exists();p.mkdir()
for n in ('apf','core','docs','reference','rtl','tools','metadata'):
 shutil.copytree(a/n,p/n)
shutil.copytree(a/'verification',p/'verification',ignore=shutil.ignore_patterns('map_once','P003_MAP_SOURCE_LOCK.json','p003_map_admission_initial.json'))
for n in ('LICENSE','ap_core.qpf','ap_core.qsf','microrom.mem','nanorom.mem'):shutil.copy2(a/n,p/n)
shutil.copy2(p/'reference/B96/rtl/oki_diff_magnitude12.hex',p/'rtl/oki_diff_magnitude12.hex')
files=(p/'verification/physical_top_p002_files.f').read_text().splitlines()
files+=['apf/mf_datatable.v']
deps={}
for n in files:
 text=(p/n).read_text(encoding='utf-8-sig')
 for dep in re.findall(r'\$readmem[bh]\s*\(\s*"([^"]+)"|init_file\s*=\s*"([^"]+)"',text):
  raw=next(x for x in dep if x)
  f=p/raw
  assert f.is_file(),(n,raw)
  deps[f.relative_to(p).as_posix()]=hashlib.sha256(f.read_bytes()).hexdigest()
assert set(deps)=={'rtl/oki_diff_magnitude12.hex','microrom.mem','nanorom.mem','apf/build_id.mif'}
old=json.loads((a/'verification/P003_MAP_SOURCE_LOCK.json').read_text())
assert all(hashlib.sha256((p/n).read_bytes()).hexdigest()==h for n,h in old['files'].items())
f=p/'tools/lock_p004_map.py'
s=(p/'tools/lock_p003_map.py').read_text().replace('P003_MAP_SOURCE_LOCK.json','P004_MAP_SOURCE_LOCK.json')
s=s.replace("'microrom.mem','nanorom.mem','core/core_constraints.sdc'","'microrom.mem','nanorom.mem','rtl/oki_diff_magnitude12.hex','core/core_constraints.sdc'")
assert 'rtl/oki_diff_magnitude12.hex' in s
f.write_text(s,encoding='utf-8')
note={'candidate':'P004','parent':'P003','parent_lock_sha256':hashlib.sha256((a/'verification/P003_MAP_SOURCE_LOCK.json').read_bytes()).hexdigest(),'parent_failure':'missing build-relative rtl/oki_diff_magnitude12.hex (Quartus 10054)','all_original_inputs_byte_identical':True,'initialization_dependencies':deps,'added_exact_file':'rtl/oki_diff_magnitude12.hex','fit_authorized':False}
(p/'verification/P004_INITIALIZATION_DEPENDENCIES.json').write_text(json.dumps(note,indent=2)+'\n')
print('P004 all',len(old['files']),'prior inputs unchanged;',len(deps),'initialization references resolve exactly')
