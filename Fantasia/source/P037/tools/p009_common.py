"""P009 source/approval lock guard, no vendor invocation."""
from pathlib import Path
import hashlib,json,re
ANCESTOR='80bda129f6deba869342d604eadf88899c157fbae31d20e9aa0c9f5e18910249'
MAP_RECEIPT='e52dee5d361d8121fbe38b28ddd2ce7bb84fe08fc4bf3599426bdb472d0a8b89'
ACTIVE_RECEIPT='250b294c6013ce4e139cddd82af186598605e03b7d4edebcf2fb96f8a90fb4e9'
ANCESTOR_REVIEW='d738b6fff6b807e9b365071274f41332d1b0734879dbb41d9296c8014af9922e'
MAP_PROFILE='ed980d7a116577c19d1594759ab8a067b8a1090a996c2e28918ffc0326cf8994'
MAP_TOOL='3dfb729af88e2ef6217ec6ea0dbad305485814b84b46610a1cfd41eff5dbcd45'
OLD_LOCK='verification/P008_PHYSICAL_TRIAL_SOURCE_LOCK.json'
LOCK='verification/P009_MAP_SOURCE_LOCK.json'
APPROVAL='verification/p009_binding_review/P009_SOURCE_MAP_APPROVAL.json'
CHANGES={
 'rtl/expro02_pocket_apf.sv':{'old_sha256':'70ba760134e87ffb109428c6cd28410d605d6ecf8e14c2da10e26c158e1d7d58','new_sha256':'c58fcf4335d1a8884209efb6ad67fe712b707530f23c8de56e551b6cb365b7fd'},
 'core/core_constraints.sdc':{'old_sha256':'13146ee448c61c6a1fd2b972ae37171c1512264f2de658887c585b5a2f09236c','new_sha256':'859d05381d9c3437df8eb039412aa024a7a388790eded8d2fc5cc5b76eecb25f'},
 'verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl':{'old_sha256':'26aa455cfe8d0eecee958fd24b0a879444983a8fb1dc2ff169d9fde067634e83','new_sha256':'0e0a35101074e457cf5d835d508dbdd88795c0f7046acdee63de266961a15a15'},
 'verification/p009_cdc_candidate.tcl':{'old_sha256':None,'new_sha256':'0ef5af6440371dd98b915f33c3f401f5b6acb1eda63d6ad4fb3330005ba530a2'}
}
STATUS_NAMES=['core_top:ic|expro02_pocket_apf:loader|'+n for n in ('boot_src','ready_src','setup_src','running_src','board_fault_src','stream_fault_src')]
ACTIVE=sorted(['apf/apf_constraints.sdc','core/core_constraints.sdc','docs/SDRAM_p002_candidate.sdc','docs/PSRAM_bound.sdc.candidate','verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl','verification/p006_cdc_reviewed_candidate.tcl','verification/p009_cdc_candidate.tcl'])
TRUE_FIELDS=('source_delta_review_pass','isolated_status_snapshot_regression_pass','negative_old_regression_demonstrated','positive_new_regression_pass','spi_lifecycle_pass','phase_branch_review_pass','map_generic_clock_only','fit_sta_strict_candidate_only','unknown_tool_context_fails_closed','fresh_native_map_required','fresh_postmap_base_graph_and_active_binding_review_required','map_authorized')
FALSE_FIELDS=('new_mapped_names_proven','fit_authorized','sta_authorized','assembly_authorized','release_authorized','hardware_verified','physical_timing_signed_off','external_board_window_qualified')
def require(c,m):
 if not c:raise RuntimeError(m)
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
def checksha(f,h):
 require(isinstance(h,str) and re.fullmatch('[0-9a-f]{64}',h) and f.is_file() and sha(f)==h,'Missing/mismatched digest '+str(f))
def readj(f):
 def pairs(xs):
  d={}
  for k,v in xs:
   require(k not in d,'Duplicate JSON key '+k);d[k]=v
  return d
 return json.loads(f.read_text(encoding='utf-8-sig'),object_pairs_hook=pairs)
def safe(n):
 require(isinstance(n,str) and n and not n.startswith('/') and '\\' not in n and ':' not in n and all(x not in ('','.','..') for x in n.split('/')),'Invalid relative path '+str(n))
 return n
