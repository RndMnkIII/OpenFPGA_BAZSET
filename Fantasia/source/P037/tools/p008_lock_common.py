"""P008 draft binding + lock verification, no process launching."""
from pathlib import Path
import hashlib, json, re
ANCESTOR='36219585c1e3e792629e0d0e042f9c335082ec069a2f0f20ae796f792b9070d7'
MAP_TOOL='3dfb729af88e2ef6217ec6ea0dbad305485814b84b46610a1cfd41eff5dbcd45'
P007_PROFILE='c6c95f8991f860161f6076988b0286793b28adbde36df1b84eb0aa13ee6e7e11'
P007_MAP_RECEIPT='c1f1bffc4a5c3bdc88bbb27bc8d2ce121f01fe81421fca7ff4498f5d36c6e908'
SCOPE='ENGINEERING_INTERNAL_GRAPH_ONLY_EXTERNAL_BOARD_WINDOW_UNQUALIFIED'
BINDING='verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl'
CORE='core/core_constraints.sdc'
CORE_RTL='core/core_top.sv'
CORE_RTL_OLD='2e72628dcac59676d180076097296c700ba36a1912d6d9b04fec9d7180e020dd'
LOCK='verification/P008_PHYSICAL_TRIAL_SOURCE_LOCK.json'
APPROVAL='verification/binding_review/P008_BINDING_MAP_APPROVAL.json'
FILELIST='verification/physical_top_p002_files.f'
def require(c,m):
    if not c: raise RuntimeError(m)
def sha(f): return hashlib.sha256(f.read_bytes()).hexdigest()
def checksha(f,h):
    require(isinstance(h,str) and re.fullmatch('[0-9a-f]{64}',h) and f.is_file() and sha(f)==h,'Missing/mismatched hash: '+str(f))
def readj(f):
    def pairs(xs):
        d={}
        for k,v in xs:
            require(k not in d,'Duplicate JSON key: '+k); d[k]=v
        return d
    return json.loads(f.read_text(encoding='utf-8-sig'),object_pairs_hook=pairs)
def relative(n):
    require(isinstance(n,str) and n and re.fullmatch("[A-Za-z0-9_.+ /(),&'\\-]+",n) and not n.startswith('/') and all(x not in ('','.','..') for x in n.split('/')),'Invalid relative path: '+repr(n))
    return n
def existing(root,n):
    f=root/relative(n)
    require(f.is_file() and f.resolve().is_relative_to(root.resolve()) and not f.is_symlink(),'Missing/nonlocal file: '+n)
    return f
def verify_files(root,d,label):
    require(isinstance(d,dict) and d,label+' missing file manifest')
    require(len({n.casefold() for n in d})==len(d),label+' case-colliding file names')
    for n,h in d.items():checksha(existing(root,n),h)
def verified_ancestor(parent):
    p=parent/'P007'
    f=existing(p,'verification/P007_MAP_SOURCE_LOCK.json');checksha(f,ANCESTOR)
    lock=readj(f);verify_files(p,lock['files'],'P007 baseline')
    r=existing(p,'verification/map_once/receipt.json');checksha(r,P007_MAP_RECEIPT)
    m=readj(r)
    require(m['state']=='complete' and m['stage']=='MAP' and m['source_sha256']==ANCESTOR and m['exit_code']==0 and m['vendor_exit_observed'] is True,'P007 native MAP proof not valid')
    checksha(existing(p,'verification/postmap_p007_independent_profile_review.json'),P007_PROFILE)
    return p,lock
