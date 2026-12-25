"""P011 narrow history-drain readiness source successor: MAP-only guard."""
from pathlib import Path
import hashlib,json,re,importlib.util
ANCESTOR='d54ca61ad2be139562c083743dc62a3c58a174504586455ea334172c6e55c1f3'
ANCESTOR_APPROVAL='c51730ef5f1c695aae50b7e3721331114774322e32352242d9534daebec79017'
BASE_RECEIPT='66687ff363a54c5df6bedfc254f1fa98ec57d44a58e1159bcfbede5592743195'
HOLD='5014eb287f5a99dcbee48dea22054af12f6654da0f1c4833c1459feb6dc6e1ae'
MAP_RECEIPT='d268ce2f45b5783d7d1d121cb403b4adca5580f87756a29b77c5e8d4bbce905f'
MAP_PROFILE='1eb3163a4b356bed86e97cd3467adcec4c399869f4ce8d0d3c2a8fcf424fbffd'
MAP_TOOL='3dfb729af88e2ef6217ec6ea0dbad305485814b84b46610a1cfd41eff5dbcd45'
OLD_GUARD='4c45d71d20923543486fbace663e5b7f0fd1d69840e5b55ded03967115c2bf8c'
ANCESTOR_LOCK='verification/P010_MAP_SOURCE_LOCK.json'
ANCESTOR_HOLD='verification/P010_POSTMAP_BASE_HOLD_REVIEW.json'
LOCK='verification/P011_MAP_SOURCE_LOCK.json'
APPROVAL='verification/p011_binding_review/P011_SOURCE_MAP_APPROVAL.json'
RTL_ALLOW={'rtl/expro02_pocket_psram_history_bridge.sv','rtl/expro02_pocket_memory_fabric.sv','rtl/expro02_pocket_board.sv','rtl/expro02_pocket_session.sv'}
# Exact named fixtures, no wildcard. Manifest may use only demonstrated subset.
FIXTURE_ALLOW={'verification/tb_session.sv','verification/tb_psram_history_range.sv','verification/tb_psram_fabric.sv','verification/tb_memory_fabric.sv','verification/tb_memory_fabric_initial.sv','verification/tb_memory_fabric_retry.sv'}
TRUE_FIELDS=('all_changes_reviewed','history_drain_status_only_review_pass','functional_history_busy_and_acceptance_unchanged','functional_asset_admission_and_raw_safety_unchanged','exact_old_negative_regression_demonstrated','exact_new_positive_regression_pass','exact_integrated_source_lint_pass','exact_integrated_behavior_regressions_pass','unchanged_timing_constraints_verified','no_blanket_reset_or_CDC_waiver','fresh_native_map_required','fresh_postmap_base_active_required','map_authorized')
FALSE_FIELDS=('new_mapped_names_proven','base_graph_pass','active_constraints_verified','fit_authorized','sta_authorized','assembly_authorized','release_authorized','hardware_verified','physical_timing_signed_off','external_board_window_qualified')
def req(c,m):
 if not c:raise RuntimeError(m)
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
def readj(f):
 def pair(xs):
  d={}
  for k,v in xs:req(k not in d,'Duplicate JSON key '+k);d[k]=v
  return d
 return json.loads(f.read_text(encoding='utf-8-sig'),object_pairs_hook=pair)
def existing(base,n):
 req(isinstance(n,str) and n and not n.startswith('/') and '\\' not in n and ':' not in n and all(x not in ('','.','..') for x in n.split('/')),'Unsafe relative path '+str(n))
 f=base/n;req(f.is_file() and not f.is_symlink() and f.resolve().is_relative_to(base.resolve()),'Missing/nonlocal '+n);return f
def checksha(f,h):req(isinstance(h,str) and re.fullmatch('[0-9a-f]{64}',h) and f.is_file() and sha(f)==h,'Missing/digest mismatch '+str(f))
def files(base,d,label):
 req(isinstance(d,dict) and d and len({n.casefold() for n in d})==len(d),label+' missing or case collision')
 for n,h in d.items():checksha(existing(base,n),h)
