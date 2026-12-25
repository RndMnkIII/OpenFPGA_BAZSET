#!/usr/bin/env python3
"""Multicore test zip (BAZFRAME Pocket standard). Usage: package.py <rbf> <brand.zip> <mra_dir> <zip_dir> <out.zip>"""
import sys, re, json, zipfile, pathlib, xml.etree.ElementTree as ET
here=pathlib.Path(__file__).resolve().parent.parent; sys.path.insert(0,str(here/'tools'))
from build_rom import build
rbf,brand,mdir,zdir,out=map(pathlib.Path,sys.argv[1:6])
C='Cores/bazset.NintendoVS/'; PLAT='nintendovs'; ASSET=f'Assets/{PLAT}/bazset.NintendoVS/'
A={"magic":"APF_VER_1"}; j=lambda k,v: json.dumps({k:{**A,**v}},indent=2)
files={}; games=[]; vertical=[]
for mra in sorted(mdir.glob('*.mra')):
    try: img=build(mra,zdir)
    except (ValueError,OSError) as e: print('SKIP',mra.stem,'-',e); continue
    text=re.sub(r'&(?!\w+;|#)','&amp;',mra.read_text(encoding='utf-8',errors='replace'))
    root=ET.fromstring(text); sn=root.findtext('setname')
    title=re.sub(r'[^A-Za-z0-9 _-]','',mra.stem.replace('&','and')).strip()
    assert sn not in [g[1] for g in games]
    games.append((title,sn))
    if 'vertical' in (root.findtext('rotation') or ''): vertical.append(title)
    files[f'Assets/{PLAT}/common/{sn}.rom']=img
    files[ASSET+title+'.json']=j('instance',{"data_path":"","data_slots":[{"id":16,"filename":sn+'.rom'}],"memory_writes":[]})
    # Pocket ROM recipe beside each instance: header, upstream parts, padding, CRC bytes
    rom=next(r for r in root.findall('rom') if r.get('index')=='0')
    new=ET.Element('rom',index='0',zip=rom.get('zip'),md5='none')
    ET.SubElement(new,'part').text=img[:512].hex(' ')
    for e in list(rom): new.append(e)
    end=len(img)-4
    # length of the upstream stream, from its own parts
    zs=[zipfile.ZipFile(zdir/n) for n in rom.get('zip').split('|') if (zdir/n).exists()]
    size=0
    for p in rom:
        if p.get('name'):
            info=next(i for z in zs for i in z.infolist() if i.CRC==int(p.get('crc'),16))
            off=int(p.get('offset','0'),0); size+=int(p.get('length',str(info.file_size-off)),0)
        else: size+=len(bytes.fromhex(''.join((p.text or '').split())))*int(p.get('repeat','1'),0)
    pad=end-512-size
    if pad: ET.SubElement(new,'part',repeat=str(pad)).text='00'
    ET.SubElement(new,'part').text=img[end:].hex(' ')
    files[ASSET+title+'.mra']=(f'<misterromdescription>\n <!-- Analogue Pocket ROM recipe, BAZSET Nintendo VS. -->\n'
        f' <setname>{sn}</setname>\n {ET.tostring(new,encoding="unicode").strip()}\n</misterromdescription>\n')
files[C+'core.json']=j('core',{"metadata":{"platform_ids":[PLAT],"shortname":"NintendoVS","description":"Nintendo VS. System Multicore",
  "author":"bazset","url":"https://github.com/bazset/OpenFPGA_BAZSET","version":"T02","date_release":"2026-12-25"},
  "framework":{"target_product":"Analogue Pocket","version_required":"1.1","sleep_supported":False,
  "dock":{"supported":True,"analog_output":False},"hardware":{"link_port":False,"cartridge_adapter":-1}},
  "cores":[{"name":"default","id":0,"filename":"bitstream.rbf_r"}]})
