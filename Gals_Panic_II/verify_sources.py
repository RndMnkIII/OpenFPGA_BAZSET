import hashlib,json,pathlib
p=pathlib.Path(__file__).resolve().parent
bad=[]
for n,h in json.loads((p/'SOURCE_SHA256.json').read_text()).items():
    f=p/'source'/n
    if not f.is_file() or hashlib.sha256(f.read_bytes()).hexdigest()!=h: bad.append(n)
print('Verified published source hashes' if not bad else 'Mismatches: '+str(bad))
missing=[n for n,h in json.loads((p/'LOCAL_DEPENDENCIES_SHA256.json').read_text()).items() if not (p/'source'/n).is_file() or hashlib.sha256((p/'source'/n).read_bytes()).hexdigest()!=h]
print('Unrestored local build dependencies:',len(missing))
raise SystemExit(bool(bad))