def check_approval(a):
    require(a['candidate']=='P008' and a['ancestor_sha256']==ANCESTOR and a['ancestor_map_receipt_sha256']==P007_MAP_RECEIPT and a['stage']=='MAP_ONLY_ACTIVE_BINDING' and a['approved_by'].strip(),'Unapproved descendant')
    for k in ('psram_internal_clock_phase_review_pass','sdram_internal_clock_delay_review_pass','cdc_exact_scoped_endpoint_review_pass','internal_required_graph_paths_review_pass','no_guessed_external_delays_or_blanket_exceptions','applied_binding_design_review_pass','map_authorized'):
        require(a[k] is True,'Missing approval finding: '+k)
    for k in ('fit_authorized','sta_authorized','assembly_authorized','release_authorized','hardware_verified','physical_timing_signed_off','external_board_window_qualified'):
        require(a[k] is False,'MAP only: invalid authorization '+k)
    require(a['engineering_trial_scope']==SCOPE and isinstance(a['external_timing_gaps'],list) and a['external_timing_gaps'] and all(isinstance(g,str) and g.strip() for g in a['external_timing_gaps']),'Explicit unqualified external board windows/gaps required')
    require(a['provisional_budget_gib']==1.75 and a['host_reserve_gib']==8,'MAP budget changed')
    require(isinstance(a['binding_files'],dict) and CORE in a['binding_files'] and BINDING in a['binding_files'],'Require reviewed replacement core SDC and mapped binding')
    for n in a['binding_files']:
        relative(n)
        require(n.endswith(('.sdc','.sdc.candidate','.tcl')) and n.startswith(('core/','docs/','verification/')) and not n.startswith('verification/binding_review/'),'Only reviewed timing Tcl/SDC replacement files allowed: '+n)
    p=a['proof_files'];require(isinstance(p,dict) and p,'No raw proof artifacts')
    for n in p:relative(n)
    # One intentionally reviewed AV fix; never accept arbitrary RTL changes.
    r=a['rtl_replacement']
    require(isinstance(r,dict) and r['path']==CORE_RTL and r['issue']=='AV_FAULT_RESET_FEEDBACK' and r['old_sha256']==CORE_RTL_OLD and isinstance(r['new_sha256'],str) and re.fullmatch('[0-9a-f]{64}',r['new_sha256']) and r['new_sha256']!=CORE_RTL_OLD and r['reviewed_by'].strip(),'Only exact approved AV core_top replacement allowed')
    require(r['negative_source_sha256']==r['old_sha256'] and r['positive_source_sha256']==r['new_sha256'],'AV regression evidence must be tied to old/new approved RTL hashes')
    for k in ('source_delta_review_pass','minimal_reviewed_change','negative_old_regression_demonstrated','positive_new_regression_pass','native_p008_remap_required','p007_proof_is_ancestor_only'):
        require(r[k] is True,'Missing reviewed RTL replacement finding: '+k)
    for k in ('negative_regression_proof_files','positive_regression_proof_files','source_review_proof_files'):
        require(isinstance(r[k],list) and r[k] and all(n in p for n in r[k]),'Missing hashed RTL regression/review raw proof '+k)
    for k in ('psram_proof_files','sdram_proof_files','cdc_proof_files','binding_review_files'):
        require(isinstance(a[k],list) and a[k] and all(n in p for n in a[k]),'Missing raw proof references '+k)
    require(isinstance(a['active_constraints'],list) and BINDING in a['active_constraints'] and set(a['binding_files']).issubset(a['active_constraints']) and a['active_constraints']==sorted(set(a['active_constraints'])),'Expected active binding closure absent or not sorted/unique')
def qsf_guard(root,prior):
    qsf=existing(root,'ap_core.qsf').read_text(encoding='utf-8-sig')
    # Match the already-frozen P007 QSF and QPF exactly; only approved timing files may differ.
    for n in ('ap_core.qsf','ap_core.qpf'):
        require(sha(existing(root,n))==sha(existing(prior,n)),'Unexpected project settings change '+n)
    require(len(re.findall(r'(?m)^\s*set_location_assignment\s+',qsf))==224,'Pin count changed')
    require('GENERATE_RBF_FILE OFF' in qsf and 'NUM_PARALLEL_PROCESSORS 2' in qsf and 'PRE_FLOW_SCRIPT_FILE' not in qsf and 'POST_FLOW_SCRIPT_FILE' not in qsf and re.search(r'(?m)^set_global_assignment -name DEVICE 5CEBA4F23C8\s*$',qsf),'Unsafe project settings')
    return qsf