size=len(files[f'Assets/{PLAT}/common/{games[0][1]}.rom'])
files[C+'data.json']=j('data',{"data_slots":[
  {"name":"Arcade Game","id":0,"required":True,"parameters":"0x113","extensions":["json"],"address":"0x00000000"},
  {"name":"Game ROM","id":16,"required":True,"parameters":"0x108","extensions":["rom"],"size_exact":size,"size_maximum":size,"address":"0x10000000"}]})
pad_map=[{"id":0,"name":"A","key":"pad_btn_a"},{"id":1,"name":"B","key":"pad_btn_b"},{"id":2,"name":"Start","key":"pad_btn_start"},
  {"id":3,"name":"Coin","key":"pad_btn_select"},{"id":4,"name":"Start 2P","key":"pad_trig_r"}]
files[C+'input.json']=j('input',{"controllers":[{"type":"default","mappings":pad_map},{"type":"default","mappings":pad_map[:4]}]})
mode=lambda r:{"width":256,"height":240,"aspect_w":4,"aspect_h":3,"rotation":r,"mirror":0}
files[C+'video.json']=j('video',{"scaler_modes":[mode(0),mode(270),mode(90)],
  "display_modes":[{"id":x} for x in ("0x10","0x20","0x30","0x40","0xE0","0xE1")]})
files[C+'audio.json']=j('audio',{}); files[C+'variants.json']=j('variants',{"variant_list":[]})
files[C+'interact.json']=j('interact',{"variables":[],"messages":[]})
b=zipfile.ZipFile(brand)
files[C+'icon.bin']=b.read('icon.bin')
info=b.read('info_template.txt').decode().replace('\r\n','\n').replace('{Game Title} ({Manufacturer}, {Year})','Nintendo VS. System (Nintendo, 1984)')
assert '{' not in info, info
files[C+'info.txt']=info
files['Platforms/nintendovs.json']=json.dumps({"platform":{"category":"Arcade Multi","name":"Nintendo VS. System Multicore","manufacturer":"Nintendo","year":1984}},indent=2)
banner=(here/'artwork'/'nintendovs.bin').read_bytes(); assert len(banner)==171930
files['Platforms/_images/nintendovs.bin']=banner
src=here.parent/'src'
lic=("Nintendo VS. System core by RodimusFVC, ported to Analogue Pocket by BAZSET with permission from Rodimus.\n"
     "github.com/RodimusFVC/Arcade-NintendoVS_MiSTer\n\n")
for f in sorted((src/'rtl'/'rodimus').rglob('*')):
    if f.is_file() and f.name.upper().startswith('LICENSE'):
        lic+=f'=== {f.parent.name} ===\n'+f.read_text(encoding='utf-8',errors='replace')+'\n'
files[C+'LICENSE.txt']=lic
rev=bytes(int(f"{i:08b}"[::-1],2) for i in range(256))
files[C+'bitstream.rbf_r']=rbf.read_bytes().translate(rev)
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as z:
    for n,d in files.items(): z.writestr(n,d)
with zipfile.ZipFile(out) as z:
    assert z.testzip() is None
# every recipe must reproduce its ROM
import tempfile
with tempfile.TemporaryDirectory() as t:
    for title,sn in games:
        r=ET.fromstring(files[ASSET+title+'.mra']).find('rom'); zs=[zipfile.ZipFile(zdir/n) for n in r.get('zip').split('|') if (zdir/n).exists()]
        d=bytearray()
        for p in r:
            if p.get('name'):
                h=next(z.read(i) for z in zs for i in z.infolist() if i.CRC==int(p.get('crc'),16)); off=int(p.get('offset','0'),0)
                d+=h[off:off+int(p.get('length',str(len(h))),0)]
            else: d+=bytes.fromhex(''.join((p.text or '').split()))*int(p.get('repeat','1'),0)
        assert bytes(d)==files[f'Assets/{PLAT}/common/{sn}.rom'],title
print('games',len(games),'vertical',vertical,'recipes verified')
