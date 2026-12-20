from pathlib import Path
from collections import defaultdict,Counter
import argparse,hashlib,json,re,sys
parser=argparse.ArgumentParser(description='Read-only locked P006 dependency/pin/interface audit')
parser.add_argument('--project-dir',type=Path,default=Path.cwd())
parser.add_argument('--candidate',default='P006')
parser.add_argument('--source-sha256',required=True)
parser.add_argument('--comparator-file',type=Path)
parser.add_argument('--comparator-sha256')
a=parser.parse_args();p=a.project_dir.resolve();v=p/'verification';expected=a.source_sha256
def sha(x):return hashlib.sha256(x.read_bytes()).hexdigest()
def read(x):return x.read_text(encoding='utf-8-sig',errors='replace')
def strip(t):return re.sub(r'//[^\n]*|/\*.*?\*/','',t,flags=re.S)
lf=v/(a.candidate+'_MAP_SOURCE_LOCK.json'); lock=json.loads(read(lf)); assert sha(lf)==expected
assert all(sha(p/f)==h for f,h in lock['files'].items())
locked=set(lock['files'])
qsf=read(p/'ap_core.qsf'); reference=read(p/'reference/APF_QIX_P036/ap_core.qsf.REFERENCE_ONLY')
# Explicit source list and recursively expanded QIP, including all paths from Tcl [file join $::quartus(qip_path) "..."].
deps=set(); files_to_check=[]; failures=[]
def add(f):
 f=Path(f).as_posix()
 if f in deps:return
 deps.add(f)
 if f not in locked or not (p/f).is_file():
  failures.append('missing or unlocked dependency: '+f)
  return
 if f.endswith('.qip'):
  for line in read(p/f).splitlines():
   if line.startswith('set_global_assignment') and re.search(r'-name\s+\w+_FILE\b',line):
    m=re.search(r'\[file join \$::quartus\(qip_path\) "(.*?)"\]',line)
    if not m: failures.append('unhandled QIP dependency: '+line); continue
    add(Path(f).parent/m[1])
 elif f.endswith(('.sv','.v','.sdc','.candidate')):files_to_check.append(f)
for line in qsf.splitlines():
 if line.startswith('set_global_assignment') and re.search(r'-name\s+\w+_FILE\s+',line):
  m=re.search(r'-name\s+(\w+_FILE)\s+(".*?"|\S+)',line)
  if m and m[1]!='GENERATE_RBF_FILE':add(m[2].strip('"'))
# Dynamic SDC source activation deliberately guarded and absent.
add('ap_core.qsf'); add('ap_core.qpf')
for f in files_to_check:
 t=strip(read(p/f))
 if f.endswith(('.sdc','.candidate')):
  for m in re.finditer(r'^\s*(source|read_sdc)\s+"?([^"\s]+)"?',t,re.M):
   ff=m[2]
   if ff=='verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl':
    if (p/ff).exists():failures.append('post-MAP mapped SDC file unexpectedly present')
   else:add(ff)
 else:
  for m in re.finditer(r'(?:\$readmem[bh]\s*\(\s*|init_file\s*=\s*)"(.*?)"',t):
   ff=m[1]
   if ff.lower() not in ['unused','none','uninitialized']:
    add(Path(ff.removeprefix('./')))
  for m in re.finditer(r'`include\s+"([^"]+)"',t):
   a=Path(f).parent/m[1]
   if (p/a).exists():add(a)
   elif (p/m[1]).exists():add(m[1])
   else:failures.append('include unresolved '+f+': '+m[1])
# parse external APF port ranges and expand to unique pin bit names
top=strip(read(p/'apf/apf_top.v'))
header=top.split('module apf_top (',1)[1].split(');',1)[0]
bits={}
for decl in header.split(','):
 m=re.fullmatch(r'\s*(input|output|inout)\s+(?:wire\s+)?(?:\[\s*(\d+)\s*:\s*(\d+)\s*\]\s*)?(\w+)\s*',decl)
 if not m:failures.append('unparsed APF port '+decl.strip());continue
 d,h,l,n=m.groups()
 if h is None:bits[n]=d
 else:
  for i in range(min(int(h),int(l)),max(int(h),int(l))+1):bits[f'{n}[{i}]']=d
def locations(q):
 return [(m[2].strip('"'),m[1]) for m in re.finditer(r'^set_location_assignment\s+(\S+)\s+-to\s+("[^"]+"|\S+)\s*$',q,re.M)]