def existing(base,n):
 f=base/safe(n);require(f.is_file() and not f.is_symlink() and f.resolve().is_relative_to(base.resolve()),'Missing/nonlocal '+n);return f
def verify_files(base,files,label):
 require(isinstance(files,dict) and files,label+' absent')
 require(len({n.casefold() for n in files})==len(files),label+' duplicates')
 for n,h in files.items():checksha(existing(base,n),h)
def ancestor(parent):
 p=parent/'P008'; q=existing(p,OLD_LOCK);checksha(q,ANCESTOR); lock=readj(q)
 require(len(lock['files'])==824,'Ancestor count mismatch');verify_files(p,lock['files'],'frozen P008')
 for n,h in [('verification/map_once/receipt.json',MAP_RECEIPT),('verification/mapped_active_once/receipt.json',ACTIVE_RECEIPT),('verification/P008_POSTMAP_APPLIED_REVIEW.json',ANCESTOR_REVIEW),('verification/postmap_p008_independent_profile_review.json',MAP_PROFILE)]:checksha(existing(p,n),h)
 r=readj(existing(p,'verification/P008_POSTMAP_APPLIED_REVIEW.json'))
 require(r['fit_held'] is True and r['fit_authorized'] is False and r['physical_timing_signed_off'] is False,'P008 must remain hold checkpoint')
 for k,d in CHANGES.items():require(lock['files'].get(k)==d['old_sha256'],'Wrong predecessor change path/hash '+k)
 return p,lock
def approval(a,l):
 require(a['candidate']=='P009' and a['stage']=='PHASE_AWARE_MAP_ONLY' and a['ancestor_sha256']==ANCESTOR and a['ancestor_map_receipt_sha256']==MAP_RECEIPT and a['ancestor_active_receipt_sha256']==ACTIVE_RECEIPT and a['ancestor_applied_review_sha256']==ANCESTOR_REVIEW and a['approved_by'].strip(),'Wrong external owner approval')
 require(a['replacements']==CHANGES,'Only exact isolated APF and three reviewed timing files allowed')
 require(sorted(a['expected_status_registers'])==sorted(STATUS_NAMES) and a['expected_scoped_cdc_pairs']==101,'Unexpected status candidates')
 require(a['active_constraints']==ACTIVE and a['external_timing_gaps']==l['external_timing_gaps'] and a['provisional_budget_gib']==1.75 and a['host_reserve_gib']==8,'Scope, timing closure or budget disagreement')
 for k in TRUE_FIELDS:require(a[k] is True,'Missing approval '+k)
 for k in FALSE_FIELDS:require(a[k] is False,'Forbidden claim '+k)
 for k in ('status_regression_proof_files','source_diff_proof_files','phase_review_proof_files','ancestor_review_proof_files'):
  require(isinstance(a[k],list) and a[k] and all(n in a['proof_files'] for n in a[k]),'Missing proof refs '+k)
def verify_status_proof(base, l):
 source=readj(existing(base,'STATUS/source_binding.json'))
 require(source['candidate']==CHANGES['rtl/expro02_pocket_apf.sv']['new_sha256'] and source['production']['rtl/expro02_pocket_apf.sv']==CHANGES['rtl/expro02_pocket_apf.sv']['old_sha256'],'Status regression old/new binding mismatch')
 checksha(existing(base,'STATUS/expro02_pocket_apf_status_candidate.sv'),CHANGES['rtl/expro02_pocket_apf.sv']['new_sha256'])
 checksha(existing(base,'STATUS/expro02_pocket_apf_status.diff'),source['diff'])
 require(source['production'].get(OLD_LOCK)==ANCESTOR and all((ANCESTOR if n==OLD_LOCK else l['files'].get(n))==h for n,h in source['production'].items()),'Regression source binding differs from P008')
 for stage,rc in [('fixed_compile',0),('fixed_sim',0),('old_compile',0),('old_sim',1),('spi_compile',0),('spi_sim',0)]:
  obj=readj(existing(base,'STATUS/'+stage+'.json'))
  require(obj['rc']==obj['expected']==rc and obj['stop'] is None and obj['error'] is None,'Wrong bounded regression receipt '+stage)
  checksha(existing(base,'STATUS/'+stage+'.log'),obj['log_sha256'])
