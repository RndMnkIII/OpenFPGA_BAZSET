from pathlib import Path
import base64, json, xml.etree.ElementTree as ET
from PIL import Image
here=Path(__file__).resolve().parent
project=here.parents[1]
receipt=json.loads((project/'verification/apf_asset_receipt.json').read_text())
entries=[]
for mra in sorted((project/'tools/mra').glob('*.mra')):
    root=ET.parse(mra).getroot()
    rom=next(n for n in root.findall('rom') if n.get('index')=='0')
    name=root.findtext('setname')
    record=receipt['roms'][name+'.rom']
    entries.append({'title':mra.stem,'output':name+'.rom','archives':rom.attrib['zip'].split('|'),'recipe':ET.tostring(rom,encoding='unicode'),'size':record['bytes'],'sha256':record['sha256']})
assert len(entries)==5
entries.sort(key=lambda x:(x['output']!='turtship.rom',x['title']))
manifest={'game':'Turtle Ship','publisher':'Philko, 1988','core_version':'B01','mame_version':'0.289','asset_directory':'Assets/turtship/common','variants':entries}
(here/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
(here/'logo.jpg').write_bytes(base64.b64decode((here/'logo.b64').read_text()))
im=Image.open(here/'logo.jpg'); im.thumbnail((128,128)); im.save(here/'app.ico',sizes=[(128,128),(64,64),(32,32),(16,16)])
print('Prepared',len(entries),'variants, logo', (here/'logo.jpg').stat().st_size)
