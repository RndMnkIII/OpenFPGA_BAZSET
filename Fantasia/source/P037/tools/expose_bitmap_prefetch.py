from pathlib import Path
import hashlib,json
P=Path.home()/'Desktop/MisterCores/BAZSET/EXPRO02_Pocket/P001'
R=P/'reference/B96'
sha=lambda b:hashlib.sha256(b).hexdigest()
lock=json.loads((R/'SOURCE_LOCK.json').read_text())
path='rtl/fantasia_core.sv'; orig=(R/path).read_bytes()
assert sha(orig)==lock[path]
# Only two new outputs expose the already proven B96 one-line-ahead schedule.
out=orig.replace(b'    output logic [22:0] fb_b_addr,',b'    output logic bitmap_prefetch_valid,\r\n    output logic [7:0] bitmap_prefetch_y,\r\n    output logic [22:0] fb_b_addr,')
if out==orig:raise RuntimeError('port insertion failed')
needle=b'  logic        prep_go;'
assert out.count(needle)==1
out=out.replace(needle,needle+b'\r\n  assign bitmap_prefetch_valid=prep_go;\r\n  assign bitmap_prefetch_y=prep_line[7:0];')
# Name kept stable for module compatibility. Use only this version in future file list.
# Normalize inserted line endings to actual source style.
if b'\r\n' not in orig:out=out.replace(b'\r\n',b'\n')
dest=P/'rtl/fantasia_core_pocket.sv';assert not dest.exists();dest.write_bytes(out)
# Check exact reversibility; no existing functional logic changed.
temp=out.replace(b'    output logic bitmap_prefetch_valid,\n    output logic [7:0] bitmap_prefetch_y,\n',b'').replace(b'    output logic bitmap_prefetch_valid,\r\n    output logic [7:0] bitmap_prefetch_y,\r\n',b'')
temp=temp.replace(b'\n  assign bitmap_prefetch_valid=prep_go;\n  assign bitmap_prefetch_y=prep_line[7:0];',b'').replace(b'\r\n  assign bitmap_prefetch_valid=prep_go;\r\n  assign bitmap_prefetch_y=prep_line[7:0];',b'')
assert temp==orig,'reversible delta check failed'
(P/'verification/CORE_PORT_DELTA.json').write_text(json.dumps({'original_sha':sha(orig),'candidate_sha':sha(out),'scope':'Only expose existing prep_go and prep_line (source row); original game logic and timing untouched.'},indent=2)+'\n')
print('B96 reversible core adaptation',sha(out))
