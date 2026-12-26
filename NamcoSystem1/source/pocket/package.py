# package.py <Desktop> <romdir>... : multicore TEST zip with ROMs (one instance JSON + .mra + ROM per set)
import os, re, json, glob, zipfile, subprocess, sys, xml.etree.ElementTree as ET
p = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(p)
desk, *romdirs = sys.argv[1:]
rel = os.path.join(root, 'upstream', 'releases'); out_roms = os.path.join(p, 'roms'); os.makedirs(out_roms, exist_ok=True)
table = bytes(int(f'{x:08b}'[::-1], 2) for x in range(256))
halves = {}                                   # MRA variant byte -> (core id, rbf name, bitstream)
for var, cid, h, name in [(1, 0, 'ns1', 'system1'), (2, 1, 'ns86', 'system86')]:
    f = os.path.join(p, 'fpga_' + h, 'output_files', 'ap_core.rbf')
    if os.path.exists(f): halves[var] = (cid, name, open(f, 'rb').read())
assert halves, 'no bitstream built'
A = {"magic": "APF_VER_1"}; C = 'Cores/bazset.NamcoSystem1/'; ASSETS = 'Assets/namcos1/bazset.NamcoSystem1/'
def j(o): return json.dumps(o, indent=2)
files, roms, built, failed, biggest = {}, [], [], [], 0
mras = sorted(glob.glob(os.path.join(glob.escape(rel), '*.mra'))) + sorted(glob.glob(os.path.join(glob.escape(rel), '_alternatives', '*', '*.mra')))
for mra in mras:
    title = os.path.splitext(os.path.basename(mra))[0]
    text = open(mra, encoding='utf-8', errors='replace').read()
    text = re.sub(r'&(?!\w+;|#\d+;)', '&amp;', text)     # upstream Splatterhouse MRAs have a bare &
    fixed = os.path.join(out_roms, 'tmp.mra'); open(fixed, 'w', encoding='utf-8').write(text)
    r = ET.fromstring(text); sn = r.findtext('setname')
    cfg = bytes.fromhex(''.join(next(x for x in r.iter('rom') if x.get('index') == '1').findtext('part').split()))
    if cfg[0] not in halves: continue
    assert len(cfg) == 84, (title, len(cfg))
    sw = r.find('switches'); d = [int(v, 16) for v in sw.get('default').split(',')] if sw is not None else []
    raw = os.path.join(out_roms, sn + '.idx0')
    q = subprocess.run([sys.executable, os.path.join(p, 'mra_to_rom.py'), fixed, *romdirs, raw], capture_output=True, text=True)
    if q.returncode: failed.append(f'{title}: {q.stderr.strip()}'); continue
    img = cfg + bytes(12) + bytes((d + [255] * 4)[:4]) + bytes(28) + open(raw, 'rb').read(); os.remove(raw)
    biggest = max(biggest, len(img))
    dst = os.path.join(out_roms, sn + '.rom'); open(dst, 'wb').write(img)
    roms.append((dst, f'Assets/namcos1/common/{sn}.rom')); built.append(title)
    slots = [{"id": 1, "filename": sn + '.rom'}]
    files[ASSETS + title + '.json'] = j({"instance": {**A, "data_path": "", "data_slots": slots,
        "memory_writes": [], "core_select": {"id": halves[cfg[0]][0], "select": True}}})
    files[ASSETS + title + '.mra'] = text
files[C+'core.json'] = j({"core": {**A, "metadata": {"platform_ids": ["namcos1"], "shortname": "NamcoSystem1",
   "description": "Namco System 1 Multicore", "author": "bazset", "url": "https://github.com/bazset",
   "version": "T08", "date_release": "2026-12-25"},
   "framework": {"target_product": "Analogue Pocket", "version_required": "1.1", "sleep_supported": False,
     "dock": {"supported": True, "analog_output": False}, "hardware": {"link_port": False, "cartridge_adapter": -1}},
   "cores": [{"name": n, "id": i, "filename": n + '.rbf_r'} for i, n, _ in halves.values()]}})
