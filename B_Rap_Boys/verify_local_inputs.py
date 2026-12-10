from pathlib import Path
import hashlib,json,sys
root=Path(__file__).resolve().parent
donor=root/'source/B.Rap Boys'
manifest=json.loads((root/'LOCAL_INPUTS.json').read_text())
expected=dict(manifest['game_derived_inputs_not_distributed'])
for rel,value in expected.items():
    f=donor/rel
    if not f.is_file() or hashlib.sha256(f.read_bytes()).hexdigest()!=value:
        sys.exit('Missing or incorrect local initialization: '+rel)
    print('PASS',rel)
print('Local M14 initialization identities match. No content is uploaded.')
