"""P008 FIT-only guard DRAFT. Never run Quartus or mutate files."""
from pathlib import Path
import hashlib,json,re,sys
def require(c,m):
    if not c: raise RuntimeError(m)
def sha(f): return hashlib.sha256(f.read_bytes()).hexdigest()
def data(f):
    def pairs(xs):
        d={}
        for k,v in xs:
            require(k not in d, 'Duplicate JSON key: '+k)
            d[k]=v
        return d
    return json.loads(f.read_text(encoding='utf-8-sig'),object_pairs_hook=pairs)
def path(n):
    require(isinstance(n,str) and n and '\\' not in n and ':' not in n and not n.startswith('/') and '..' not in n.split('/'), 'Unsafe path '+repr(n))
    f=root/n
    require(f.resolve().is_relative_to(root) and f.is_file() and not f.is_symlink(),'Missing/nonlocal input '+n)
    return f
def files(d, label):
    require(isinstance(d,dict) and d, 'Missing file manifest '+label)
    for n,h in d.items():
        require(re.fullmatch('[0-9a-f]{64}',h) is not None and sha(path(n))==h, label+' changed: '+n)
def check_hash(p,h):
    require(re.fullmatch('[0-9a-f]{64}',h) is not None and sha(p)==h,'Unapproved identity '+str(p))
def text(n): return path(n).read_text(encoding='utf-8-sig')
root=Path.cwd().resolve()
require(root.name=='P008' and root.parent.name=='EXPRO02_Pocket','Wrong candidate; scratch is not executable')
require(len(sys.argv)==4 and sys.argv[3] in ('pre','post'),'Usage: guard LOCK_SHA APPROVAL_SHA pre|post')
lockpath=path('verification/P008_PHYSICAL_TRIAL_SOURCE_LOCK.json')
approvalpath=path('verification/P008_FIT_TRIAL_APPROVAL.json')
check_hash(lockpath,sys.argv[1]); check_hash(approvalpath,sys.argv[2])
lock=data(lockpath); appr=data(approvalpath)
require(lock['candidate']=='P008' and lock['stage']=='FIT_TRIAL' and lock['target']=='5CEBA4F23C8','Incorrect lock identity')
SCOPE='ENGINEERING_INTERNAL_GRAPH_ONLY_EXTERNAL_BOARD_WINDOW_UNQUALIFIED'
require(lock['assembly_authorized'] is False and lock['hardware_verified'] is False and lock['release_authorized'] is False and lock['physical_timing_signed_off'] is False and lock['external_board_window_qualified'] is False and lock['engineering_trial_scope']==SCOPE and isinstance(lock['external_timing_gaps'],list) and lock['external_timing_gaps'],'Invalid engineering-only source scope')
prior=root.parent/'P007'/'verification'/'P007_MAP_SOURCE_LOCK.json'
check_hash(prior,'36219585c1e3e792629e0d0e042f9c335082ec069a2f0f20ae796f792b9070d7')
rev=data(prior)
require(set(rev['files']).issubset(lock['files']),'Lost P007 source input')
from p008_lock_common import verify_candidate, CORE_RTL, CORE_RTL_OLD
# Independently recheck exact ancestor, approved AV change and existing frozen timing source closure.
verify_candidate(root,sys.argv[1])
rtl=lock['rtl_replacement']
require(rtl['path']==CORE_RTL and rtl['old_sha256']==CORE_RTL_OLD and rtl['new_sha256']==lock['files'][CORE_RTL] and lock['native_p008_remap_required'] is True and lock['p007_proof_is_ancestor_only'] is True,'Unverified AV RTL/remap requirement')
files(lock['files'],'source')
require('tools/run_fit_once.ps1' in lock['files'] and 'tools/verify_fit_guard.py' in lock['files'],'Unfrozen wrapper')
binding='verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl'
require(binding in lock['files'],'Missing active mapped binding')
qsf=text('ap_core.qsf')
def assignment(name):
    return re.findall(r'^\s*set_global_assignment\s+-name\s+'+name+r'\s+(\S+)\s*$',qsf,re.M)
