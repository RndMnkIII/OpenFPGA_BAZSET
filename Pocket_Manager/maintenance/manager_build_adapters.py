import pathlib,json,zipfile,hashlib,os,re,subprocess,shutil,sys
from urllib.parse import quote
B=pathlib.Path(__file__).resolve().parent
W=B/'pocket_manager_work'; U=W/'upstream'; D=W/'manager'; A=D/'adapters'; A.mkdir(parents=True,exist_ok=True)
Z=B/'audit_release_zips'; R=B/'audit_site_20261213'
commit=subprocess.check_output(['git','-C',str(R),'rev-parse','origin/main'],text=True).strip()
csc=pathlib.Path(os.environ['WINDIR'])/'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
refs=['System.Windows.Forms.dll','System.Drawing.dll','System.IO.Compression.dll','System.IO.Compression.FileSystem.dll','System.Web.Extensions.dll','System.Xml.Linq.dll','System.Net.Http.dll']
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def gitfile(path,out):
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_bytes(subprocess.check_output(['git','-C',str(R),'show',commit+':'+path]))
def cscompile(files,out,manifest,body):
    wrapper=out.with_suffix('.cs')
    wrapper.write_text('using System; using System.IO; public static class ManagerAdapter { public static int Main(string[] a) { try { '+body+'; return 0; } catch(Exception e) { Console.Error.WriteLine(e.Message); return 2; } } }',encoding='utf-8')
    args=[str(csc),'/nologo','/target:exe','/platform:x64','/optimize+','/main:ManagerAdapter','/out:'+str(out)]+['/r:'+x for x in refs]+['/resource:'+str(manifest)+',manifest.json']+[str(x) for x in files]+[str(wrapper)]
    p=subprocess.run(args,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    if p.returncode:raise RuntimeError(p.stdout)
def pick_exe(z,out):
    exe=next(n for n in z.namelist() if n.lower().endswith('.exe'))
    out.write_bytes(z.read(exe))
def ziphash(z,p):return hashlib.sha256(z.read(p)).hexdigest()
entries=[]; errors=[]
for row in json.loads((B/'site_release_zip_audit.json').read_text()):
    cid=row['id']; folder=row['path'].split('/')[0]; p=U/folder
    zp=Z/(cid+'.zip')
    # Gorf was updated during audit.
    if cid=='gorf' and (R/row['path']).exists():zp=R/row['path']
    # compare exact public bytes, using already downloaded release when unchanged
    out=A/(cid+'.exe')
    try:
        z=zipfile.ZipFile(zp)
        coreids=[x['id'] for x in row['cores']]
        plats=sorted(set(t for x in row['cores'] for t in x['metadata']['platform_ids']))
        files=[]
        for n in z.namelist():
            if n.endswith('/'):continue
            if n.startswith(('Cores/','Platforms/','Assets/')) and not n.lower().endswith(('.rom','.zip','.exe','.rbf','.sav')):
                files.append(dict(path=n,sha256=ziphash(z,n),size=z.getinfo(n).file_size))
        mpath=next(iter(p.rglob('manifest.json')),None)
        games=[]; mode='common'; extras=[]
        if cid=='sega_system_1_2':
            mode='sega'; pick_exe(z,out)
            prof=A/'sega_profiles';prof.mkdir(exist_ok=True)
            for n in z.namelist():
                if n.startswith('ROM Builder/profiles/') and n.endswith('.mra'):
                    dst=prof/pathlib.PurePosixPath(n).name;dst.write_bytes(z.read(n))
                    extras.append(dict(path='adapters/sega_profiles/'+dst.name,sha256=sha(dst)))
            for n in z.namelist():
                if n.startswith('Assets/') and n.endswith('.json'):
                    j=json.loads(z.read(n))['instance']; f=j['data_slots'][0]['filename']
                    games.append(dict(title=pathlib.PurePosixPath(n).stem,output='Assets/'+plats[0]+'/common/'+f,archives=[],sha256='',size=0))
        elif cid in ('upl_arcade_collection','diamond_run'):
            mode='upl' if cid.startswith('upl') else 'diamond'
            pick_exe(z,out)
            for n in z.namelist():
                if n.startswith('Assets/') and n.endswith('.json'):
                    j=json.loads(z.read(n))['instance']; f=j['data_slots'][0]['filename']
                    setname=pathlib.PurePosixPath(f).stem
                    games.append(dict(title=pathlib.PurePosixPath(n).stem,output='Assets/'+plats[0]+'/common/'+f,archives=[setname+'.zip'],set=setname,sha256='',size=2260996 if mode=='upl' else 409600))
        elif cid in ('gorf','wizard_of_wor'):
            mode='speech'
            pick_exe(z,out)
            m=json.loads(mpath.read_text(encoding='utf-8-sig'))
            games=[dict(title=m['title'],output=m.get('relative_output',m.get('output')),archives=m['inputs'],sha256=m['reference_sha256']['standard'] if cid=='gorf' else m['sha256'],size=m.get('output_size',m.get('size')))]
        else:
            m=json.loads(mpath.read_text(encoding='utf-8-sig'))
            files_cs=list(mpath.parent.rglob('*.cs'))
            if cid=='bonze_adventure':
                body='var v=Engine.M.variants[Int32.Parse(a[2])]; var paths=System.Linq.Enumerable.ToList(System.Linq.Enumerable.Where(Directory.GetFiles(a[0],"*.zip",SearchOption.TopDirectoryOnly),x=>System.Linq.Enumerable.Contains(v.archives,Path.GetFileName(x),StringComparer.OrdinalIgnoreCase))); if(paths.Count==0)throw new Exception("Missing MAME archives"); var data=Engine.Assemble(v,paths); Engine.Save(Engine.Destination(a[1],v),data)'
            else:
                prefix='MameReferences.AllowDownload=true; ' if cid in ('blood_warrior','b_rap_boys') else ''
                body=prefix+'var v=Engine.M.variants[Int32.Parse(a[2])]; var paths=Engine.Find(a[0],v); var data=Engine.Assemble(v,paths); Engine.Save(Engine.Destination(a[1],v),data)'
            cscompile(files_cs,out,mpath,'using(var sr=new StreamReader(System.Reflection.Assembly.GetExecutingAssembly().GetManifestResourceStream("manifest.json"))) Engine.M=new System.Web.Script.Serialization.JavaScriptSerializer().Deserialize<Manifest>(sr.ReadToEnd()); '+body)
            for v in m['variants']:
                games.append(dict(title=v['title'],output=m['asset_directory']+'/'+v['output'],archives=v['archives'],sha256=v.get('sha256',''),size=v['size']))
        entries.append(dict(id=cid,title=(m['game'] if mode=='common' else row['title']),version=row['cores'][0]['metadata']['version'],url='https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/'+commit+'/'+quote(row['path']),package_sha256=sha(zp),package_size=zp.stat().st_size,core_ids=coreids,platform_ids=plats,files=files,adapter='adapters/'+out.name,adapter_sha256=sha(out),extras=extras,mode=mode,games=games))
        print('OK',cid,len(games),flush=True)
    except Exception as e:
        print('ERROR',cid,str(e)[:2500],flush=True);errors.append(cid)
catalog=dict(schema=1,revision=commit,cores=sorted(entries,key=lambda x:x['title'].casefold()))
(D/'catalogue.json').write_text(json.dumps(catalog,indent=2),encoding='utf-8')
print('RESULT',len(entries),'cores',sum(len(x['games']) for x in entries),'games; errors',errors,flush=True)

