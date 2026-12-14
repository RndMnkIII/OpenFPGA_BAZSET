from pathlib import Path
import re,json,hashlib
r=Path(__file__).resolve().parents[1]; v=r/'verification'; o=r/'output_files'
def read(p):
 b=p.read_bytes()
 return b.decode('utf-16' if b[:2] in (b'\xff\xfe',b'\xfe\xff') else 'utf-8',errors='replace').replace('\x00','')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
fit=o/'ap_core.fit.summary'; sta=o/'ap_core.sta.summary'
assert 'Fitter Status : Successful' in read(fit), 'fit not successful'
assert sta.stat().st_mtime>=fit.stat().st_mtime,'stale STA summary'
slacks=[float(x) for x in re.findall(r'^Slack\s*:\s*([-+\d.]+)',read(sta),re.M)]
assert slacks and min(slacks)>=0,('negative or missing slack',slacks)
log=read(v/'quartus_sta.log')
assert 'M77_CDC_MISSING' not in log,'unresolved CDC'
for label in ('fifo_read_gray','fifo_write_gray','controls_payload','audio_payload','mem_address','mem_response','fifo_payload'):
 assert f'M77_CDC_BUNDLE {label} ' in log,f'CDC payload unavailable: {label}'
rpt=read(o/'ap_core.sta.rpt')
assert 'game_pll' in rpt and 'audio_pll' in rpt,'PLL timing missing'
receipt={'build':'P004','timing_pass':True,'min_slack_ns':min(slacks),'reported_slacks':len(slacks),'fit_summary_sha256':sha(fit),'sta_summary_sha256':sha(sta),'scope':'private hardware test candidate; hardware playability unverified'}
(v/'timing_approval.json').write_text(json.dumps(receipt,indent=2))
print('PASS timing gate',receipt)

