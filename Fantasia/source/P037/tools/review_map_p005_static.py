from pathlib import Path
from collections import defaultdict,Counter
import hashlib,json,re,sys
p=Path.cwd()
v=p/'verification'
expected='77120f5e3b355e1d47562f463903318349fb3dda7dee81d7ccfdfd150a6d3e12'
def sha(x):return hashlib.sha256(x.read_bytes()).hexdigest()
def read(x):return x.read_text(encoding='utf-8-sig',errors='replace')
def strip(t):return re.sub(r'//[^\n]*|/\*.*?\*/','',t,flags=re.S)
lf=v/'P005_MAP_SOURCE_LOCK.json'; lock=json.loads(read(lf)); assert sha(lf)==expected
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
# P004 retains reference pin placement; same IO assignment lines and no conflicting duplicate pin routes.
def standard_rows(q):return sorted(re.findall(r'^set_instance_assignment\s+-name\s+IO_STANDARD[^\n]+',q,re.M))
if sorted(loc)!=sorted(ref):failures.append('physical pin placement differs from reference QSF')
if standard_rows(qsf)!=standard_rows(reference):failures.append('IO standard assignment differs from reference QSF')
if missing:failures.append('top pins with no location: '+str(missing))
if extra:failures.append('QSF location targets absent top ports: '+str(extra))
if dupbit or duppin or io_conflict:failures.append('duplicate pins or conflicting standards')
if missingio:failures.append('missing explicit IO_STANDARD '+str(missingio))
# Only locked intended hierarchy sources. Vendor altera_pll/altddio/altsyncram resolved by installed Quartus; no fake PLL source.
user_files=sorted(f for f in deps if Path(f).suffix in ['.sv','.v'])
result={'source_sha256':sha(lf),'lock_verified':len(locked),'static_dependency_count':len(deps),'user_hdl_files':len(user_files),
 'dependencies':sorted(deps),'unused_locked_files':sorted(locked-deps),'missing_dependencies_or_errors':failures,
 'apf_pin_bits':len(bits),'pin_assignment_count':len(loc),'unique_pin_names':len(bypin),'missing_pin_locations':missing,'extra_pin_targets':extra,
 'duplicate_target_locations':dupbit,'duplicate_package_pins':duppin,'no_explicit_io_standard':missingio,'io_standard_conflicts':io_conflict,
 'same_reference_pin_placement':sorted(loc)==sorted(ref),'same_reference_io_standards':standard_rows(qsf)==standard_rows(reference),
 'interface_groups':dict(Counter(x.split('_',1)[0] for x in bits)),'static_pass':not failures,'fit_verified':False,'timing_verified':False}
(v/'postmap_p005_static_audit.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps({k:v for k,v in result.items() if k not in ['dependencies','interface_groups']},indent=2))
sys.exit(0 if not failures else 1)
