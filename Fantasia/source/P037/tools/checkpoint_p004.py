from pathlib import Path
import json,hashlib,datetime
p=Path.cwd();v=p/'verification'
sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
def read(f): return json.loads(f.read_text(encoding='utf-8-sig'))
def tail(f): 
 b=f.read_bytes(); return b.decode('utf-16' if b[:2] in (b'\xff\xfe',b'\xfe\xff') else 'utf-8-sig',errors='replace')
logs={}
for pat in ['session_sim.log','board_protocol_sim.log','apf_board_protocol_sim.log','APF_SPI_SIM.log','physical_top_p002_lint_locked.log','PSRAM_*sim.log','sdram_p002_sim.log','sdram_p002_stopped_reset.log','av_*sim.log','controls_p002*sim.log','rom_builder*parity.log','rom_builder*.log','package_preflight*.log']:
 for f in v.glob(pat):
  if f.is_file():logs[f.name]=sha(f)
receipt=v/'map_once/receipt.json'
a=read(receipt) if receipt.exists() else {'state':'not_started'}
status={'candidate':'P004','parent_p002_verified_simulation':True,'lock_sha256':sha(v/'P004_MAP_SOURCE_LOCK.json'),'current_map':a,'variants':34,'board_modes':9,'physical_model_results':{'PSRAM_bitmap_clocks':1362,'PSRAM_history_transport_previous':3962,'PSRAM_history_transport_current':1109,'native_line_budget':3069,'SDRAM_16bit_write_max_clocks':14,'PSRAM_and_SDRAM_stopped_clock_reset':'passed','APF_FIFO_depth_words':256,'APF_stress_peak_words':52,'APF_board_chain_reloads':3,'rom_parity_all_merged':34},'M10K_capacity':308,'M10K_nominal_estimate':212,'M10K_planning_estimate':222,'fit_verified':False,'timing_verified':False,'hardware_verified':False,'test_pack':False,'test_log_hashes':logs,'next':['review final MAP resource report and mapped clock/CDC bindings','full logical board real-ROM smoke with owned ROM supplied privately','fit and STA only after resource and timing-constraint gates pass','hardware test before public release']}
(v/'P004_STATUS.json').write_text(json.dumps(status,indent=2)+'\n',encoding='utf-8')
print('P004 checkpoint',a.get('state'),'hashed',len(logs),'verification logs')