loc=locations(qsf); ref=locations(reference)
bybit=defaultdict(list); bypin=defaultdict(list)
for bit,pin in loc:bybit[bit].append(pin);bypin[pin].append(bit)
missing=sorted(set(bits)-set(bybit)); extra=sorted(set(bybit)-set(bits))
dupbit={x:v for x,v in bybit.items() if len(v)>1}
duppin={x:v for x,v in bypin.items() if len(set(v))>1}
io=defaultdict(list)
for m in re.finditer(r'^set_instance_assignment\s+-name\s+IO_STANDARD\s+("[^"]+"|\S+)\s+-to\s+("[^"]+"|\S+)',qsf,re.M):io[m[2].strip('"')].append(m[1].strip('"'))
def covered(bit,mapping):return bit in mapping or bit.split('[')[0] in mapping
missingio=sorted(b for b in bits if not covered(b,io))
io_conflict={b:x for b,x in io.items() if len(set(x))>1}
# Preserve reference pin placement; same IO assignment lines and no conflicting duplicate pin routes.
def standard_rows(q):return sorted(re.findall(r'^set_instance_assignment\s+-name\s+IO_STANDARD[^\n]+',q,re.M))
if sorted(loc)!=sorted(ref):failures.append('physical pin placement differs from reference QSF')
if standard_rows(qsf)!=standard_rows(reference):failures.append('IO standard assignment differs from reference QSF')
if missing:failures.append('top pins with no location: '+str(missing))
if extra:failures.append('QSF location targets absent top ports: '+str(extra))
if dupbit or duppin or io_conflict:failures.append('duplicate pins or conflicting standards')
if missingio:failures.append('missing explicit IO_STANDARD '+str(missingio))
# Only locked intended hierarchy sources. Vendor altera_pll/altddio/altsyncram resolved by installed Quartus; no fake PLL source.
user_files=sorted(f for f in deps if Path(f).suffix in ['.sv','.v'])

# Exactly one history module pair, from the explicit pocket adaptation.
hist_src='rtl/baz_history_ddr_pocket.sv'
hist_ref='reference/B96/rtl/baz_history_ddr.sv'
if hist_src not in deps or hist_ref in deps:
 failures.append('wrong or duplicate history source: Pocket adaptation must replace original reference path')
module_files=defaultdict(list)
for f in user_files:
 for m in re.finditer(r'\bmodule\s+([\w$]+)\b',strip(read(p/f))):
  module_files[m[1]].append(f)
for name in ('baz_history_line_sparse','baz_history_arb'):
 if module_files[name]!=[hist_src]:failures.append('unexpected history module definition: '+name+str(module_files[name]))
history_hash=sha(p/hist_src)
history_ref_hash=sha(p/hist_ref)
if history_hash!='5b588dbc7f211e6f143ab496d362887d83b2751e70c991dcb495c354ab0fa3b2':failures.append('history Pocket adaptation differs from exact dual-DUT and combined sprite tested hash')
if history_ref_hash!='ce832a32318c41daa682d8189a58d1213ce3fa84e92672c653c46e26b00fe8f7':failures.append('archived B96 history file changed')
# Explicit vector declarations for each internal PSRAM chain. Widen physical
# PHY interface only -- external APF pins are separate, already audited.
def width_map(f):
 s=strip(read(p/f))
 out={}
 pat=r'\b(?:wire|logic|reg)\s*\[\s*(\d+)\s*:\s*(\d+)\s*\]\s*((?:(?!\b(?:input|output|inout|wire|logic|reg)\b)[^;()\n])+)'
 for m in re.finditer(pat,s):
  w=abs(int(m[1])-int(m[2]))+1
  for item in m[3].strip().rstrip(',').split(','):
   n=re.fullmatch(r'\s*(\w+)\s*',item)
   if n:out[n[1]]=w
 return out
widths={}
checks={
 'rtl/expro02_pocket_psram_history_bridge.sv':{'phy_count':8,'phy_burst_wdata':256},
 'rtl/expro02_pocket_psram_phy.sv':{'count':8,'burst_wdata':256,'cram_a':6,'cram_dq':16},
 'rtl/expro02_pocket_memory_fabric.sv':{'ps1_count':8,'ps1_burst_wdata':256},
 'rtl/expro02_pocket_board.sv':{'ps1_count':8,'ps1_burst_wdata':256},
 'core/core_top.sv':{'ps1_count':8,'ps1_burst_wdata':256},
}
for f,expect in checks.items():
 w=width_map(f); widths[f]={n:w.get(n) for n in expect}
 for n,b in expect.items():
  if w.get(n)!=b:failures.append(f+' '+n+' width '+str(w.get(n))+' expected '+str(b))
for f,n in [('rtl/expro02_pocket_bitmap_burst_bridge.sv','phy_count'),('rtl/expro02_pocket_memory_fabric.sv','ps0_count'),('rtl/expro02_pocket_board.sv','ps0_count'),('core/core_top.sv','ps0_count')]:
 widths.setdefault(f,{})[n]=width_map(f).get(n)
 if widths[f][n] not in (5,8):failures.append(f+' '+n+' expected 5-bit bitmap count or explicit 8-bit widened count')
