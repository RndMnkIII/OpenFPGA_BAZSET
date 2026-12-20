from pathlib import Path
from collections import Counter,defaultdict
from datetime import datetime
import argparse,hashlib,json,re,sys,math
EXPECTED='0563215488d10bcae1462a3e823da62ff6207d262384d8ca7e6fb626cf6745c6'
COMPILER='3dfb729af88e2ef6217ec6ea0dbad305485814b84b46610a1cfd41eff5dbcd45'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def read(p):return p.read_text(encoding='utf-8-sig',errors='replace')
def obj(p):return json.loads(read(p))
def ints(x):
 if x is None:return None
 m=re.fullmatch(r'\s*([\d,]+)\s*',str(x))
 return int(m[1].replace(',','')) if m else None
def intpair(x):
 m=re.fullmatch(r'\s*([\d,]+)(?:\s*\(([\d,]+)\))?\s*',x or '')
 return (int(m[1].replace(',','')),int(m[2].replace(',','')) if m[2] else None) if m else (None,None)
def cells(line):return [x.strip() for x in line.strip().strip(';').split(';')]
def table(lines,name):
 # Actual Quartus 17 table rows are semicolon delimited, including empty cells.
 for i,l in enumerate(lines):
  if l.startswith(';') and cells(l)==[name]:
   rows=[]
   for l2 in lines[i+1:]:
    if not l2.strip():break
    if l2.startswith(';'):rows.append(cells(l2))
   return rows
 return []
def kv(rows):
 d={}
 for row in rows:
  if len(row)>=2 and row[0]:d[row[0]]=row[1]
 return d
def dictrows(rows):
 if not rows:return []
 return [dict(zip(rows[0],r)) for r in rows[1:] if len(r)==len(rows[0])]
def standalone_geometry(row):
 # Rectangular M10K geometry estimate; NOT fit or physical allocation.
 # Width/depth modes from Cyclone V handbook; true dual max 20-bit.
 mode=row.get('Mode','').lower()
 geometries=[(8192,1),(4096,2),(2048,5),(1024,10),(512,20)]
 if 'true dual' not in mode:geometries.append((256,40))
 estimates=[]
 for port in ['A','B']:
  dep=ints(row.get('Port '+port+' Depth'));wid=ints(row.get('Port '+port+' Width'))
  if dep is not None and wid is not None and dep>0 and wid>0:
   estimates.append(min(math.ceil(dep/d)*math.ceil(wid/w) for d,w in geometries))
 return max(estimates) if estimates else None
def bucket(name):
 low=name.lower()
 for l,key in [('expro02_pocket_bitmap_burst_cache','bitmap_cache'),('expro02_pocket_apf','apf'),('baz_history_line_sparse','history_line'),('fx68k','cpu'),('expro02_pocket_sdram','sdram'),('expro02_pocket_psram','psram'),('fb_layers','compositor'),('view2','view2'),('spr:','sprite'),('bus68k','cpu_bus'),('oki_m6295','audio'),('fantasia_hiscore','hiscore')]:
  if l in low:return key
 return 'other'
