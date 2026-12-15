#!/usr/bin/env python3
"""Generate review-candidate standard MRA files from a vetted direct XML-recipe manifest."""
import argparse
import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path, PurePosixPath


def safe_base(s):
    return isinstance(s, str) and s not in {'', '.', '..'} and not any(c in s for c in ('/', '\\', '\n', '\r', '\x00'))


def generate(manifest_path, out, reviewed_direct):
    if not reviewed_direct:
        raise ValueError('Review builder code first: use --reviewed-direct only if the final output is exactly the XML recipe, without postprocessing.')
    data=json.loads(manifest_path.read_text(encoding='utf-8-sig'))
    if not isinstance(data.get('variants'), list) or not data['variants']:
        raise ValueError('This generator only handles the direct variants[].recipe XML schema; custom builders need a reviewed adapter or disclaimer.')
    dest=data.get('asset_directory')
    if not isinstance(dest,str) or not dest.startswith('Assets/') or '..' in PurePosixPath(dest).parts or '\\' in dest:
        raise ValueError('Missing or unsafe exact Pocket asset_directory')
    if out.exists() and any(out.iterdir()):
        raise ValueError('Output directory must be absent or empty')
    rows=[];files={}
    for item in data['variants']:
        text=item['recipe'];archives=item['archives'];title=item['title'];name=item['output'];size=item['size'];sha=item['sha256'].lower()
        if not archives or not all(safe_base(a) and a.lower().endswith('.zip') and '|' not in a for a in archives):
            raise ValueError(f'{title}: bad archive names')
        if not safe_base(name) or not name.lower().endswith(('.rom','.bin')) or type(size) is not int or size <= 0 or not re.fullmatch('[0-9a-f]{64}',sha):
            raise ValueError(f'{title}: exact output filename/size/hash required')
        if '<!' in text:
            raise ValueError(f'{title}: remove XML declarations/comments/DTD for review before conversion')
        rom=ET.fromstring(text.strip());
        if rom.tag!='rom': raise ValueError(f'{title}: not a direct ROM recipe')
        for node in rom.iter():
            if node.tag not in ('rom','interleave','part'):
                raise ValueError(f'{title}: unsupported recipe operation {node.tag}')
            if node.tag=='interleave':
                if set(node.attrib)!={'output'} or int(node.get('output')) not in (8,16,24,32,64):
                    raise ValueError(f'{title}: unsupported interleave')
            if node.tag=='part':
                if set(node.attrib)-{'name','crc','map','offset','length','repeat'}:
                    raise ValueError(f'{title}: unsupported part attribute')
                if 'name' in node.attrib:
                    chip=PurePosixPath(node.get('name'))
                    if chip.is_absolute() or '..' in chip.parts or '\\' in node.get('name') or not re.fullmatch('[0-9a-fA-F]{8}',node.get('crc','')):
                        raise ValueError(f'{title}: invalid chip reference/CRC')
                    if 'repeat' in node.attrib:
                        raise ValueError(f'{title}: external repeat needs tool-specific qualification')
                else:
                    literal=bytes.fromhex((node.text or '').strip())
                    if not literal: raise ValueError(f'{title}: empty inline part')
                    if 'repeat' in node.attrib and len(literal)!=1:
                        raise ValueError(f'{title}: ambiguous multi-byte repeat; manual qualification required')
                    if len(literal)>16 and len(set(literal))!=1:
                        raise ValueError(f'{title}: nonuniform inline table requires explicit provenance review')
        setname=item.get('setname',Path(archives[0]).stem)
        if not re.fullmatch('[A-Za-z0-9_]+',setname) or setname in files:
            raise ValueError(f'{title}: invalid/duplicate setname; specify unambiguous manifest setname')
        rom.attrib.clear();rom.attrib.update({'index':'0','zip':'|'.join(archives),'md5':'none'})
        root=ET.Element('misterromdescription');ET.SubElement(root,'name').text=title;ET.SubElement(root,'setname').text=setname
        if data.get('publisher'):ET.SubElement(root,'manufacturer').text=data['publisher']
        if data.get('mame_version'):ET.SubElement(root,'mameversion').text=str(data['mame_version']).replace('.','').zfill(4)
        root.append(rom);ET.indent(root,space='  ')
        files[setname]=ET.tostring(root,encoding='unicode',xml_declaration=True)+'\n'
        rows.append((setname,title,', '.join(archives),name,size,sha))
    out.mkdir(parents=True,exist_ok=True)
    for setname,content in files.items():(out/(setname+'.mra')).write_text(content,encoding='utf-8')
    lines=[f'# {data.get("game","BAZSET Pocket core")} — MRA review candidates','', '**Not release-qualified:** generated from the reviewed direct ROM recipe. Complete independent synthetic and real local ROM qualification under the BAZSET MRA standard before distributing in a release ZIP. The existing ROM Builder remains supported.','',f'Use your own matching local archives. Build in a new empty directory with `mra -z /path/to/local/roms -O /path/to/output -o exact-output.rom set.mra`; verify exact size and SHA-256 before copying to `{dest}/`. No ROM data is included.','', '| Recipe | Game | Required ZIPs | Exact output name | Bytes | Expected SHA-256 |','|---|---|---|---|---:|---|']
    for setname,title,archives,name,size,sha in rows:lines.append(f'| [{setname}.mra]({setname}.mra) | {title.replace("|","/")} | {archives} | `{name}` | {size} | `{sha}` |')
    (out/'README.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
    print(f'Generated {len(files)} review candidates; no actual ROM parity claimed.')


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('manifest',type=Path);p.add_argument('output_dir',type=Path);p.add_argument('--reviewed-direct',action='store_true');a=p.parse_args()
    try:generate(a.manifest,a.output_dir,a.reviewed_direct)
    except (ValueError,KeyError,TypeError,OSError,ET.ParseError) as e:p.exit(1,f'FAIL: {e}\n')


if __name__=='__main__':main()
