"""Convert private CPU handshake events into a local replay schedule.
No commands, samples or chip parameters are printed or included in release.
"""
from pathlib import Path
p=Path(__file__).resolve().parent
source=p/'cpu_timing_work/private_cpu_handshake.txt'
events={}
for line in source.read_text().splitlines():
    fields=line.split()
    if not fields: continue
    cycle,kind,val=fields
    cycle=int(cycle)
    record=events.setdefault(cycle,[-1,-1])
    if kind=='S':
        assert record[0]==-1
        record[0]=int(val,16)
    elif kind=='A':
        assert record[1]==-1
        record[1]=int(val.strip("'"))
    else: raise ValueError('unknown event type')
assert events and sum(v[0]>=0 for v in events.values())>0
assert sum(v[1]>=0 for v in events.values())>1
with (p/'private_cpu_replay.txt').open('w') as f:
    for cycle,(cmd,ready) in sorted(events.items()):
        f.write(f'{cycle} {cmd} {ready}\n')
    # 500 ms fixture from first rising edge after reset release.
    f.write('7142857 -1 -1\n')
print('Prepared events:',len(events),'speech pulses:',sum(v[0]>=0 for v in events.values()),'ready edges:',sum(v[1]>=0 for v in events.values()))
