"""Decode a P008 Berlin Wall report. Never modifies report or ROM."""
from pathlib import Path
import argparse,json,re
def unpack(v,w):
    f=v&255; g=w&255
    return dict(address=f'{v>>8:06X}',function_code=(f>>5)&7,access='read' if f&16 else 'write',
                upper_byte=not bool(f&8),lower_byte=not bool(f&4),work_ram=bool(f&2),
                program_rom=bool(f&1),data=f'{w>>16:04X}',scanline=(w>>8)&255,
                wram_ready=bool(g&64),rom_ready=bool(g&32),dtack_n=bool(g&16),
                as_n=bool(g&8),phi1=bool(g&4),phi2=bool(g&2),interrupt_ack=bool(g&1))
def decode(data):
    if len(data)!=2112:raise ValueError(f'wrong length: {len(data)}; expected 2112')
    shifted=data.startswith((b'ET BW P008 ',b'ET BW P009 ',b'ET BW P010 ',b'ET BW P011 ',b'ET BW P012 ',b'ET BW P013 ')) and data.endswith(b'\0'*4)
    if shifted:data=b'BAZS'+data[:-4]
    s=data.decode('ascii').splitlines()
    if len(s)!=68 or s[0] not in ('BAZSET BW P008 ','BAZSET BW P009 ','BAZSET BW P010 ','BAZSET BW P011 ','BAZSET BW P012 ','BAZSET BW P013 '):raise ValueError('bad P008 header')
    fields=[]
    for line,prefix in zip(s[1:4],['ERR ','META','DATA']):
        if not re.fullmatch(re.escape(prefix)+r'[0-9A-F]{8} {3}',line):raise ValueError('invalid header '+prefix)
        fields.append(int(line[4:12],16))
    fault,meta,val=fields
    reason=(meta>>24)&255; count=(meta>>8)&127; pointer=meta&63
    if reason not in (1,2) or count>64:raise ValueError('unsealed/corrupt report')
    entries=[]
    provenance=[]
    p011=s[0] in ('BAZSET BW P011 ','BAZSET BW P012 ','BAZSET BW P013 ')
    if p011 and count>=32:
        for i in range(8):
            a,b,pc,marker=[int(s[4+4*i+k][20:28],16) for k in range(4)]
            if marker!=0x5354414b:raise ValueError('bad stack marker')
            if a:provenance.append(dict(watched_address=f'{0x20df94+2*(i//2):06X}',previous=bool(i&1),preceding_fetch=f'{pc>>8:06X}',write=unpack(a,b)))
    for i,line in enumerate(s[4:]):
        if i>=count:
            if line.strip():raise ValueError('unexpected nonempty row')
            continue
        if not re.fullmatch(r'[0-9A-F]{8} {4}[0-9A-F]{8}'+(r'[0-9A-F]{8} {3}' if p011 and i<32 else r' {11}'),line):raise ValueError(f'invalid row {i}')
        a,b=int(line[:8],16),int(line[12:20],16)
        row=unpack(a,b);row['row']=i;row['fault_bus_match']=(a,b)==(fault,val);entries.append(row)
    vector=[r['row'] for r in entries if r['address'] in ('00000C','00000E') and r['access']=='read']
    stack=[r['row'] for r in entries if r['work_ram'] and r['access']=='write']
    return dict(version=s[0][10:14],sprite_overrun_count=(meta>>15)&511 if s[0].startswith(('BAZSET BW P009','BAZSET BW P010','BAZSET BW P011','BAZSET BW P012','BAZSET BW P013')) else None,trigger='68000 address exception' if reason==1 else 'manual save',
                stack_write_provenance=provenance,captured_count=count,next_ring_pointer=pointer,fault_bus=unpack(fault,val),
                possible_vector3_reads=vector,work_ram_writes=stack,chronological_bus=entries,
                export_shift_words=1 if shifted else 0,note='Rows show bus activity, not a definitive root cause or exact instruction PC.')
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('report',type=Path);p.add_argument('--out',type=Path);a=p.parse_args()
    result=decode(a.report.read_bytes());out=json.dumps(result,indent=2)
    if a.out:a.out.write_text(out+'\n')
    else:print(out)
