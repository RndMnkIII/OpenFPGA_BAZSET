from pathlib import Path
import shutil,re,hashlib,json
b=Path.cwd().parent
a=b/'P002'; p=b/'P003'
assert not p.exists()
p.mkdir()
for n in ('apf','core','docs','reference','rtl','tools','metadata'):
 shutil.copytree(a/n,p/n)
shutil.copytree(a/'verification',p/'verification',ignore=shutil.ignore_patterns('map_once','P002_MAP_SOURCE_LOCK.json','p002_map_admission_initial.json'))
for n in ('LICENSE','ap_core.qpf','ap_core.qsf','microrom.mem','nanorom.mem'):
 shutil.copy2(a/n,p/n)
f=p/'ap_core.qsf';q=f.read_text(encoding='utf-8')
original=q
replacements={
 'TIMING_ANALYZER_MULTICORNER_ANALYSIS ON':'TIMEQUEST_MULTICORNER_ANALYSIS ON',
 'LAST_QUARTUS_VERSION "18.1.1 Lite Edition"':'LAST_QUARTUS_VERSION "17.0.2 Lite Edition"',
 'OPTIMIZATION_MODE "HIGH PERFORMANCE EFFORT"':'OPTIMIZATION_MODE "BALANCED"',
 'FITTER_EFFORT "AUTO FIT"':'FITTER_EFFORT "STANDARD FIT"',
 'PHYSICAL_SYNTHESIS_ASYNCHRONOUS_SIGNAL_PIPELINING ON':'PHYSICAL_SYNTHESIS_ASYNCHRONOUS_SIGNAL_PIPELINING OFF',
 'PHYSICAL_SYNTHESIS_REGISTER_RETIMING ON':'PHYSICAL_SYNTHESIS_REGISTER_RETIMING OFF'
}
for k,v in replacements.items():
 assert q.count(k)==1,k
 q=q.replace(k,v)
q='\n'.join(x for x in q.splitlines() if not re.match(r'\s*set_global_assignment -name (PARTITION_COLOR|PARTITION_FITTER_PRESERVATION_LEVEL|PARTITION_NETLIST_TYPE|SEARCH_PATH)\b|\s*set_instance_assignment -name PARTITION_HIERARCHY\b',x))+'\n'
pins=lambda s:sorted(x for x in s.splitlines() if x.strip().startswith('set_location_assignment '))
assert pins(original)==pins(q) and len(pins(q))==224
assert sorted(x for x in original.splitlines() if x.startswith('set_global_assignment -name SYSTEMVERILOG_FILE '))==sorted(x for x in q.splitlines() if x.startswith('set_global_assignment -name SYSTEMVERILOG_FILE '))
f.write_text(q,encoding='utf-8')
lock_tool=(p/'tools/lock_p002_map.py').read_text().replace('P002_MAP_SOURCE_LOCK.json','P003_MAP_SOURCE_LOCK.json')
(p/'tools/lock_p003_map.py').write_text(lock_tool,encoding='utf-8')
hashfn=lambda path:hashlib.sha256(path.read_bytes()).hexdigest()
parent=json.loads((a/'verification/P002_MAP_SOURCE_LOCK.json').read_text())
changed=[]
for n,h in parent['files'].items():
 if hashfn(p/n)!=h:changed.append(n)
assert changed==['ap_core.qsf'],changed
note={'candidate':'P003','parent':'P002','parent_source_lock_sha256':hashfn(a/'verification/P002_MAP_SOURCE_LOCK.json'),'parent_map_receipt_sha256':hashfn(a/'verification/map_once/receipt.json'),'parent_failure':'Quartus 17 rejected TIMING_ANALYZER_MULTICORNER_ANALYSIS','changes':replacements,'removed_nonessential_partition_and_search_path_assignments':True,'pins_unchanged':224,'source_files_changed':changed,'new_map_attempt_limit':1,'fit_authorized':False}
(p/'verification/P003_QSF_17_COMPAT.json').write_text(json.dumps(note,indent=2)+'\n')
(p/'docs/P003_COMPATIBILITY.md').write_text('P003 is a settings-only sibling of P002. P002 original MAP failed before synthesis, exit 3: unsupported 18.1 TIMING_ANALYZER_MULTICORNER_ANALYSIS. Change to TIMEQUEST_MULTICORNER_ANALYSIS ON and other known Quartus 17 settings from owner-tested Seta P058; preserve original 224 pins and all RTL/SDC/microcode. Do not claim area before actual MAP.\n')
print('P003 settings-only sibling: 51 locked inputs compared, only ap_core.qsf changed; 224 pins identical')