files[C+'video.json'] = j({"video": {**A, "scaler_modes": [
   {"width": 288, "height": 224, "aspect_w": 4, "aspect_h": 3, "rotation": 0, "mirror": 0},
   {"width": 288, "height": 224, "aspect_w": 4, "aspect_h": 3, "rotation": 270, "mirror": 0},
   {"width": 288, "height": 224, "aspect_w": 4, "aspect_h": 3, "rotation": 90, "mirror": 0}],
   "display_modes": [{"id": i} for i in ("0x10", "0x20", "0x30", "0x40", "0xE0", "0xE1")]}})
files[C+'info.txt'] = 'BAZSET Namco System 1 Multicore\nNamco System 1 and System 86. Core by Rodimus, Pocket port by bazset.\n'
files[C+'audio.json'] = j({"audio": A}); files[C+'variants.json'] = j({"variants": {**A, "variant_list": []}})
files[C+'data.json'] = j({"data": {**A, "data_slots": [
   {"name": "Arcade Game", "id": 0, "required": True, "parameters": "0x113", "extensions": ["json"], "address": "", "nonvolatile": False},
   {"name": "ROM", "id": 1, "required": True, "parameters": "0x108", "extensions": ["rom"], "address": "0x00000000",
    "nonvolatile": False, "size_maximum": biggest}]}})
files[C+'input.json'] = j({"input": {**A, "controllers": [{"type": "default", "mappings": [
   {"id": i, "name": n, "key": k} for i, (n, k) in enumerate([("Button 1", "pad_btn_a"), ("Button 2", "pad_btn_b"),
   ("Button 3", "pad_btn_x"), ("Button 4", "pad_btn_y"), ("Coin", "pad_btn_select"), ("Start", "pad_btn_start"),
   ("2P Start", "pad_trig_r"), ("Button 5", "pad_trig_l")])]}]}})
def lst(name, i, addr, opts, default=0, persist=True):
    return {"name": name, "id": i, "type": "list", "enabled": True, "persist": persist, "address": addr,
            "defaultval": default, "options": [{"value": v, "name": n} for n, v in opts]}
offon = [('Off', 0), ('On', 1)]
dial = [(n, v) for v, n in enumerate(['1.0x','0.75x','0.5x','0.25x','0.125x','1.25x','1.5x','2.0x','2.5x','3.0x','3.5x','4.0x','5.0x','6.0x','7.0x','8.0x'])]
files[C+'interact.json'] = j({"interact": {**A, "variables": [], "messages": []}})
files['Platforms/namcos1.json'] = j({"platform": {"category": "Arcade Multi", "name": "Namco System 1 Multicore", "year": 1987, "manufacturer": "Namco"}})
credits = "NamcoSystem1 core (c) 2026 Rodimus, MIT: github.com/RodimusFVC/Arcade-NamcoSystem1_MiSTer\n"
credits += "Chip models include BSD-3-Clause work based on MAME; see the headers in the source.\n\n"
credits += open(os.path.join(root, 'upstream', 'Arcade-NamcoSystem1.sv'), encoding='utf-8').read().split('module emu')[0]
files[C+'LICENSE.txt'] = credits
files[C+'icon.bin'] = open(os.path.join(p, 'brand', 'icon.bin'), 'rb').read()
files['Platforms/_images/namcos1.bin'] = open(os.path.join(p, 'brand', 'platform.bin'), 'rb').read()
out = os.path.join(desk, 'BAZSET_NamcoSystem1_Pocket_T08_TEST_EXPERIMENTAL.zip')
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for n, d in files.items(): z.writestr(n, d)
    for _, name, data in halves.values(): z.writestr(C + name + '.rbf_r', data.translate(table))
    for src, n in roms: z.write(src, n)
with zipfile.ZipFile(out) as z: assert z.testzip() is None
print(out); print(len(built), 'games packaged, largest ROM', biggest); print('\n'.join(failed) or 'none missing')