require(assignment('DEVICE')==['5CEBA4F23C8'] and assignment('NUM_PARALLEL_PROCESSORS')==['2'] and assignment('GENERATE_RBF_FILE')==['OFF'],'QSF trial limits changed')
require('PRE_FLOW_SCRIPT_FILE' not in qsf and 'POST_FLOW_SCRIPT_FILE' not in qsf,'Unexpected flow script')
pins=lambda t: re.findall(r'(?m)^\s*(set_location_assignment\s+[^\n]+)',t)
prior_qsf=(root.parent/'P007'/'ap_core.qsf').read_text(encoding='utf-8-sig')
require(sha(root.parent/'P007'/'ap_core.qsf')==rev['files']['ap_core.qsf'] and len(pins(qsf))==224 and pins(qsf)==pins(prior_qsf),'Pin assignments changed')
require('PROJECT_REVISION = "ap_core"' in text('ap_core.qpf'),'Unexpected Quartus revision')
# Recursively recognize the actual simple QSF/QIP assignments and source/read_sdc paths.
# A new dynamic path form is deliberately denied until its exact closure is independently reviewed.
seen=set(); sdc=set()
def walk(n):
    if n in seen:return
    require(n in lock['files'],'Unfrozen active input: '+n);seen.add(n)
    if n.endswith(('.sdc','.sdc.candidate','.tcl')):sdc.add(n)
    if not n.endswith(('.qsf','.qip','.sdc','.sdc.candidate','.tcl')):return
    parent=Path(n).parent
    for line in text(n).splitlines():
        line=line.strip()
        if not line or line.startswith('#'):continue
        m=re.match(r'set_global_assignment\s+-name\s+([A-Z_]*FILE)\s+(.+)',line)
        if m and m.group(1) in {'VERILOG_FILE','SYSTEMVERILOG_FILE','VHDL_FILE','QIP_FILE','SDC_FILE','MIF_FILE','HEX_FILE','SIP_FILE','SOURCE_TCL_SCRIPT_FILE'}:
            arg=m.group(2).strip()
            q=re.fullmatch(r'\[file join \$::quartus\(qip_path\) "([^"]+)"\]',arg)
            if q: dest=(parent/q.group(1)).as_posix()
            else:
                q=re.fullmatch(r'"([^"]+)"|([A-Za-z0-9_./-]+)',arg)
                require(q is not None,'Review unfamiliar active assignment: '+line)
                dest=q.group(1) or q.group(2)
            walk(dest)
        if re.match(r'^(source|read_sdc)\b',line):
            q=re.fullmatch(r'(?:source|read_sdc)\s+(?:"([^"]+)"|([A-Za-z0-9_./-]+))\s*;?',line)
            require(q is not None,'Review unfamiliar Tcl include: '+line)
            walk(q.group(1) or q.group(2))
