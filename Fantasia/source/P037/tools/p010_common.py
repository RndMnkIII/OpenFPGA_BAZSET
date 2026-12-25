"""Reusable P010 MAP-only source/approval guard. Does not launch tools."""
from pathlib import Path
import json,re,hashlib
ANCESTOR='e7c4420ff48fdd4e9ddce4419ac34caecbd81a0042128c57a708778d86bfab42'
MAP_RECEIPT='459668a3bed1d4312c96cd4d9f37df49a25f88455ef8d51db1286a9d17e74fff'
ACTIVE_RECEIPT='8d99c07d3911d6f5b57dda24535ee2b4da9a31a8bfc9f1de97b69859140607ad'
MAP_PROFILE='65f8d7aed75bfa5415b07d31c62e0dd8e0f338fda4d556aa22898889c2f96095'
MAP_TOOL='3dfb729af88e2ef6217ec6ea0dbad305485814b84b46610a1cfd41eff5dbcd45'
ANCESTOR_LOCK='verification/P009_MAP_SOURCE_LOCK.json'
ANCESTOR_REVIEW='verification/P009_POSTMAP_APPLIED_REVIEW.json'
LOCK='verification/P010_MAP_SOURCE_LOCK.json'
APPROVAL='verification/p010_binding_review/P010_SOURCE_MAP_APPROVAL.json'
RTL_ALLOW={'core/core_top.sv','rtl/expro02_pocket_apf.sv','rtl/expro02_pocket_board.sv','rtl/expro02_pocket_session.sv','rtl/expro02_pocket_controls.sv','rtl/expro02_pocket_av.sv','rtl/expro02_pocket_sdram.sv','rtl/expro02_pocket_sdram_engine.sv'}
FIXTURE_ALLOW={'verification/tb_apf_spi.sv','verification/P006_tb_apf_table_spi.sv','verification/tb_apf_board_protocol.sv','verification/tb_board_protocol.sv','verification/tb_session.sv'}
MODE0_ONLY='rtl/fantasia_core_pocket.sv'
SDC_ALLOW={'core/core_constraints.sdc','verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl','verification/p009_cdc_candidate.tcl','verification/p010_cdc_candidate.tcl'}
TRUE_FIELDS=('all_changes_reviewed','integrated_reset_domain_review_pass','merged_interface_consistency_review_pass','exact_integrated_source_tests_pass','existing_behavior_regressions_pass','exact_source_lint_pass','negative_old_regression_demonstrated','positive_new_regression_pass','no_blanket_reset_waivers','phase_branch_review_pass','map_generic_clock_only','fit_sta_strict_candidate_only','unknown_tool_context_fails_closed','fresh_native_map_required','fresh_postmap_base_graph_and_active_binding_review_required','map_authorized')
FALSE_FIELDS=('new_mapped_names_proven','fit_authorized','sta_authorized','assembly_authorized','release_authorized','hardware_verified','physical_timing_signed_off','external_board_window_qualified')
def req(c,m):
 if not c:raise RuntimeError(m)
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
def checksha(f,h):
 req(isinstance(h,str) and re.fullmatch('[0-9a-f]{64}',h) and f.is_file() and sha(f)==h,'Missing/mismatched digest '+str(f))
def readj(f):
 def pairs(xs):
  d={}
  for k,v in xs:
   req(k not in d,'Duplicate JSON '+k);d[k]=v
  return d
 return json.loads(f.read_text(encoding='utf-8-sig'),object_pairs_hook=pairs)
def safe(n):
 req(isinstance(n,str) and n and not n.startswith('/') and '\\' not in n and ':' not in n and all(x not in ('','.','..') for x in n.split('/')),'Unsafe relative path '+str(n));return n
def existing(base,n):
 f=base/safe(n);req(f.is_file() and not f.is_symlink() and f.resolve().is_relative_to(base.resolve()),'Missing/nonlocal '+n);return f
def files(base,d,label):
 req(isinstance(d,dict) and d,label+' absent')
 req(len({n.casefold() for n in d})==len(d),label+' case collision')
 for n,h in d.items():checksha(existing(base,n),h)