def parse(report,summary):
 lines=read(report).splitlines()
 summ=table(lines,'Analysis & Synthesis Summary')
 main=kv(summ); usage=kv(table(lines,'Analysis & Synthesis Resource Usage Summary'))
 summary_dict=dict((a.strip(),b.strip()) for l in read(summary).splitlines() if ' : ' in l for a,b in [l.split(' : ',1)])
 if main.get('Analysis & Synthesis Status','').startswith('Successful') != summary_dict.get('Analysis & Synthesis Status','').startswith('Successful'):
  raise ValueError('report/summary status inconsistent')
 success=summary_dict.get('Analysis & Synthesis Status','').startswith('Successful')
 # Hierarchy totals are inclusive: own counts in parentheses; never sum inclusive rows.
 hierarchy=[]
 for r in dictrows(table(lines,'Analysis & Synthesis Resource Utilization by Entity')):
  a,aself=intpair(r.get('Combinational ALUTs'))
  q,qself=intpair(r.get('Dedicated Logic Registers'))
  hierarchy.append({'entity':r.get('Entity Name'),'path':r.get('Full Hierarchy Name'),'aluts_total':a,'aluts_self':aself,'registers_total':q,'registers_self':qself,'block_memory_bits_inclusive':ints(r.get('Block Memory Bits')),'dsp_inclusive':ints(r.get('DSP Blocks'))})
 ram=[]
 for r in dictrows(table(lines,'Analysis & Synthesis RAM Summary')):
  name=r.get('Name','');typ=r.get('Type','');size=ints(r.get('Size'))
  r2={'name':name,'bucket':bucket(name),'type':typ,'mode':r.get('Mode'),'logical_bits':size,'port_a_depth':ints(r.get('Port A Depth')),'port_a_width':ints(r.get('Port A Width')),'port_b_depth':ints(r.get('Port B Depth')),'port_b_width':ints(r.get('Port B Width')),'mif':r.get('MIF')}
  r2['standalone_bits_only_blocks']=math.ceil(size/10240) if size else None
  r2['rectangular_geometry_if_M10K']=standalone_geometry(r) if 'm10k' in typ.lower() or typ.upper()=='AUTO' else None
  ram.append(r2)
 groups=defaultdict(lambda:{'logical_instances':0,'logical_bits':0,'forced_M10K_rectangular_estimate':0,'AUTO_as_M10K_rectangular_estimate':0})
 for r in ram:
  g=groups[r['bucket']];g['logical_instances']+=1;g['logical_bits']+=r['logical_bits'] or 0
  if 'm10k' in r['type'].lower():g['forced_M10K_rectangular_estimate']+=r['rectangular_geometry_if_M10K'] or 0
  if r['type'].upper()=='AUTO':g['AUTO_as_M10K_rectangular_estimate']+=r['rectangular_geometry_if_M10K'] or 0
 warnings=[]
 for n,l in enumerate(lines,1):
  # one diagnostic per numbered stdout line; unnumbered vendor terminal counts separate
  m=re.match(r'\s*(Critical Warning|Warning|Error)\s*\((\d+)\):\s*(.+)',l)
  if m:
   level,code,msg=m.groups()
   warnings.append({'report_line':n,'severity':level,'code':int(code),'message':msg,'platform_adapter':bool(re.search(r'(expro02_pocket_|core/core_top\.sv)',msg,re.I))})
 important=[w for w in warnings if w['severity']!='Warning' or re.search(r"can't infer memory|inferred latch|multiple driver|tri-state|clock|timing|PLL|no driver|stuck",w['message'],re.I)]
 pll={}
 for l in lines:
  if l.startswith(';'):
   a=cells(l)
   if len(a)==1 and a[0].startswith('Parameter Settings for User Entity Instance:') and '|altera_pll:' in a[0]:
    params=kv(table(lines,a[0]))
    pll[a[0].split(': ',1)[1]]={k:val for k,val in params.items() if re.search(r'frequency|phase_shift|number_of_clocks|duty_cycle|operation_mode|pll_type|fractional',k)}
 source=dictrows(table(lines,'Analysis & Synthesis Source Files Read'))
 # Failed elaboration may have no usage/ram/entity tables. Never manufacture zero allocations.
 block_bits=ints(usage.get('Total block memory bits')) or ints(summary_dict.get('Total block memory bits'))
 estimate=ints(usage.get('Estimate of Logic utilization (ALMs needed)'))
 if estimate is None:estimate=ints(summary_dict.get('Logic utilization (in ALMs)'))
 actual_map={'ALM_estimate_not_fit':estimate,'block_memory_logical_bits_not_blocks':block_bits,'all_bits_div_10240_ceil':math.ceil(block_bits/10240) if block_bits is not None else None,'ALUTs':ints(usage.get('Combinational ALUT usage for logic')),'dedicated_logic_registers':ints(usage.get('Dedicated logic registers')),'pins_summary':ints(summary_dict.get('Total pins')),'DSP_summary':ints(summary_dict.get('Total DSP Blocks')),'PLL_summary':ints(summary_dict.get('Total PLLs')),'PLL_usage_table':ints(usage.get('Total PLLs')),'M10K_capacity':308,'ALM_capacity':18480,'allocation_basis':'logical mapped estimates only, no fitter result'}
 physical_risk=[]
 if estimate is not None and estimate>18480:physical_risk.append('MAP ALM estimate exceeds 18,480 device capacity; not ready for FIT without resource review')
 if block_bits is not None and block_bits>308*10240:physical_risk.append('mapped logical block bits exceed nominal M10K capacity; actual MLAB/packing needs review')
 if ram and sum(x['forced_M10K_rectangular_estimate'] for x in groups.values())>308:physical_risk.append('forced-M10K standalone rectangle estimate exceeds 308; check packing')
 if success and not (usage and ram and hierarchy):physical_risk.append('expected successful MAP resource tables missing; manual review')
 return {'synthesis_success':success,'report_status':main.get('Analysis & Synthesis Status'),'summary_status':summary_dict.get('Analysis & Synthesis Status'),'map_summary':summary_dict,'map_resource_usage':usage,'map_estimates':actual_map,'resource_risks':physical_risk,'hierarchy_rows':hierarchy,'top_self_ALUTs':sorted([x for x in hierarchy if x['aluts_self'] is not None],key=lambda x:x['aluts_self'],reverse=True)[:15],'top_self_registers':sorted([x for x in hierarchy if x['registers_self'] is not None],key=lambda x:x['registers_self'],reverse=True)[:15],'ram_rows':ram,'ram_grouped':dict(groups) if ram else None,'ram_type_logical_instances':dict(Counter(x['type'] for x in ram)) if ram else None,'pll_requested_parameters':pll,'source_files_read':source,'numbered_diagnostics_count':dict(Counter(w['severity'] for w in warnings)),'warning_codes':dict(Counter(str(w['code']) for w in warnings if 'Warning' in w['severity'])),'important_diagnostics':important,'all_numbered_diagnostics':warnings,'fit_verified':False,'physical_pll_verified':False,'sta_verified':False}