walk('ap_core.qsf')
require(binding in sdc,'Mapped binding is not statically active')
require(set(lock['active_constraints'])==sdc,'Active constraint closure differs from frozen manifest')
require(appr['candidate']=='P008' and appr['source_sha256']==sys.argv[1] and appr['stage']=='FIT_ONLY_PHYSICAL_TRIAL' and appr['fit_authorized'] is True and appr['assembly_authorized'] is False and appr['sta_authorized'] is False and appr['release_authorized'] is False and appr['hardware_verified'] is False and appr['approved_by'].strip(),'No independently approved FIT trial')
require(appr['fresh_p008_native_remap_review_pass'] is True and appr['p007_proof_not_current_signoff'] is True and appr['core_top_new_sha256']==rtl['new_sha256'],'FIT approval missing fresh successor remap/RTL identity')
require(appr['engineering_trial_scope']==SCOPE and appr['external_board_window_qualified'] is False and appr['physical_timing_signed_off'] is False and appr['external_timing_gaps']==lock['external_timing_gaps'],'Approval must acknowledge unqualified external board windows')
require(appr['job_budget_gib']==4.5 and appr['host_reserve_gib']==8 and appr['tool_sha256']=='d7c802e80e332aef0d5d711077b033fe8beb9e58a2302a3b3f2c5c8ccd7a0917','Admission identity changed')
mp=path('verification/map_once/receipt.json'); check_hash(mp,appr['map_receipt_sha256']); m=data(mp)
require(m['candidate']=='P008' and m['stage']=='MAP' and m['source_sha256']==sys.argv[1] and m['state']=='complete' and m['vendor_started'] is True and m['vendor_exit_observed'] is True and m['exit_code']==0 and m['compiler_sha256']=='3dfb729af88e2ef6217ec6ea0dbad305485814b84b46610a1cfd41eff5dbcd45','No matching native successful MAP')
rp=path('verification/P008_POSTMAP_APPLIED_REVIEW.json');check_hash(rp,appr['applied_review_sha256']);report=data(rp)
require(report['candidate']=='P008' and report['source_sha256']==sys.argv[1] and report['map_receipt_sha256']==appr['map_receipt_sha256'] and report['state']=='PASS_FOR_PHYSICAL_TRIAL_ONLY' and report['reviewed_by'].strip(),'Post-MAP review missing')
require(set(report['applied_constraints'])==sdc,'Applied constraint closure does not match active source lock')
for k in ('matching_map_success','fresh_p008_endpoint_inventory_review_pass','fresh_p008_applied_binding_review_pass','p007_ancestor_evidence_not_current_signoff','all_expected_clock_collections_checked','all_scoped_cdc_collections_checked','sdram_psram_internal_delays_and_phase_reviewed','internal_required_graph_paths_proven','no_guessed_external_delays_or_blanket_exceptions','no_empty_unexpected_collections','no_unsafe_blanket_exceptions','map_resource_and_all_nine_ram_review_pass','map_resource_profile_review_pass','unresolved_gaps_explicitly_documented'):
    require(report[k] is True,'Post-MAP evidence missing: '+k)
require(report['physical_timing_signed_off'] is False and report['hardware_verified'] is False and report['release_authorized'] is False and report['external_board_window_qualified'] is False and report['engineering_trial_scope']==SCOPE,'Post-MAP cannot sign off physical timing/hardware or release')
require(report['core_top_new_sha256']==rtl['new_sha256'],'Fresh post-MAP review wrong changed RTL identity')
require(isinstance(report['unresolved_gaps'],list) and report['external_timing_gaps']==lock['external_timing_gaps'] and all(g in report['unresolved_gaps'] for g in report['external_timing_gaps']),'Explicit remaining board-window gap list required')
require(all(n.startswith('verification/') for n in report['evidence_files']),'Archive raw MAP/applied evidence outside mutable Quartus output directories')
files(report['evidence_files'],'post-MAP evidence')
for k in ('fresh_p008_endpoint_inventory_files','fresh_p008_applied_binding_files'):
    require(isinstance(report[k],list) and report[k] and all(n in report['evidence_files'] and not n.startswith('verification/binding_review/') for n in report[k]),'Missing fresh successor-specific raw evidence '+k)
require(all(x in report['evidence_files'] for x in report['clock_cdc_report_files']+report['applied_report_files']+report['map_resource_report_files']) and all(report[k] for k in ('clock_cdc_report_files','applied_report_files','map_resource_report_files')),'Raw evidence not bound')
if sys.argv[3]=='pre':
    files(report['map_database_files'],'prepared mapped database')
    actual={f.relative_to(root).as_posix() for d in ('db','incremental_db') for f in (root/d).rglob('*') if f.is_file()}
    require(actual==set(report['map_database_files']),'Prepared MAP database inventory changed')
print('FIT GUARD PASS, '+sys.argv[3]+'; physical trial only, no STA/ASM/release')