def ancestor(parent,review_hash):
 p=parent/'P009'; q=existing(p,ANCESTOR_LOCK);checksha(q,ANCESTOR);l=readj(q)
 req(len(l['files'])==863,'Wrong P009 ancestor count');files(p,l['files'],'P009 frozen inputs')
 for n,h in [('verification/map_once/receipt.json',MAP_RECEIPT),('verification/mapped_base_active_once/receipt.json',ACTIVE_RECEIPT),('verification/postmap_p009_independent_profile_review.json',MAP_PROFILE),(ANCESTOR_REVIEW,review_hash)]:checksha(existing(p,n),h)
 r=readj(existing(p,ANCESTOR_REVIEW))
 req(r['source_sha256']==ANCESTOR and r['map_receipt_sha256']==MAP_RECEIPT and r['active_diagnostic_receipt_sha256']==ACTIVE_RECEIPT and r['fit_held'] is True and r['fit_authorized'] is False and r['physical_timing_signed_off'] is False and r['release_authorized'] is False,'P009 must remain exact native HOLD checkpoint')
 return p,l
def approval(a,l):
 req(a['candidate']=='P010' and a['stage']=='PHASE_AWARE_MAP_ONLY' and a['ancestor_sha256']==ANCESTOR and a['ancestor_map_receipt_sha256']==MAP_RECEIPT and a['ancestor_active_receipt_sha256']==ACTIVE_RECEIPT and a['approved_by'].strip(),'Wrong owner approval')
 req(a['external_timing_gaps']==l['external_timing_gaps'] and a['host_reserve_gib']==8 and a['provisional_budget_gib']==1.75,'Timing gaps or RAM scope changed')
 for k in TRUE_FIELDS:req(a[k] is True,'Missing reviewed finding '+k)
 for k in FALSE_FIELDS:req(a[k] is False,'Forbidden privilege or timing claim '+k)
 d=a['replacements']; proof=a['proof_files']
 req(isinstance(d,dict) and d and any(k in RTL_ALLOW for k in d),'Require explicit reviewed reset domain RTL replacement')
 req(isinstance(proof,dict) and proof,'No raw reviewed proof')
 for path,x in d.items():
  req(path in RTL_ALLOW|SDC_ALLOW|FIXTURE_ALLOW|{MODE0_ONLY},'Unapproved source path '+path)
  req(x['old_sha256']==l['files'].get(path) and isinstance(x['new_sha256'],str) and re.fullmatch('[0-9a-f]{64}',x['new_sha256']) and x['new_sha256']!=x['old_sha256'],'Wrong exact old/new source identity '+path)
  req(x['reviewed_by'].strip() and x['source_delta_review_pass'] is True and x['minimal_scope_review_pass'] is True,'Path-specific review absent '+path)
  if path in RTL_ALLOW or path==MODE0_ONLY:
   req(x['issue_scope'] in ('RESET_DOMAIN_STATUS_ONLY','LOCAL_PAD_RELEASE','AV_RESET_DOMAIN','SDRAM_RESET_RELEASE','INTEGRATED_PORT_MERGE','MODE0_VERIFIED_FIX'),'Unapproved issue scope '+path)
   req(x['old_and_new_path_source_bound'] is True and x['integrated_behavior_verified'] is True,'Missing exact per-path test binding '+path)
  elif path in FIXTURE_ALLOW:
   req(x['issue_scope']=='VERIFICATION_FIXTURE_PORT_ADAPTATION' and x['verification_only'] is True and x['testbench_port_list_review_pass'] is True,'Fixture-only adaptation review absent '+path)
  else:
   req(x['issue_scope']=='PHASE_AWARE_EXACT_CDC_BINDING' and x['no_blanket_exception'] is True,'Timing replacement review absent '+path)
  for k in ('source_diff_proof_files','source_review_proof_files','test_proof_files'):
   req(isinstance(x[k],list) and x[k] and all(n in proof for n in x[k]),'Missing named per-path raw proof '+path+' '+k)
  if path==MODE0_ONLY:
   req(x['issue_scope']=='MODE0_VERIFIED_FIX' and x['mode0_specific_proof_pass'] is True and isinstance(x['mode0_regression_proof_files'],list) and x['mode0_regression_proof_files'] and all(n in proof for n in x['mode0_regression_proof_files']),'Separate exact mode0 proof required')
 fixtures=set(d)&FIXTURE_ALLOW
 if fixtures:
  req(a['adapted_fixture_filelist_review_pass'] is True and a['adapted_fixture_paths']==sorted(fixtures),'Exact adapted fixture filelist missing')
 if 'core/core_top.sv' in d:
  req(a['core_top_merge_review_pass'] is True and a['merged_changes_explicitly_reviewed'] is True,'Overlapping core_top edits not integrated/reviewed')
 for k in ('integrated_regression_proof_files','integrated_lint_proof_files','phase_context_proof_files','ancestor_review_proof_files','reset_domain_source_review_proof_files'):
  req(isinstance(a[k],list) and a[k] and all(n in proof for n in a[k]),'Missing integrated proof references '+k)
 tr=a['test_records'];req(isinstance(tr,list) and tr,'Missing actual bounded tests')
 for x in tr:
  req(x['receipt'] in proof and x['log'] in proof and type(x['expected_rc']) is int and x['observed_rc']==x['expected_rc'] and x['source_phase'] in ('old','new','integrated','isolated_mixed','integrated_expected_negative'),'Incomplete test record')
 req({'old','new','integrated'}.issubset({x['source_phase'] for x in tr}),'Missing old/new/integrated/phase tests')
 req(any(x['source_phase']=='old' and x['observed_rc']!=0 for x in tr) and all(x['observed_rc']==0 for x in tr if x['source_phase'] in ('new','integrated')),'No exact demonstrated old failure/new pass')
 ac=a['active_constraints'];req(isinstance(ac,list) and ac==sorted(set(ac)) and 'core/core_constraints.sdc' in ac and 'verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl' in ac,'Reviewed transitive timing closure absent')
