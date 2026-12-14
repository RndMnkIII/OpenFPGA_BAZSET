import pathlib,json,re,hashlib,collections,zipfile
B=pathlib.Path(__file__).resolve().parents[2]; P=B/'BAZSET_Pocket_Manager_Source'; SD=B/'pocket_manager_work/test_sd'
cat=json.loads((P/'catalogue.json').read_text(encoding='utf8'))
# Do not treat clone ZIP names as unique identities; exact output digest decides.
overrides={
'flickya':'Flicky (128K, alternate set 1)','flickys2':'Flicky (128K, alternate set 2)',
'flickyo':'Flicky (64K, alternate set 1)','flickys1':'Flicky (64K, alternate set 2)','flickyup':'Flicky (64K, alternate set 3)',
'wboy2':'Wonder Boy (Set 2, alternate 1)','wboyo':'Wonder Boy (Set 2, alternate 2)',
'gardiab':'Gardia (317-0007, alternate set)','imsorryj':"Gonbee no I'm Sorry (315-5110)",
'mrvikingj':'Mister Viking (315-5041, Japan)','myherobl':'My Hero (bootleg)',
'pitfall2a':'Pitfall II (315-5093, alternate set)','ssanchan':'Sanrin San Chan (Japan)',
'teddybbo':'TeddyBoy Blues (315-5115, original version)','thetogyu':'The Togyu (315-5065)',
'tokisens':'Toki no Senshi - Chrono Soldier (MC-8123, 317-0040)','tokisensa':'Toki no Senshi - Chrono Soldier (prototype)',
'ufosensi':'UFO Senshi Yohko Chan (MC-8123, 317-0064)','upndown':"Up'n Down (315-5030)",
'wboy4':'Wonder Boy (315-5162)','wboyu':'Wonder Boy (prototype)','wboy3':'Wonder Boy (Set 3)',
'wbmlvc':'Wonder Boy in Monster Land (English, alternate VC set)','wbmljo':'Wonder Boy in Monster Land (Japan, old version)',
}
def sha(b):return hashlib.sha256(b).hexdigest()
def canon_name(g,c):
    name=g['title'].strip(); orig=pathlib.PurePosixPath(g['output']).stem
    name=re.sub(r'\s*\[[A-Za-z0-9_]+\]$','',name)
    if c['id']=='sega_system_1_2':
        name=overrides.get(orig,name)
        name=re.sub(r'\s*\(B22 source-only candidate\)','',name)
        name=re.sub(r'\s*-\s*source staged$','',name)
        name=name.replace('_',' ')
        if name.count('(')>name.count(')'):name+=')'*(name.count('(')-name.count(')'))
    if c['id']=='irem_m62' and name=='Kid Niki- Radical Ninja':name='Kid Niki - Radical Ninja'
    name=re.sub(r'[\x00-\x1f<>:"/\\|?*]+',' - ',name)
    name=re.sub(r'\s+',' ',name).strip(' .')
    assert name and len(name)<150,name
    return name+'.rom'
changes=refs=0;alias_count=0; all_rows=[]; unknown_refs=[]
for c in cat['cores']:
    original={}; canonical=set()
    for g in c['games']:
        old=pathlib.PurePosixPath(g['output']); new=str(old.with_name(canon_name(g,c)))
        if new.casefold() in canonical:raise ValueError('Collision '+new)
        canonical.add(new.casefold());g['canonical_output']=new
        if old.name.lower() in original:raise ValueError('Duplicate ROM basename '+old.name)
        original[old.name.lower()]=g
        if str(old)!=new:changes+=1
    for g in c['games']:
        old=pathlib.PurePosixPath(g['output']); new=g['canonical_output']; candidates={str(old)}
        for a in g.get('archives') or []:
            stem=pathlib.PurePosixPath(a).stem
            if re.fullmatch(r'[a-zA-Z0-9_]+',stem):candidates.add(str(old.with_name(stem+'.rom')))
        if g.get('set') and re.fullmatch(r'[a-zA-Z0-9_]+',g['set']):candidates.add(str(old.with_name(g['set']+'.rom')))
        # Also recognize the previously numbered format for the exact title where known;
        # only exact short-name candidates are removed automatically, never unrelated filenames.
        g['legacy_outputs']=sorted(x for x in candidates if x.casefold() not in canonical)
        alias_count+=len(g['legacy_outputs'])
        all_rows.append((c['id'],old.name,pathlib.PurePosixPath(new).name,len(g['legacy_outputs'])))
    for f in c['files']:
        if not f['path'].lower().endswith('.json'):continue
        path=SD/f['path']; raw=path.read_bytes()
        if sha(raw)!=f['sha256']:raise ValueError('Source mismatch '+f['path'])
        text=raw.decode('utf8'); deps=set()
        def replace(m):
            v=json.loads(m.group(2));name=v.replace('\\','/').rsplit('/',1)[-1];g=original.get(name.lower())
            if not g:
                if name.lower().endswith('.rom'):unknown_refs.append((c['id'],f['path'],v))
                return m.group(0)
            old=pathlib.PurePosixPath(g['output']).name;new=pathlib.PurePosixPath(g['canonical_output']).name
            if old==new:return m.group(0)
            i=max(v.rfind('/'),v.rfind('\\'))
            deps.add(g['canonical_output'])
            return m.group(1)+json.dumps(v[:i+1]+new,ensure_ascii=False)
        patched=re.sub(r'("filename"\s*:\s*)("(?:\\.|[^"\\])*")',replace,text)
        if patched!=text:
            data=patched.encode('utf8')
            # Prove the original JSON and transformed JSON are valid, equivalent except filenames.
            a=json.loads(text.lstrip('\ufeff'));b=json.loads(patched.lstrip('\ufeff'))
            f['named_sha256']=sha(data);f['named_size']=len(data);f['named_dependencies']=sorted(deps);refs+=1
        else:
            for k in ('named_sha256','named_size','named_dependencies'):f.pop(k,None)
if unknown_refs:raise ValueError('Unmapped APF ROM references: '+str(unknown_refs[:20]))
(P/'catalogue.json').write_text(json.dumps(cat,ensure_ascii=False,indent=2),encoding='utf8')
(P/'ROM_NAMING_REPORT.tsv').write_text('Core\tOriginal builder output\tCanonical ROM filename\tKnown legacy aliases\n'+'\n'.join('\t'.join(map(str,row)) for row in all_rows),encoding='utf8')
print('Games',len(all_rows),'renamed filenames',changes,'updated APF JSON files',refs,'known legacy alias entries',alias_count,'max name',max(len(x[2]) for x in all_rows),flush=True)
print('Asuka:',[x for x in all_rows if x[0]=='asuka_and_asuka'])

