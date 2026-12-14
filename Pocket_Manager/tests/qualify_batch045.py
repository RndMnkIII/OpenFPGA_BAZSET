from pathlib import Path
import subprocess,os,shutil,sys
src=Path(__file__).resolve().parent.parent
root=src.parent
out=src/'tests'/'batch045-fixture';out.mkdir(exist_ok=True)
p=src/'LibraryBrowser.cs';s=p.read_text(encoding='utf-8-sig')
start=s.index(' async Task RunInstall(');next=s.index('  LibraryBatchTrace trace;',start)
s=s[:start]+''' public async Task RunInstall(LibraryCore[] items,bool newestOnly,Dictionary<int,string> fixtureZips=null,CommunitySourceConfig fixtureConf=null){
  if(fixtureZips==null||fixtureConf==null)throw new InvalidOperationException("Qualification fixture only.");
  var conf=fixtureConf;bool auto=conf.authorized&&conf.fetch_after_install;var localFiles=fixtureZips;uint volume=CommunityPresentation.ArtChange.Identity(sd);
'''+s[next:]
start=s.index(' public async Task RunInstall(');t=s[start:].replace('LibraryService.RequireCard(sd,volume,false)','LibraryService.RequireCard(sd,volume,true)').replace('LibraryService.Install(c,sd,log,false','LibraryService.Install(c,sd,log,true').replace('CommunityAssets.Sync(c,sd,conf,log,false','CommunityAssets.Sync(c,sd,conf,log,true')
s=s[:start]+t;fixture=out/'LibraryBrowser.cs';fixture.write_text(s,encoding='utf-8')
files=[p for p in (src/'build_manager.ps1').read_text(encoding='utf-8-sig').split() if p.endswith('.cs')]
refs=['/r:'+n+'.dll' for n in ['System.Windows.Forms','System.Drawing','System.IO.Compression','System.IO.Compression.FileSystem','System.Web.Extensions']]
csc=Path(os.environ['windir'])/'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
exe=out/'BAZSET_Pocket_Manager.exe'
def run(args):subprocess.run([str(a) for a in args],check=True,cwd=out)
run([csc,'/nologo','/target:library','/platform:x64','/optimize+','/out:'+str(exe),*refs,*[fixture if f=='LibraryBrowser.cs' else src/f for f in files]])
test=out/'Batch045.exe'
run([csc,'/nologo','/platform:x64','/out:'+str(test),'/r:'+str(exe),*refs,src/'tests'/'Batch045.cs'])
run([test,src,out])