def test_proof(root,a,l):
 for x in a['test_records']:
  r=readj(existing(root,x['receipt'])); actual=r.get('rc',r.get('exit_code'))
  req(type(actual) is int and actual==x['observed_rc'] and r.get('stop') is None and r.get('error') is None,'Actual regression receipt not expected '+x['receipt'])
  h=r.get('log_sha256',r.get('stdout_sha256'))
  req(h and h==sha(existing(root,x['log'])),'Actual test log identity mismatch '+x['log'])
  src=x['source_hashes'];req(isinstance(src,dict) and src,'Unbound test sources')
  for n,d in src.items():
   old=l['files'].get(n);new=a['replacements'].get(n,{}).get('new_sha256',old)
   req(d in (old,new) if x['source_phase']=='isolated_mixed' else d==(old if x['source_phase']=='old' else new),'Test source hash mismatch '+n+' '+x['source_phase'])
 for n in set(a['replacements']) & FIXTURE_ALLOW:
  req(any(x['source_phase'] in ('new','integrated') and x['source_hashes'].get(n)==a['replacements'][n]['new_sha256'] for x in a['test_records']),'No exact adapted fixture test binding '+n)
 # Every changed RTL path must be exact source-bound in positive/integrated and old evidence.
 for n in set(a['replacements']) & (RTL_ALLOW|{MODE0_ONLY}):
  req(any(x['source_phase'] in ('old','isolated_mixed') and x['source_hashes'].get(n)==l['files'][n] for x in a['test_records']),'No exact old-path test binding '+n)
  req(any(x['source_phase'] in ('new','integrated') and x['source_hashes'].get(n)==a['replacements'][n]['new_sha256'] for x in a['test_records']),'No exact new-path test binding '+n)
 # Exact root engineering source review: actual old full-top lint and native map
 # rather than falsely claiming an old simulated top, and all 13 reviewed hashes.
 rootreview=' _scratch_P010_ROOT_SOURCE_REVIEW/P010_ROOT_SOURCE_REVIEW.json'.strip()
 rr=existing(root,rootreview)
 checksha(rr,'a8e104fa5079dc0047063eb42ab7977f3ef62fb348404b2ead1d6698ecfec4b5')
 review=readj(rr)
 req(review['parent_source_sha256']==ANCESTOR and review['parent_hold_sha256']==a['ancestor_applied_review_sha256'] and review['exact_integrated_input_sha256']=={n:v['new_sha256'] for n,v in a['replacements'].items()} and review['map_only_candidate_review_pass'] is True and review['no_blanket_waivers'] is True and review['fit_authorized'] is False and review['physical_timing_signed_off'] is False and review['release_authorized'] is False,'Actual root semantic review mismatch')
 req(rootreview in a['reset_domain_source_review_proof_files'] and rootreview in a['proof_files'],'Reviewed source evidence not locked')
 # Phase mock has actual structured historical proof, no fabricated rc/log.
 pr='P009/verification/p009_binding_review/proof/PHASE/phase_mock_result.json'
 req(pr in a['phase_context_proof_files'] and a['proof_files'].get(pr)==l['files'][pr.removeprefix('P009/')],'Wrong exact inherited phase proof')
 phase=readj(existing(root,pr))
 req(phase['state']=='PASS_PHASE_CONTROL_MOCK_ONLY_NOT_VENDOR' and phase['source_sha256']==l['files']['core/core_constraints.sdc'],'Phase proof source mismatch')
 req(not (set(a['replacements'])&SDC_ALLOW),'This exact reviewed P010 inherits phase SDC, no added constraints')
 calls={'quartus_map':['uncertainty'],'quartus_fit':['source:docs/SDRAM_p002_candidate.sdc','source:docs/PSRAM_bound.sdc.candidate','source:verification/p009_cdc_candidate.tcl','source:verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl','uncertainty'],'quartus_sta':['source:docs/SDRAM_p002_candidate.sdc','source:docs/PSRAM_bound.sdc.candidate','source:verification/p009_cdc_candidate.tcl','source:verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl','uncertainty'],'quartus_asm':[],None:[]}
 req(len(phase['contexts'])==5 and {z['context'] for z in phase['contexts']}==set(calls),'Phase context census mismatch')
 for z in phase['contexts']:
  req(z['calls']==calls[z['context']] and (z['error'] is None)==(z['context'] in ('quartus_map','quartus_fit','quartus_sta')),'Phase branch result mismatch')
 # Distinguish intentional fixture negatives from actual old RTL negative.
 for x in a['test_records']:
  ph=x['source_phase']
  if ph=='integrated_expected_negative':
   req(x['receipt']=='_scratch_P010_PRELOCK_INTEGRATED_V1/av_sticky_old_sim.json' and x['observed_rc']==1 and x['study']=='integrated','Unexpected integrated negative fixture')
  if ph=='isolated_mixed' and x['observed_rc']!=0:
   req(x['receipt']=='_scratch_P010_AV_RESET_RELEASE_STUDY/board_old_sim.json' and x['observed_rc']==1 and x['study']=='av','Unexpected isolated mixed negative fixture')
 # Stage input binding: native integrated receipts explicitly contain each path
 # hash; source logical path reattachment is checked by basename and exact bytes.
 for x in a['test_records']:
  if x['source_phase'] in ('integrated','integrated_expected_negative'):
   r=readj(existing(root,x['receipt']))
   req(r.get('overlay_binding_sha256')=='e41f9d55410f61f122bfc637c27110d17a3d82b7e88f452e1035bbea123ab4c6','Integrated receipt overlay lock mismatch')
   for n,h in x['source_hashes'].items():
    req(any(Path(f).name.casefold()==Path(n).name.casefold() and dh==h for f,dh in r['input_sha256'].items()),'Integrated source not recorded '+n)
