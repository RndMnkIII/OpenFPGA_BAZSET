from pathlib import Path
import re, json, hashlib, struct
root=Path(__file__).resolve().parents[1]
reference=root/'reference'; rtl=root/'rtl'; verification=root/'verification'
rtl.mkdir(exist_ok=True); verification.mkdir(exist_ok=True)
files=['ninjakd2.cpp','nova2001.cpp','xxmissio.cpp']
maps={}; manifest={}
for file in files:
 raw=(reference/file).read_bytes()
 assert raw.startswith(b'// license:BSD-3-Clause')
 manifest[file]={'sha256':hashlib.sha256(raw).hexdigest(),'license':'BSD-3-Clause','source':'https://github.com/mamedev/mame/blob/f34f02505e32c1993c6a782b6814232cbfc74e36/src/mame/upl/'+file}
 text=raw.decode('utf-8')
 for m in re.finditer(r'void\s+\w+::(\w+)\(address_map &map\)\s*\{(.*?)\n\}',text,re.S):
  name,body=m.groups(); rows=[]; parents=[]; mask=65535
  for line in body.splitlines():
   line=line.strip()
   q=re.match(r'map\.global_mask\((0x[0-9a-f]+)\);',line)
   if q:mask=int(q.group(1),16);continue
   q=re.match(r'(\w+)\(map\);',line)
   if q:parents.append(q.group(1));continue
   q=re.match(r'map\((0x[0-9a-f]+),\s*(0x[0-9a-f]+)\)(.*?);',line)
   if not q:
    if line.startswith('map('):raise ValueError(line)
    continue
   lo,hi=int(q.group(1),16),int(q.group(2),16); chain=q.group(3)
   read=bool(re.search(r'\.(?:rom|ram|bankr|portr|r|rw|nopr)\(',chain))
   write=bool(re.search(r'\.(?:ram|w|rw|nopw)\(',chain))
   assert read or write,(name,line)
   rows.append({'min':lo,'max':hi,'read':read,'write':write,'descriptor':chain,'origin':name})
  maps[name]={'source':file,'mask':mask,'parents':parents,'rows':rows}
def flat(name):
 m=maps[name]
 return [r for parent in m['parents'] for r in flat(parent)]+m['rows']
# Base maps are included transitively, not selectable profiles.
profiles=[n for n in maps if n not in ('base_map','ninjakun_shared_map')]
uid=0
for m in maps.values():
 for r in m['rows']:uid+=1;r['route_id']=uid
assert uid<256 and len(profiles)<32
sv=['// SPDX-License-Identifier: BSD-3-Clause','// Original address routing generator; derived solely from MAME 0.289','// hardware address maps. Attribution and license in reference/NOTICE.md.',
'module licensed_upl_route(input wire [4:0] profile,input wire [15:0] address,input wire write_cycle,',
' output reg [7:0] route,output reg [15:0] offset);',' reg [15:0] a;',
' always @* begin','  route=0;offset=0;a=address;','  case(profile)']
for idx,name in enumerate(profiles):
 sv.append(f"   5'd{idx}: begin // {name}")
 if maps[name]['mask']!=65535:sv.append(f"    a=address & 16'h{maps[name]['mask']:04x};")
 for r in flat(name):
  lo,hi=r['min'],r['max'];test=f"a==16'h{lo:04x}" if lo==hi else f"a>=16'h{lo:04x} && a<=16'h{hi:04x}"
  if r['read']!=r['write']:test+= " && write_cycle" if r['write'] else " && !write_cycle"
  sv.append(f"    if({test}) begin route=8'd{r['route_id']};offset=a-16'h{lo:04x};end")
 sv.append('   end')
sv+=['   default: begin end','  endcase',' end','endmodule']
(rtl/'licensed_upl_route.sv').write_text('\n'.join(sv)+'\n')
# Independent dense Python oracle: populate ranges direction-by-direction,
# then enumerate every 16-bit address, including masked I/O aliases.
out=verification/'route_expected.bin'
with out.open('wb') as f:
 for name in profiles:
  dense=[[0]*65536,[0]*65536]
  for r in flat(name):
   for direction,key in enumerate(('read','write')):
    if r[key]:
     for a in range(r['min'],r['max']+1):
      assert dense[direction][a]==0,(name,direction,a)
      dense[direction][a]=(r['route_id']<<16)|(a-r['min'])
  for direction in range(2):
   for address in range(65536):f.write(struct.pack('>I',dense[direction][address&maps[name]['mask']]))
receipt={'reference':manifest,'profiles':[{ 'id':i,'name':n,'source':maps[n]['source'],'mask':maps[n]['mask'],'routes':flat(n)} for i,n in enumerate(profiles)],'unique_routes':uid,'vectors':len(profiles)*2*65536,'rtl_sha256':hashlib.sha256((rtl/'licensed_upl_route.sv').read_bytes()).hexdigest()}
(verification/'address_map_receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
print('Generated',len(profiles),'profiles',uid,'routes',receipt['vectors'],'exhaustive read/write address cases')