def active_closure(root, files):
    seen=set();timing=set()
    known_files={'VERILOG_FILE','SYSTEMVERILOG_FILE','VHDL_FILE','QIP_FILE','SDC_FILE','MIF_FILE','HEX_FILE','SIP_FILE','SOURCE_TCL_SCRIPT_FILE'}
    def walk(n):
        if n in seen:return
        require(n in files,'Unfrozen active file: '+n);seen.add(n)
        if n.endswith(('.sdc','.sdc.candidate','.tcl')):timing.add(n)
        if not n.endswith(('.qsf','.qip','.sdc','.sdc.candidate','.tcl')):return
        p=Path(n).parent
        s=existing(root,n).read_text(encoding='utf-8-sig')
        for line in s.splitlines():
            line=line.strip()
            if not line or line.startswith('#'):continue
            m=re.match(r'set_global_assignment\s+-name\s+([A-Z_]*FILE)\s+(.+)',line)
            if m and m.group(1) in known_files:
                arg=m.group(2).strip()
                q=re.fullmatch(r'\[file join \$::quartus\(qip_path\) "([^"]+)"\]',arg)
                if q:dest=(p/q.group(1)).as_posix()
                else:
                    q=re.fullmatch(r'"([^"]+)"|([A-Za-z0-9_./-]+)',arg)
                    require(q is not None,'Unexpected active project path syntax '+line);dest=q.group(1) or q.group(2)
                walk(dest)
            if re.match(r'^(source|read_sdc)\b',line):
                q=re.fullmatch(r'(?:source|read_sdc)\s+(?:"([^"]+)"|([A-Za-z0-9_./-]+))\s*;?',line)
                require(q is not None,'Unexpected timing include syntax '+line);walk(q.group(1) or q.group(2))
    walk('ap_core.qsf')
    # Require an explicit top-level source, not a file-exists fallback.
    c=existing(root,CORE).read_text(encoding='utf-8-sig')
    require(re.search(r'(?m)^source\s+"?'+re.escape(BINDING)+r'"?\s*;?\s*$',c) and BINDING in timing,'Reviewed binding not directly sourced')
    require(not re.search(r'(?m)^[^#\n]*if[^\n]*file exists[^\n]*MAPPED_CLOCK_NAMES_AND_CDC',c),'Conditional binding fallback forbidden')
    return sorted(timing)
def verify_candidate(root, expected, ancestor=None):
    p,prev=verified_ancestor(root.parent) if ancestor is None else ancestor
    lp=existing(root,LOCK);checksha(lp,expected);lock=readj(lp)
    require(lock['candidate']=='P008' and lock['stage']=='FIT_TRIAL' and lock['target']=='5CEBA4F23C8' and lock['ancestor_sha256']==ANCESTOR and lock['map_tool_sha256']==MAP_TOOL,'Wrong successor identity')
    require(lock['map_authorized'] is True and lock['fit_authorized'] is False and lock['assembly_authorized'] is False and lock['hardware_verified'] is False,'Only MAP authorized by source lock')
    require(lock['engineering_trial_scope']==SCOPE and lock['external_board_window_qualified'] is False and lock['physical_timing_signed_off'] is False and lock['release_authorized'] is False,'Invalid engineering-only trial scope')
    verify_files(root,lock['files'],'P008 inputs')
    a_file=existing(root,APPROVAL);checksha(a_file,lock['binding_approval_sha256']);a=readj(a_file);check_approval(a)
    require(lock['external_timing_gaps']==a['external_timing_gaps'],'Source lock omits approved unresolved board timing windows')
    for n,h in a['proof_files'].items():checksha(existing(root,'verification/binding_review/proof/'+n),h)
    for n,h in a['binding_files'].items():require(lock['files'].get(n)==h,'Binding approval/lock mismatch '+n)
    r=a['rtl_replacement']
    require(lock['rtl_replacement']==r and lock['native_p008_remap_required'] is True and lock['p007_proof_is_ancestor_only'] is True,'New RTL identity/remap not bound in source lock')
    require(prev['files'].get(CORE_RTL)==r['old_sha256'] and lock['files'].get(CORE_RTL)==r['new_sha256'],'AV core_top old/new digest mismatch')
    for n,h in prev['files'].items():
        approved=r['new_sha256'] if n==CORE_RTL else a['binding_files'].get(n,h)
        require(lock['files'].get(n)==approved,'P007 active source changed outside approval '+n)
    qsf=qsf_guard(root,p)
    require(sha(existing(root,FILELIST))==sha(existing(p,FILELIST)),'Physical input filelist changed')
    require(all(n.strip() in qsf for n in existing(root,FILELIST).read_text().splitlines() if n.strip()),'Physical filelist/QSF mismatch')
    require(lock['active_constraints']==a['active_constraints']==active_closure(root,lock['files']),'Actual static timing closure differs from reviewed expected list')
    require(lock['files'].get(APPROVAL)==lock['binding_approval_sha256'],'Approval absent from source lock')
    return lock