def closure(root,manifest):
 seen=set();sdc=set()
 def walk(n):
  if n in seen:return
  req(n in manifest,'Unfrozen dependency '+n);seen.add(n)
  if n.endswith(('.sdc','.sdc.candidate','.tcl')):sdc.add(n)
  if not n.endswith(('.qsf','.qip','.sdc','.sdc.candidate','.tcl')):return
  for line in existing(root,n).read_text(encoding='utf-8-sig').splitlines():
   line=line.strip()
   if not line or line.startswith('#'):continue
   if n.endswith(('.sdc','.sdc.candidate','.tcl')):
    req(not re.search(r'\b(set_false_path|set_clock_groups|set_multicycle_path|set_disable_timing)\b',line),'Broad timing/reset exception requires STOP '+n)
   m=re.match(r'set_global_assignment\s+-name\s+([A-Z_]*FILE)\s+(.+)',line)
   if m and m[1] in {'VERILOG_FILE','SYSTEMVERILOG_FILE','VHDL_FILE','QIP_FILE','SDC_FILE','MIF_FILE','HEX_FILE','SIP_FILE','SOURCE_TCL_SCRIPT_FILE'}:
    q=re.fullmatch(r'\[file join \$::quartus\(qip_path\) "([^"]+)"\]',m[2])
    if q:dest=(Path(n).parent/q[1]).as_posix()
    else:
     q=re.fullmatch(r'"([^"]+)"|([A-Za-z0-9_./-]+)',m[2]);req(q is not None,'Review new project path '+line);dest=q[1] or q[2]
    walk(dest)
   if re.match(r'^(source|read_sdc)\b',line):
    q=re.fullmatch(r'(?:source|read_sdc)\s+(?:"([^"]+)"|([A-Za-z0-9_./-]+))\s*;?',line);req(q is not None,'Review new timing include '+line);walk(q[1] or q[2])
 walk('ap_core.qsf');req(not (FIXTURE_ALLOW & seen),'Verification fixture entered native synthesis closure');return sorted(sdc)
