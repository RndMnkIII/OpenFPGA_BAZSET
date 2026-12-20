"""Build Pocket controller & DIP metadata from frozen B96 MRAs, no ROM data.

Analogue APF (input/interact docs) permits per-primary-asset presets.
Game metadata naming convention: Assets/expro02/common/<MRA title>.bin.
"""
from pathlib import Path
import json
import hashlib
from xml.etree import ElementTree as ET

P = Path(__file__).resolve().parents[1]
DEST = P / 'metadata/controls'
SD = DEST / 'SD_ROOT'
CORE = 'bazset.EXPRO02'
CORE_DIR = SD / 'Cores' / CORE
ASSET_PATH = Path('expro02/common')
BANK_ADDRESSES = (0x10000000, 0x10000004)
def dump(path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, indent=2, ensure_ascii=True)+'\n', encoding='ascii')

def mappings(mode, player):
    # Official APF id/key correspondence; descriptions do not change RTL.
    base = [(0,'Shot','pad_btn_a'), (1,'Shot 2','pad_btn_b'),
            (3,'Pause','pad_btn_y'), (6,'Start','pad_btn_start'),
            (7,'Coin','pad_btn_select')]
    if mode in (7,8,None):
        base.append((2,'Button 3' if mode is not None else 'Shot 3 (if used)','pad_btn_x'))
    if player == 1 and mode not in (7,8):
        base.extend([(4,'Tilt','pad_trig_l'), (5,'Service','pad_trig_r')])
    entries=[dict(id=i,name=n,key=k) for i,n,k in sorted(base)]
    assert len(entries)<=8 and all(len(e['name']) <= 19 for e in entries)
    assert len(set(e['id'] for e in entries)) == len(entries)
    return dict(type='default',mappings=entries)

def input_json(mode):
    return dict(input=dict(magic='APF_VER_1',controllers=[mappings(mode,1),mappings(mode,2)]))

def interact_json(variables):
    assert len(variables)<=16
    assert len(set(v['id'] for v in variables)) == len(variables)
    return dict(interact=dict(magic='APF_VER_1',variables=variables))

masks_tested=0
catalog = json.loads((P/'docs/COMPATIBILITY_TARGETS.json').read_text(encoding='utf-8-sig'))
catalog_by_set={row['setname']:row for row in catalog}
assert len(catalog_by_set)==len(catalog)==34
profiles={}
for file in sorted((P/'reference/B96/mra').glob('*.mra')):
    raw=file.read_bytes()
    m=ET.fromstring(raw)
    setname=m.findtext('setname')
    title=m.findtext('name')
    mode=int(m.find("rom[@index='1']/part").text,16)&15
    assert setname not in profiles
    assert mode <=8
    assert catalog_by_set[setname]['name']==title
    assert catalog_by_set[setname]['board_mode']==mode
    assert catalog_by_set[setname]['mra_sha256'].lower()==hashlib.sha256(raw).hexdigest()
    expected_count=3 if mode in (7,8) else 2
    assert int(m.find('buttons').attrib['count'])==expected_count
    assert m.findtext('joystick')==('8way' if expected_count==3 else '4way')
    src=m.find('switches')
    defaults=[int(x,16) for x in src.get('default').split(',')]
    assert defaults==[0xff,0xff]
    occupied=0
    variables=[]
    fields=[]
    # Schema bits="lo,hi" is the inclusive contiguous MRA field range;
    # entries with single bit just declare that bit. Explicit values override
    # the list order. Preserve all bits not written by an item.
    for dip in src.findall('dip'):
        label=dip.get('name')
        low,*rest=map(int,dip.get('bits').split(','))
        high=rest[0] if rest else low
        assert 0<=low<=high<16 and len(rest)<=1
        assert low//8==high//8, 'cross-bank field needs dedicated split write'
        width=high-low+1
        mask=((1<<width)-1)<<low
        assert not (occupied&mask), f'Overlapping MRA fields {setname}:{label}'
        occupied|=mask
        bank=low//8
        shift=low%8
        field_mask=mask>>(bank*8)
        ids=dip.get('ids').split(',')
        raw_values=dip.get('values')
        values=[int(x,0) for x in raw_values.split(',')] if raw_values else list(range(len(ids)))
        assert len(ids)==len(values)<=16 and len(set(values))==len(values)
        assert all(0<=v<1<<width for v in values)
        assert len(label)<=23 and all(len(x)<=23 for x in ids)
        assert ((defaults[bank]&field_mask)>>shift) in values, 'MRA default missing from choices'
        default_index=values.index((defaults[bank]&field_mask)>>shift)
        options=[dict(name=id_name,value=value<<shift) for id_name,value in zip(ids,values)]
        preserve=(~field_mask)&0xffffffff
        # Check every possible old bank value with every choice, not only FF.
        for old in range(256):
            for option in options:
                new=(old&preserve)|option['value']
                assert (new&field_mask)==option['value']
                assert (new&(~field_mask&255))==(old&(~field_mask&255))
                masks_tested+=1
        # APF list uses the default menu position (see Analogue sample) and
        # an inverted preserve mask. persist disabled for first hardware test.
        var=dict(name=label,id=(low<<4)|width,type='list',enabled=True,
                 persist=False,address=f'0x{BANK_ADDRESSES[bank]:08X}',
                 defaultval=default_index,mask=f'0x{preserve:08X}',options=options)
        variables.append(var)
        fields.append(dict(label=label,bits=[low,high],bank='SWA' if bank==0 else 'SWB',
                           field_mask=f'0x{field_mask:02X}',default_option=ids[default_index],
                           choices=[dict(label=k,raw=v,bank_value=v<<shift) for k,v in zip(ids,values)]))
    # Stable sort by game bit locations; no regional variant inferred from mode.
    variables.sort(key=lambda x:x['id'])
    fields.sort(key=lambda x:x['bits'])
    profile_files={}
    for kind,obj in [('Input',input_json(mode)),('Interact',interact_json(variables))]:
        path=SD/'Presets'/CORE/kind/ASSET_PATH/(title+'.json')
        dump(path,obj)
        profile_files[kind]=path.relative_to(SD).as_posix()
    profiles[setname]=dict(name=title,mode=mode,default='0xFFFF',
                           asset=(Path('Assets')/ASSET_PATH/(title+'.bin')).as_posix(),
                           source_mra_sha256=hashlib.sha256(raw).hexdigest(),
                           files=profile_files,fields=fields)

assert len(profiles)==34
assert set(profiles)==set(catalog_by_set)
assert {v['mode'] for v in profiles.values()}==set(range(9))
assert len({v['asset'].casefold() for v in profiles.values()})==34
dump(CORE_DIR/'input.json',input_json(None))
fallback=[]
for bank,name in enumerate(('Raw SWA DIP byte','Raw SWB DIP byte')):
    fallback.append(dict(name=name,id=bank+1,type='slider_u32',enabled=True,persist=False,
                         address=f'0x{BANK_ADDRESSES[bank]:08X}',defaultval=255,
                         graphical=dict(signed=False,min=0,max=255,adjust_small=1,adjust_large=16)))
dump(CORE_DIR/'interact.json',interact_json(fallback))
dump(DEST/'profiles.json',dict(sets=profiles,mask_rmw_tests=masks_tested))
print(f'PASS controls metadata: {len(profiles)} exact MRA presets, {sum(len(x["fields"]) for x in profiles.values())} fields, {masks_tested} masked RMW checks; all nine modes, FFFF default')