def closure(root,files):
 seen=set();sdc=set()
 def walk(n):
  if n in seen:return
  require(n in files,'Unfrozen active dependency '+n);seen.add(n)
  if n.endswith(('.sdc','.sdc.candidate','.tcl')):sdc.add(n)
  if not n.endswith(('.qsf','.qip','.sdc','.sdc.candidate','.tcl')):return
  for line in existing(root,n).read_text(encoding='utf-8-sig').splitlines():
   line=line.strip()
   if not line or line.startswith('#'):continue
   m=re.match(r'set_global_assignment\s+-name\s+([A-Z_]*FILE)\s+(.+)',line)
   if m and m[1] in {'VERILOG_FILE','SYSTEMVERILOG_FILE','VHDL_FILE','QIP_FILE','SDC_FILE','MIF_FILE','HEX_FILE','SIP_FILE','SOURCE_TCL_SCRIPT_FILE'}:
    q=re.fullmatch(r'\[file join \$::quartus\(qip_path\) "([^"]+)"\]',m[2])
    if q:dest=(Path(n).parent/q[1]).as_posix()
    else:
     q=re.fullmatch(r'"([^"]+)"|([A-Za-z0-9_./-]+)',m[2]);require(q is not None,'Review new active assignment '+line);dest=q[1] or q[2]
    walk(dest)
   if re.match(r'^(source|read_sdc)\b',line):
    q=re.fullmatch(r'(?:source|read_sdc)\s+(?:"([^"]+)"|([A-Za-z0-9_./-]+))\s*;?',line);require(q is not None,'Review new timing include '+line);walk(q[1] or q[2])
 walk('ap_core.qsf');require(sorted(sdc)==ACTIVE,'Current phase branch union differs from approved closure')
def verify(root,expected,baseline=None):
 prev,l=ancestor(root.parent) if baseline is None else baseline
 f=existing(root,LOCK);checksha(f,expected);m=readj(f)
 require(m['candidate']=='P009' and m['stage']=='PHASE_AWARE_MAP_ONLY' and m['ancestor_sha256']==ANCESTOR and m['map_tool_sha256']==MAP_TOOL and m['replacements']==CHANGES and m['active_constraints']==ACTIVE,'Wrong frozen lock')
 verify_files(root,m['files'],'P009 locked inputs')
 a=existing(root,APPROVAL);checksha(a,m['approval_sha256']);j=readj(a);approval(j,l)
 for k in TRUE_FIELDS+FALSE_FIELDS:require(m[k] is j[k],'Lock/approval stage field mismatch '+k)
 require(m['expected_status_registers']==j['expected_status_registers'] and m['external_timing_gaps']==j['external_timing_gaps'],'Frozen candidate inventory mismatch')
 for n,h in l['files'].items():
  require(m['files'].get(n)==CHANGES[n]['new_sha256'] if n in CHANGES else m['files'].get(n)==h,'Unapproved P008 input delta '+n)
 for n,d in CHANGES.items():require(m['files'].get(n)==d['new_sha256'],'Missing exact replacement '+n)
 verify_files(root/'verification/p009_binding_review/proof',j['proof_files'],'Approved raw proof');verify_status_proof(root/'verification/p009_binding_review/proof',l)
 closure(root,m['files'])
 q=existing(root,'ap_core.qsf').read_text(encoding='utf-8-sig')
 require(len(re.findall(r'(?m)^\s*set_location_assignment\s+',q))==224 and 'NUM_PARALLEL_PROCESSORS 2' in q and 'GENERATE_RBF_FILE OFF' in q and 'PRE_FLOW_SCRIPT_FILE' not in q and 'POST_FLOW_SCRIPT_FILE' not in q,'Project/pin scope changed')
 # Exact reviewed context-specific SDC digest already checked; no selector-name fallback allowed.
 core=existing(root,'core/core_constraints.sdc').read_text(encoding='utf-8-sig')
 require('if {![info exists ::quartus(nameofexecutable)]}' in core and 'switch -- $::quartus(nameofexecutable)' in core and 'quartus_map {' in core and 'quartus_fit -' in core and 'quartus_sta {' in core and 'default {error' in core and 'P009_MAP_GENERIC_ONLY' in core,'Phase guard branch missing')
 return m