def ancestor(parent):
 p=parent/'P010';f=existing(p,ANCESTOR_LOCK);checksha(f,ANCESTOR);l=readj(f)
 req(len(l['files'])==1153 and l['approval_sha256']==ANCESTOR_APPROVAL and l['target']=='5CEBA4F23C8','Ancestor lock mismatch')
 # Reuse exact immutable previous verifier after verifying its hash.
 g=existing(p,'tools/p010_common.py');checksha(g,OLD_GUARD)
 spec=importlib.util.spec_from_file_location('p010_exact_ancestor_guard',g)
 mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
 req(mod.verify(p,ANCESTOR)==l,'Previous exact full source/proof verification failed')
 for n,h in [(ANCESTOR_HOLD,HOLD),('verification/map_once/receipt.json',MAP_RECEIPT),('verification/mapped_base_active_once/receipt.json',BASE_RECEIPT),('verification/postmap_p010_independent_profile_review.json',MAP_PROFILE)]:checksha(existing(p,n),h)
 r=readj(existing(p,ANCESTOR_HOLD))
 req(r['source_sha256']==ANCESTOR and r['map_receipt_sha256']==MAP_RECEIPT and r['base_diagnostic_receipt_sha256']==BASE_RECEIPT and r['base_diagnostic_exit_code']==3 and r['status_forbidden_raw_count']==1 and r['forbidden_path']['setup_slack_ns']==.992 and r['forbidden_path']['hold_slack_ns']==-2.941 and r['active_entered'] is False and r['fit_held'] is True and r['fit_authorized'] is False and r['release_authorized'] is False,'Ancestor HOLD exact reason mismatch')
 # Verify actual archived evidence and mapped DB inventory (read-only).
 files(p,r['evidence_files'],'P010 failed BASE native evidence');files(p,r['map_database_files'],'P010 predecessor mapped DB')
 return p,l,mod
def approval(a,l):
 req(a['candidate']=='P011' and a['stage']=='PHASE_AWARE_MAP_ONLY' and a['approved_by'].strip(),'Wrong approval scope')
 req(a['ancestor_sha256']==ANCESTOR and a['ancestor_map_receipt_sha256']==MAP_RECEIPT and a['ancestor_base_receipt_sha256']==BASE_RECEIPT and a['ancestor_hold_review_sha256']==HOLD,'Wrong P010 exact checkpoint')
 req(a['external_timing_gaps']==l['external_timing_gaps'] and a['active_constraints']==l['active_constraints'] and a['host_reserve_gib']==8 and a['provisional_budget_gib']==1.75,'Timing/host scope changed')
 for k in TRUE_FIELDS:req(a[k] is True,'Missing reviewed '+k)
 for k in FALSE_FIELDS:req(a[k] is False,'Forbidden privilege or premature claim '+k)
 d=a['replacements'];proof=a['proof_files'];req(set(d)&RTL_ALLOW==RTL_ALLOW and set(d)<=RTL_ALLOW|FIXTURE_ALLOW,'P011 exact 4 RTL and named fixtures only')
 req(isinstance(proof,dict) and proof,'Missing evidence')
 req(a['adapted_fixture_paths']==sorted(set(d)&FIXTURE_ALLOW),'Fixture list mismatch')
 for n,x in d.items():
  req(x['old_sha256']==l['files'].get(n) and x['new_sha256']!=x['old_sha256'] and re.fullmatch('[0-9a-f]{64}',x['new_sha256']),'Wrong delta '+n)
  req(x['reviewed_by'].strip() and x['source_delta_review_pass'] is True and x['minimal_scope_review_pass'] is True,'Path not reviewed '+n)
  req(x['issue_scope']==('HISTORY_DRAIN_STATUS_ONLY' if n in RTL_ALLOW else 'VERIFICATION_FIXTURE_PORT_ADAPTATION'),'Wrong change scope '+n)
  if n in FIXTURE_ALLOW:req(x['verification_only'] is True and x['testbench_port_list_review_pass'] is True,'Fixture adaptation not verified '+n)
  for k in ('source_diff_proof_files','source_review_proof_files','test_proof_files'):
   req(isinstance(x[k],list) and x[k] and all(z in proof for z in x[k]),'Missing named proof '+n+' '+k)
 for k in ('independent_source_review_proof_files','integrated_regression_proof_files','integrated_lint_proof_files','ancestor_hold_proof_files','unchanged_phase_proof_files','status_drain_negative_positive_proof_files'):
  req(isinstance(a[k],list) and a[k] and all(z in proof for z in a[k]),'Missing approved evidence '+k)
 # No new ROM, executables, simulation binary, native build DB or payload in proof.
 for n in proof:
  req(Path(n).suffix.lower() not in ('.zip','.7z','.rar','.bin','.rom','.rbf','.vvp','.exe','.sof','.pof','.mif','.hex') and not re.search(r'(^|/)(db|incremental_db|output_files)/',n,re.I),'Unapproved proof payload '+n)
 tr=a['test_records'];req(isinstance(tr,list) and tr,'No actual bounded test records')
 req({'old','new','integrated','old_lint'}.issubset({x['source_phase'] for x in tr}),'Missing real old/new/integrated and predecessor lint evidence')
 for x in tr:
  req(x['receipt'] in proof and x['log'] in proof and type(x['expected_rc']) is int and x['expected_rc']==x['observed_rc'] and x['source_phase'] in ('old','new','integrated','old_lint','integrated_expected_negative','isolated_mixed'),'Wrong test record')
 req(any(x['source_phase']=='old' and x['observed_rc']!=0 for x in tr) and all(x['observed_rc']==0 for x in tr if x['source_phase'] in ('new','integrated','old_lint')),'No old-negative versus new-positive proof')