def main():
 ap=argparse.ArgumentParser(description='read terminal locked MAP evidence; no Quartus invocation')
 ap.add_argument('--project-dir',type=Path,default=Path.cwd())
 ap.add_argument('--candidate',default='P006')
 ap.add_argument('--source-sha256',required=True)
 ap.add_argument('--fixture-report',type=Path)
 args=ap.parse_args()
 p=args.project_dir.resolve(); v=p/'verification'
 if args.fixture_report:
  report=args.fixture_report.resolve(); summary=report.with_suffix('.summary')
  result=parse(report,summary)
  result={'state':'PARSER_FIXTURE_ONLY_NOT_EXPRO02_EVIDENCE','fixture_report_sha256':sha(report),**result}
  out=v/'postmap_parser_fixture.json'
 else:
  lock=v/(args.candidate+'_MAP_SOURCE_LOCK.json'); rec=v/'map_once/receipt.json'
  before=sha(rec); receipt=obj(rec)
  if not (receipt.get('state') in ['complete','failed'] and receipt.get('vendor_started') is True and receipt.get('vendor_exit_observed') is True):
   print('NO TERMINAL VENDOR RECEIPT - not parsing MAP report');return 2
  assert receipt['candidate']==args.candidate and receipt['stage']=='MAP' and receipt['source_sha256']==args.source_sha256==sha(lock)
  assert receipt['compiler_sha256']==COMPILER
  assert not receipt['fit_authorized'] and not receipt['assembly_authorized']
  assert all(sha(p/f)==h for f,h in obj(lock)['files'].items())
  report=p/'output_files/ap_core.map.rpt';summary=p/'output_files/ap_core.map.summary'
  start=datetime.fromisoformat(receipt['vendor_started_at']).timestamp()
  assert report.stat().st_mtime>=start-2 and summary.stat().st_mtime>=start-2,'stale output'
  report_hash,summary_hash=sha(report),sha(summary)
  result=parse(report,summary)
  assert (receipt['state']=='complete' and receipt['exit_code']==0)==result['synthesis_success']
  # Successful report source paths must not import unknown user HDL/init outside the exact lock.
  lockfiles=set(obj(lock)['files'])
  unexpected=[]; generated=[]; used=[]
  for row in result['source_files_read']:
   name=row.get('File Name with Absolute Path','')
   if not name:continue
   absfile=Path(name).resolve()
   try:rel=absfile.relative_to(p).as_posix()
   except ValueError:
    if str(absfile).lower().replace('\\','/').startswith('c:/intelfpga_lite/17.0/'):
     continue
    unexpected.append({'path':name,'type':row.get('File Type'),'reason':'outside locked project/compiler'})
    continue
   if rel in lockfiles:used.append(rel)
   elif rel.startswith(('db/','incremental_db/','output_files/')):generated.append(rel)
   else:unexpected.append({'path':name,'type':row.get('File Type'),'reason':'unlocked local dependency'})
  result['source_netlist_locked_files_seen']=sorted(set(used))
  result['source_netlist_generated_files']=sorted(set(generated))
  result['source_netlist_unexpected_files']=unexpected
  if unexpected:result['resource_risks'].append('MAP read unexpected user source; verify source identity before any FIT')
  if result['synthesis_success']:
   for group in ('bitmap_cache','history_line','apf'):
    rows=[r for r in result['ram_rows'] if r['bucket']==group and ('fifo' in r['name'].lower() if group=='apf' else True)]
    if not rows:result['resource_risks'].append('expected block-memory rows absent for '+group+'; inspect distributed-register inference and exact hierarchy names')

  if result['synthesis_success'] and args.candidate=='P006':
   rams=result['ram_rows']
   expectations={
    'bitmap four byte lanes':lambda r:r['bucket']=='bitmap_cache' and r['port_a_depth']==512 and r['port_a_width']==8,
    'history four 10-bit lanes':lambda r:r['bucket']=='history_line' and r['port_a_depth']==64 and r['port_a_width']==10,
    'APF table':lambda r:r['bucket']=='apf' and 'table_words' in r['name'].lower(),
    'APF asset FIFO':lambda r:r['bucket']=='apf' and 'fifo' in r['name'].lower()}
   observed={k:[r for r in rams if fn(r)] for k,fn in expectations.items()}
   result['P006_inference_targets']={k:{'logical_count':len(rs),'expected_count':4 if 'four' in k else 1,'rows':rs} for k,rs in observed.items()}
   for k,entry in result['P006_inference_targets'].items():
    if entry['logical_count']!=entry['expected_count']:
     result['resource_risks'].append('RAM target '+k+' observed '+str(entry['logical_count'])+' rows, expected '+str(entry['expected_count'])+'; examine actual naming/packing before FIT')
  footer=re.search(r'Analysis & Synthesis was successful\.\s+(\d+) errors,\s+(\d+) warnings',read(report))
  if footer:result['vendor_footer_counts']={'errors':int(footer[1]),'warnings':int(footer[2])}
  assert (sha(report),sha(summary),sha(rec))==(report_hash,summary_hash,before),'changed evidence during review'
  result={'state':'TERMINAL_MAP_SUCCESS_ONLY' if result['synthesis_success'] else 'TERMINAL_MAP_FAILURE','candidate':args.candidate,'source_lock_sha256':args.source_sha256,'receipt_sha256':before,'map_report_sha256':report_hash,'map_summary_sha256':summary_hash,'vendor_exit_code':receipt['exit_code'],**result}
  out=v/('postmap_'+args.candidate.lower()+'_review.json')
 out.write_text(json.dumps(result,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')
 print(result['state'])
 print('resource estimates:',json.dumps(result['map_estimates']))
 print('hierarchy rows:',len(result['hierarchy_rows']),'RAM rows:',len(result['ram_rows']),'PLL parameter tables:',len(result['pll_requested_parameters']),'diagnostics:',result['numbered_diagnostics_count'])
 for w in result['important_diagnostics']:
  if w['severity'] in ('Error','Critical Warning'):print(w['severity'],w['code'],w['message'][:240])
 print('full result:',out)
 return 0
if __name__=='__main__':sys.exit(main())