def verify(root,expected,baseline=None):
 f=existing(root,LOCK);checksha(f,expected);m=readj(f)
 prev,l=ancestor(root.parent,m['ancestor_applied_review_sha256']) if baseline is None else baseline
 req(m['candidate']=='P010' and m['stage']=='PHASE_AWARE_MAP_ONLY' and m['ancestor_sha256']==ANCESTOR and m['map_tool_sha256']==MAP_TOOL,'Wrong lock')
 a_path=existing(root,APPROVAL);checksha(a_path,m['approval_sha256']);a=readj(a_path);approval(a,l)
 req(m['ancestor_applied_review_sha256']==a['ancestor_applied_review_sha256'] and m['replacements']==a['replacements'] and m['active_constraints']==a['active_constraints'] and m['external_timing_gaps']==a['external_timing_gaps'],'Lock/approval contract mismatch')
 for k in TRUE_FIELDS+FALSE_FIELDS:req(m[k] is a[k],'Lock authorization mismatch '+k)
 files(root,m['files'],'P010 locked inputs')
 for n,h in l['files'].items():
  req(m['files'].get(n)==a['replacements'].get(n,{}).get('new_sha256',h),'Unapproved ancestor change '+n)
 for n,x in a['replacements'].items():req(m['files'].get(n)==x['new_sha256'],'Missing approved replacement '+n)
 proof=root/'verification/p010_binding_review/proof';files(proof,a['proof_files'],'P010 raw proof');test_proof(proof,a,l)
 req(closure(root,m['files'])==a['active_constraints'],'Approved timing closure differs from actual syntax')
 q=existing(root,'ap_core.qsf').read_text(encoding='utf-8-sig'); req(len(re.findall(r'(?m)^\s*set_location_assignment\s+',q))==224 and 'NUM_PARALLEL_PROCESSORS 2' in q and 'GENERATE_RBF_FILE OFF' in q and 'PRE_FLOW_SCRIPT_FILE' not in q and 'POST_FLOW_SCRIPT_FILE' not in q,'Project/pin scope changed')
 core=existing(root,'core/core_constraints.sdc').read_text(encoding='utf-8-sig')
 req('if {![info exists ::quartus(nameofexecutable)]}' in core and 'switch -- $::quartus(nameofexecutable)' in core and 'quartus_map {' in core and 'quartus_fit -' in core and 'quartus_sta {' in core and 'default {error' in core,'Explicit fail-closed phase guard absent')
 return m