def test_proof(root,a,l):
 # Every actual stage must be tied to receipt + log + exact logical source path
 # hashes (raw producing source binding must be locked, not invented markers).
 for x in a['test_records']:
  r=readj(existing(root,x['receipt']));actual=r.get('rc',r.get('exit_code'))
  req(type(actual) is int and actual==x['observed_rc'] and r.get('expected',actual)==actual and r.get('stop') is None and r.get('error') is None,'Unexpected actual stage '+x['receipt'])
  req(r.get('log_sha256',r.get('stdout_sha256'))==sha(existing(root,x['log'])),'Changed actual log '+x['log'])
  reserve=r.get('reserve_bytes',r.get('runtime_floor_bytes',0))
  req(r.get('samples',0)>0 and 0<r.get('peak_job_memory',0)<=r.get('cap_bytes',0) and reserve>=8589934592 and min(r.get('min_available_physical',0),r.get('min_available_commit',0))>=reserve,'Incomplete bounded resource evidence '+x['receipt'])
  req(isinstance(x['source_hashes'],dict) and x['source_hashes'] and x['source_binding_proof'] in a['proof_files'],'Stage source binding absent '+x['receipt'])
  binding=existing(root,x['source_binding_proof'])
  # Specific source hash must actually appear in a raw producing-study binding
  # or recorded receipt. Semantic linkage is explicitly root-approved.
  binding_text=binding.read_text(encoding='utf-8-sig',errors='replace').lower()
  for n,h in x['source_hashes'].items():
   old=l['files'].get(n);new=a['replacements'].get(n,{}).get('new_sha256',old)
   phase=x['source_phase'];req(h in (old,new) if phase=='isolated_mixed' else h==(old if phase in ('old','old_lint') else new),'Stage source identity mismatch '+n)
   req(h in binding_text or h in json.dumps(r).lower(),'Raw binding does not attest '+n)
  if x['source_phase']=='integrated_expected_negative':req(actual!=0 and x.get('fixture_negative_reason','').strip(),'Must distinguish negative fixture from old RTL')
 for n in a['replacements']:
  req(any(x['source_phase'] in ('new','integrated') and x['source_hashes'].get(n)==a['replacements'][n]['new_sha256'] for x in a['test_records']),'No actual new path proof '+n)
  if n in RTL_ALLOW:req(any(x['source_phase'] in ('old','old_lint','isolated_mixed') and x['source_hashes'].get(n)==l['files'][n] for x in a['test_records']),'No old input proof '+n)
 for n in a['ancestor_hold_proof_files']:
  if n.endswith('P010_POSTMAP_BASE_HOLD_REVIEW.json'):
   checksha(existing(root,n),HOLD);break
 else:raise RuntimeError('Exact P010 HOLD evidence missing')
def verify(root,expected,baseline=None):
 f=existing(root,LOCK);checksha(f,expected);m=readj(f)
 prev,l,old=ancestor(root.parent) if baseline is None else baseline
 req(m['candidate']=='P011' and m['stage']=='PHASE_AWARE_MAP_ONLY' and m['ancestor_sha256']==ANCESTOR and m['ancestor_hold_review_sha256']==HOLD and m['map_tool_sha256']==MAP_TOOL and m['map_profile_comparator_sha256']==MAP_PROFILE,'Wrong source lock')
 af=existing(root,APPROVAL);checksha(af,m['approval_sha256']);a=readj(af);approval(a,l)
 req(m['replacements']==a['replacements'] and m['active_constraints']==a['active_constraints'] and m['external_timing_gaps']==a['external_timing_gaps'],'Lock/approval mismatch')
 for k in TRUE_FIELDS+FALSE_FIELDS:req(m[k] is a[k],'Lock authority mismatch '+k)
 files(root,m['files'],'P011 locked inputs')
 for n,h in l['files'].items():req(m['files'].get(n)==a['replacements'].get(n,{}).get('new_sha256',h),'Unapproved ancestor input '+n)
 proof=root/'verification/p011_binding_review/proof';files(proof,a['proof_files'],'Exact bound study proof');test_proof(proof,a,l)
 req(old.closure(root,m['files'])==l['active_constraints'],'Unchanged timing closure differs')
 # Existing QSF/QIP and active synthesis list unchanged; verify no adapted fixture
 # occurs in the exact old full-top active HDL list.
 active=set(existing(root,'verification/physical_top_p002_files.f').read_text().splitlines())
 req(not active&FIXTURE_ALLOW and RTL_ALLOW<=active,'Fixture entered source closure or expected RTL absent')
 q=existing(root,'ap_core.qsf').read_text(encoding='utf-8-sig')
 req(len(re.findall(r'(?m)^\s*set_location_assignment\s+',q))==224 and 'NUM_PARALLEL_PROCESSORS 2' in q and 'GENERATE_RBF_FILE OFF' in q and 'PRE_FLOW_SCRIPT_FILE' not in q and 'POST_FLOW_SCRIPT_FILE' not in q,'Pin/project scope changed')
 return m