toptext=strip(read(p/'core/core_top.sv'))
fabrictext=strip(read(p/'rtl/expro02_pocket_memory_fabric.sv'))
boardtext=strip(read(p/'rtl/expro02_pocket_board.sv'))
if not re.search(r'\.burst_wdata\s*\(\s*256\x27[dDhH]0+\s*\)',toptext):failures.append('PSRAM0 the unused burst input must have explicit 256-bit zero tie')
chain=[widths[f][n] for f,n in [('rtl/expro02_pocket_bitmap_burst_bridge.sv','phy_count'),('rtl/expro02_pocket_memory_fabric.sv','ps0_count'),('rtl/expro02_pocket_board.sv','ps0_count'),('core/core_top.sv','ps0_count')]]
explicit_extension_any=bool(re.search(r'\{\s*3\x27[bBdDhH]0+\s*,\s*(?:ps0_count|[\w]+count[\w]*)\s*\}',toptext+'\n'+fabrictext+'\n'+boardtext))
if chain!=[8,8,8,8] and not explicit_extension_any:
 failures.append('PSRAM0 5-bit count requires explicit zero-extension somewhere along 8-bit PHY ingress')
ram_intentions={}
patterns={
 hist_src:[r'logic\s*\[9:0\]\s+data\s*\[0:63\]',r'if\(lane_we\[g\]\)\s*data\[ram_waddr\]<=write_data',r'if\(ram_ren\)\s*lane_q\[g\]<=data\[ram_raddr\]'],
 'rtl/expro02_pocket_bitmap_burst_cache.sv':[r'logic\s*\[7:0\]\s+data_ram\s*\[0:511\]',r'if\(ram_write_mask\[lane\]\)\s*data_ram\[write_addr\]<=',r'read_q<=data_ram\[read_addr\]'],
 'rtl/expro02_pocket_apf.sv':[r'logic\s*\[31:0\]\s+table_words\[0:63\]',r'table_q\s*<=\s*table_words\[',r'if\(table_we\)\s*table_words\[offset\[7:2\]\]\s*<='],
}
for f,ps in patterns.items():
 t=strip(read(p/f));ram_intentions[f]=[bool(re.search(x,t)) for x in ps]
 if not all(ram_intentions[f]):failures.append('expected explicit inferable RAM structure not matched: '+f+' inspect source (pattern mismatch is not inference proof)')
comparator={'locked_sha256':lock.get('resource_comparator_sha256'),'profile_file_bound':False,'old_authorized_budget_gib':lock.get('provisional_budget_gib'),'host_reserve_gib':lock.get('host_reserve_gib'),'scope':'Comparator evidence only; no auto-rebudget and no authority for FIT or changed source.'}
if a.comparator_sha256 and a.comparator_sha256!=comparator['locked_sha256']:failures.append('comparator identity differs from locked identity')
if a.comparator_file:
 comparator.update({'profile_file_bound':True,'profile_file':str(a.comparator_file.resolve()),'profile_sha256':sha(a.comparator_file)})
 if comparator['profile_sha256']!=comparator['locked_sha256']:failures.append('comparator file digest differs from lock')
if lock.get('stage')!='MAP_ONLY' or lock.get('fit_authorized') or lock.get('assembly_authorized') or lock.get('hardware_verified'):
 failures.append('unexpected stage authorization')
if lock.get('host_reserve_gib')!=8:failures.append('8 GiB host reserve not retained')

result={'history_source_sha256':history_hash,'archived_b96_history_sha256':history_ref_hash,'history_module_sources':{name:module_files[name] for name in ('baz_history_line_sparse','baz_history_arb')},'psram_signal_widths':widths,'psram0_count_width_chain_bridge_fabric_board_top':chain,'psram0_explicit_zero_extension_present':explicit_extension_any,'RAM_inference_intention_patterns_not_vendor_proof':ram_intentions,'profile_comparator':comparator,'source_sha256':sha(lf),'lock_verified':len(locked),'static_dependency_count':len(deps),'user_hdl_files':len(user_files),
 'dependencies':sorted(deps),'unused_locked_files':sorted(locked-deps),'missing_dependencies_or_errors':failures,
 'apf_pin_bits':len(bits),'pin_assignment_count':len(loc),'unique_pin_names':len(bypin),'missing_pin_locations':missing,'extra_pin_targets':extra,
 'duplicate_target_locations':dupbit,'duplicate_package_pins':duppin,'no_explicit_io_standard':missingio,'io_standard_conflicts':io_conflict,
 'same_reference_pin_placement':sorted(loc)==sorted(ref),'same_reference_io_standards':standard_rows(qsf)==standard_rows(reference),
 'interface_groups':dict(Counter(x.split('_',1)[0] for x in bits)),'static_pass':not failures,'fit_verified':False,'timing_verified':False}
(v/('postmap_'+a.candidate.lower()+'_static_audit.json')).write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps({k:v for k,v in result.items() if k not in ['dependencies','interface_groups']},indent=2))
sys.exit(0 if not failures else 1)
