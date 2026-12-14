// BAZSET Pocket Manager - public preview; no game ROMs included.
using System;
using System.IO;
using System.IO.Compression;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Security.Cryptography;
using System.Diagnostics;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using System.Drawing;
using System.Web.Script.Serialization;

public class Game { public string title, output, sha256, set, canonical_output; public string[] archives,legacy_outputs; public long size; }
public class Item { public string path, sha256, named_sha256; public long size,named_size; public string[] named_dependencies; }
public class Core { public string id,title,version,url,package_sha256,adapter,adapter_sha256,mode,release_date,studio,description,artwork_url,artwork_sha256,preview_status,known_issues; public bool IsPreview(){return !String.IsNullOrWhiteSpace(preview_status);} public long package_size,artwork_size; public string[] core_ids,platform_ids; public Item[] files,extras; public Game[] games; }
public class Catalog { public int schema; public string revision,generated_at; public Core[] cores,previews; public IEnumerable<Core> Entries(){return cores.Concat(previews??new Core[0]);} }
public class RomIssue {public string core,title,expected,found,absent,reason;public override string ToString(){return core+" - "+title+"\r\n  Expected MAME ZIPs: "+expected+"\r\n  Found by name: "+found+"\r\n  Not found by name: "+absent+"\r\n  Builder result: "+reason+"\r\n";}}
public class Result { public List<RomIssue> romIssues=new List<RomIssue>(); public int cores, games, missing, errors, unchanged, copied, renamed, removed, conflicts; }
public static class Manager {
 public static string Home=AppDomain.CurrentDomain.BaseDirectory;
 public static string Data=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"BAZSET","PocketManager");
 public static string CatalogUrl="https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager/catalogue.json";
 public static bool NetworkDisabled=false;
 public static string AdapterBase="https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager/";
 public static string Hash(string p) {using(var f=File.OpenRead(p))using(var h=SHA256.Create())return BitConverter.ToString(h.ComputeHash(f)).Replace("-","").ToLowerInvariant();}
 public static bool Match(string p,string hash) {return File.Exists(p)&&!String.IsNullOrEmpty(hash)&&String.Equals(Hash(p),hash,StringComparison.OrdinalIgnoreCase);}
 static JavaScriptSerializer Json(){return new JavaScriptSerializer{MaxJsonLength=Int32.MaxValue,RecursionLimit=100};}
 public static Catalog Load(string path) {var c=Json().Deserialize<Catalog>(File.ReadAllText(path));if(c==null||c.schema!=1||c.cores==null||c.cores.Length==0)throw new Exception("Unsupported or empty catalogue.");var ids=new HashSet<string>(StringComparer.OrdinalIgnoreCase);if(c.cores.Any(k=>k==null||k.IsPreview())||(c.previews??new Core[0]).Any(k=>k==null||!k.IsPreview()))throw new Exception("Invalid preview classification.");foreach(var k in c.Entries()){if(k==null||String.IsNullOrWhiteSpace(k.id)||!System.Text.RegularExpressions.Regex.IsMatch(k.id,"^[a-zA-Z0-9_-]+$")||!ids.Add(k.id))throw new Exception("Invalid or duplicate catalogue ID.");CatalogueArtwork.Validate(k);if(k.files==null||k.games==null||k.core_ids==null||k.platform_ids==null||!k.url.StartsWith("https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/")||!k.adapter.StartsWith("adapters/")||k.package_sha256.Length!=64||k.adapter_sha256.Length!=64)throw new Exception("Invalid catalogue entry: "+k.id);RomNames.Validate(k);}return c;}
 public static void Download(string url,string dest) {if(NetworkDisabled)throw new Exception("Offline mode: download not attempted.");if(!url.StartsWith("https://raw.githubusercontent.com/bazset/"))throw new Exception("Unexpected download host.");Directory.CreateDirectory(Path.GetDirectoryName(dest));string temp=Path.Combine(Path.GetDirectoryName(dest),"."+Guid.NewGuid().ToString("N").Substring(0,12)+".part");try{ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;using(var w=new TimedWebClient()){w.Headers.Add("User-Agent","BAZSET-Pocket-Manager/0.3");w.DownloadFile(url,temp);}if(File.Exists(dest))File.Delete(dest);File.Move(temp,dest);}finally{if(File.Exists(temp))File.Delete(temp);}}
 public static Catalog Startup(string bundled){var fallback=Load(bundled);string p=Path.Combine(Data,"catalogue.json");try{if(File.Exists(p)){var cached=Load(p);DateTime a,b;if(DateTime.TryParse(cached.generated_at,out a)&&(!DateTime.TryParse(fallback.generated_at,out b)||a>=b))return cached;}}catch{}return fallback;}
 public static Catalog Refresh(){string p=Path.Combine(Data,"catalogue.download.json");Download(CatalogUrl,p);var c=Load(p);var previous=Startup(Path.Combine(Home,"catalogue.json"));DateTime a,b;if(DateTime.TryParse(c.generated_at,out a)&&DateTime.TryParse(previous.generated_at,out b)&&a<b){File.Delete(p);return previous;}string final=Path.Combine(Data,"catalogue.json");if(File.Exists(final)){try{File.Replace(p,final,null);}catch(PlatformNotSupportedException){File.Copy(p,final,true);File.Delete(p);}}else File.Move(p,final);return c;}
 public static string Safe(string root,string rel) {if(String.IsNullOrWhiteSpace(rel)||rel.Contains(":")||rel.StartsWith("/")||rel.StartsWith("\\")||rel.IndexOf('\0')>=0)throw new Exception("Invalid relative path");var pieces=rel.Replace('\\','/').Split('/');if(pieces.Any(x=>x==".."||x=="."||x.Length==0||x.IndexOfAny(Path.GetInvalidFileNameChars())>=0||x.EndsWith(".")||x.EndsWith(" ")))throw new Exception("Unsafe path: "+rel);root=Path.GetFullPath(root).TrimEnd('\\')+"\\";string target=Path.GetFullPath(Path.Combine(root,rel.Replace('/','\\')));if(!target.StartsWith(root,StringComparison.OrdinalIgnoreCase))throw new Exception("Path escapes destination");string p=root.TrimEnd('\\');if(p.EndsWith(":"))p+="\\";if(Directory.Exists(p)&&(File.GetAttributes(p)&FileAttributes.ReparsePoint)!=0)throw new Exception("Reparse root forbidden");foreach(string x in pieces){p=Path.Combine(p,x);if((File.Exists(p)||Directory.Exists(p))&&(File.GetAttributes(p)&FileAttributes.ReparsePoint)!=0)throw new Exception("Reparse destination forbidden: "+p);}return target;}
 static bool Allowed(Core c,string rel) {var a=rel.Split('/');if(a.Length<2)return false;if(a[0]=="Cores")return a.Length>2&&c.core_ids.Contains(a[1],StringComparer.OrdinalIgnoreCase);if(a[0]=="Platforms")return a.Length==2&&c.platform_ids.Any(x=>a[1].Equals(x+".json",StringComparison.OrdinalIgnoreCase))||a.Length==3&&a[1]=="_images"&&c.platform_ids.Any(x=>a[2].Equals(x+".bin",StringComparison.OrdinalIgnoreCase));if(a[0]=="Assets")return a.Length>=4&&c.platform_ids.Contains(a[1],StringComparer.OrdinalIgnoreCase)&&(a[2]=="common"||c.core_ids.Contains(a[2],StringComparer.OrdinalIgnoreCase));return false;}
 static string CacheFile(Core c,string cache) {return Path.Combine(cache,c.package_sha256+".zip");}
 internal static string Package(Core c,string cache,string local,Action<string> log,bool forceOffline=false) {
  string p=CacheFile(c,cache);if(Match(p,c.package_sha256))return p;
  if(!String.IsNullOrWhiteSpace(local)&&Directory.Exists(local)){var names=new[]{c.id+".zip",Uri.UnescapeDataString(new Uri(c.url).Segments.Last())};var candidates=names.Select(n=>Path.Combine(local,n)).Concat(Directory.EnumerateFiles(local,"*.zip").Where(x=>new FileInfo(x).Length==c.package_size)).Distinct(StringComparer.OrdinalIgnoreCase);
    foreach(var file in candidates){if(File.Exists(file)&&Match(file,c.package_sha256)){Directory.CreateDirectory(cache);File.Copy(file,p,true);if(!Match(p,c.package_sha256))throw new Exception("Local package cache copy failed SHA-256.");log("  Using verified local release ZIP: "+Path.GetFileName(file));return p;}}
  }
  if(forceOffline||NetworkDisabled)throw new Exception("Offline package unavailable or wrong SHA-256. Select a folder with the matching official release ZIP or download once when online.");
  log("  Downloading official release...");Download(c.url,p);if(!Match(p,c.package_sha256)){File.Delete(p);throw new Exception("Release ZIP failed SHA-256 verification.");}return p;
 }
 static string Dependency(string rel,string hash) {string p=Safe(Home,rel);if(Match(p,hash))return p;string cached=Safe(Path.Combine(Data,"dependencies"),hash+"/"+Path.GetFileName(rel));if(!Match(cached,hash)){Download(AdapterBase+String.Join("/",rel.Split('/').Select(Uri.EscapeDataString)),cached);if(!Match(cached,hash)){File.Delete(cached);throw new Exception("Downloaded dependency failed checksum: "+rel);}}return cached; } static string Adapter(Core c){return Dependency(c.adapter,c.adapter_sha256);}
 internal static void Publish(string src,string dest,string expected,string backup, string rel,Result r){if(Match(dest,expected)){r.unchanged++;return;}Directory.CreateDirectory(Path.GetDirectoryName(dest));if(File.Exists(dest)){string b=Safe(backup,rel);Directory.CreateDirectory(Path.GetDirectoryName(b));File.Copy(dest,b,false);}string t=dest+"."+Guid.NewGuid().ToString("N")+".tmp";try{File.Copy(src,t,false);if(!Match(t,expected))throw new Exception("Write checksum failed: "+rel);if(File.Exists(dest)){try{File.Replace(t,dest,null);}catch(PlatformNotSupportedException){File.Delete(dest);File.Move(t,dest);}catch(IOException){File.Delete(dest);try{File.Move(t,dest);}catch{File.Copy(Safe(backup,rel),dest,true);throw;}}}else File.Move(t,dest);if(!Match(dest,expected))throw new Exception("Destination checksum failed: "+rel);r.copied++;}finally{if(File.Exists(t))File.Delete(t);}}
 static string Q(string a){return "\""+a.Replace("\"","\\\"").TrimEnd('\\')+"\"";}
 static string Run(string exe,params string[] args){var psi=new ProcessStartInfo(exe,String.Join(" ",args.Select(Q))){UseShellExecute=false,CreateNoWindow=true,RedirectStandardError=true,RedirectStandardOutput=true,WorkingDirectory=Path.GetDirectoryName(exe)};using(var p=Process.Start(psi)){var so=p.StandardOutput.ReadToEndAsync();var se=p.StandardError.ReadToEndAsync();if(!p.WaitForExit(180000)){p.Kill();throw new Exception("ROM builder timed out.");}Task.WaitAll(so,se);if(p.ExitCode!=0)throw new Exception((se.Result+" "+so.Result).Trim().Length>0?(se.Result+" "+so.Result).Trim():"ROM builder exit "+p.ExitCode);return so.Result;}}
 static string FindArchive(string rom,string name){string p=Path.Combine(rom,name);if(File.Exists(p))return p;var pending=new Stack<string>();pending.Push(rom);while(pending.Count>0){var dir=pending.Pop();try{var match=Directory.GetFiles(dir,name).FirstOrDefault();if(match!=null)return match;foreach(var sub in Directory.GetDirectories(dir))if((File.GetAttributes(sub)&FileAttributes.ReparsePoint)==0)pending.Push(sub);}catch(UnauthorizedAccessException){}catch(IOException){}}return p;}
 static HashSet<string> ArchiveIndex(string folder){var names=new HashSet<string>(StringComparer.OrdinalIgnoreCase);if(!Directory.Exists(folder))return names;var todo=new Stack<string>();todo.Push(folder);while(todo.Count>0){var dir=todo.Pop();try{foreach(var file in Directory.GetFiles(dir,"*.zip"))names.Add(Path.GetFileName(file));foreach(var sub in Directory.GetDirectories(dir))if((File.GetAttributes(sub)&FileAttributes.ReparsePoint)==0)todo.Push(sub);}catch(UnauthorizedAccessException){}catch(IOException){}}return names;}
 static RomIssue ExplainRom(Core c,Game g,HashSet<string> names,string error){var expected=g.archives??new string[0];var found=expected.Where(names.Contains).ToArray();var absent=expected.Where(n=>!names.Contains(n)).ToArray();return new RomIssue{core=c.title,title=g.title,expected=expected.Length==0?"Consult the core builder":String.Join(", ",expected),found=found.Length==0?"None":String.Join(", ",found),absent=absent.Length==0?"None (named archives present; check contents/revision)":String.Join(", ",absent),reason=error};}
 static void Build(Core c,Game g,int i,string rom,string stage,string exe){string receipt=Path.Combine(stage,"receipt-"+i+".txt");string output=Safe(stage,g.output);Directory.CreateDirectory(Path.GetDirectoryName(output));if(c.mode=="common")Run(exe,rom,stage,i.ToString());else if(c.mode=="speech"){var a=new List<string>{"--verify",FindArchive(rom,g.archives[0]),FindArchive(rom,g.archives[1]),stage,receipt};if(c.id=="gorf")a.Add("standard");Run(exe,a.ToArray());}else if(c.mode=="diamond")Run(exe,FindArchive(rom,g.archives[0]),output);else if(c.mode=="upl")Run(exe,g.set,FindArchive(rom,g.archives[0]),Path.GetDirectoryName(output));else if(c.mode=="gp2"){var args=new List<string>{"--archives"};args.AddRange(g.archives.Select(n=>FindArchive(rom,n)).Where(File.Exists).Distinct());if(args.Count==1)throw new Exception("Required MAME archives not found.");args.AddRange(new[]{"--region",g.set,"--output",Path.GetDirectoryName(output)});Run(exe,args.ToArray());}else throw new Exception("Unsupported adapter");}
 public static Result Execute(Catalog cat,IEnumerable<Core> selected,string sd,string rom,string offline,bool verify,bool sandbox,Action<string> log,Func<bool> cancelled,bool cleanOnly=false,bool forceOffline=false){
  bool install=!verify&&!cleanOnly;
  sd=Path.GetFullPath(sd);rom=!install&&String.IsNullOrWhiteSpace(rom)?sd:Path.GetFullPath(rom);
  if(!Directory.Exists(sd)||(install&&!Directory.Exists(rom)))throw new Exception("Choose existing SD and MAME folders.");
  if(install&&(String.Equals(sd.TrimEnd('\\'),rom.TrimEnd('\\'),StringComparison.OrdinalIgnoreCase)||rom.StartsWith(sd.TrimEnd('\\')+"\\",StringComparison.OrdinalIgnoreCase)))throw new Exception("MAME folder must be separate from SD card.");
  if(!sandbox){string root=Path.GetPathRoot(sd);if(!String.Equals(sd.TrimEnd('\\'),root.TrimEnd('\\'),StringComparison.OrdinalIgnoreCase)||String.Equals(root,Path.GetPathRoot(Environment.SystemDirectory),StringComparison.OrdinalIgnoreCase))throw new Exception("Select the root of a non-system SD drive (e.g. D:\\).");}
  string run=DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,6);string temp=Path.Combine(Data,"staging",run),backup=Path.Combine(Data,"backups",run),cache=Path.Combine(Data,"cache");Directory.CreateDirectory(temp);Directory.CreateDirectory(cache);
  var res=new Result();HashSet<string> archiveNames=null;var records=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);string ledger=Path.Combine(Data,"ledgers",HashText(sd.ToUpperInvariant())+".json");if(File.Exists(ledger))try{records=Json().Deserialize<Dictionary<string,string>>(File.ReadAllText(ledger));}catch{}
  try{foreach(var c in selected){if(cancelled())break;log(c.title+"  |  "+c.version);string stage=Path.Combine(temp,c.id);Directory.CreateDirectory(stage);string back=Path.Combine(backup,c.id);var ready=new HashSet<string>(StringComparer.OrdinalIgnoreCase);bool metadataSafe=true;
   try {
    RomNames.Validate(c);
    foreach(var g in c.games)if(!Allowed(c,g.output)||!Allowed(c,g.canonical_output)||g.legacy_outputs.Any(a=>!Allowed(c,a)))throw new Exception("Unexpected ROM output or alias path.");
    if(cleanOnly&&!c.core_ids.Any(id=>File.Exists(Safe(sd,"Cores/"+id+"/data.json")))){log("  SKIP: core is not installed.");continue;}
    string exe=null,profiles=null;
    if(install){
      exe=Adapter(c);
      if(c.mode=="sega"){profiles=Path.Combine(stage,"profiles");Directory.CreateDirectory(profiles);foreach(var e in c.extras){string src=Dependency(e.path,e.sha256);File.Copy(src,Path.Combine(profiles,Path.GetFileName(e.path)),true);}}
      string pack=Package(c,cache,offline,log,forceOffline);using(var z=ZipFile.OpenRead(pack)){foreach(var f in c.files){if(!Allowed(c,f.path))throw new Exception("Unexpected APF path: "+f.path);var entry=z.GetEntry(f.path);if(entry==null||entry.Length!=f.size)throw new Exception("Missing or invalid package file "+f.path);string p=Safe(stage,f.path);Directory.CreateDirectory(Path.GetDirectoryName(p));entry.ExtractToFile(p,true);if(!Match(p,f.sha256))throw new Exception("Package entry checksum failed: "+f.path);}}
      if(c.mode=="sega"&&c.games.Any(g=>!Match(Safe(sd,g.canonical_output),g.sha256)&&RomNames.FindLegacy(c,g,sd)==null)){try{string receipt=Path.Combine(stage,"sega.log");Run(exe,"--batch",rom,stage,profiles,receipt);if(File.Exists(receipt))foreach(string l in File.ReadAllLines(receipt))log("  "+l);}catch(Exception e){log("  Batch conversion issue: "+e.Message);}}
    }
    // Materialize verified canonical ROMs first. Leave every original name intact until
    // the new APF references are installed and checked, so cancellation is recoverable.
    for(int i=0;i<c.games.Length;i++){if(cancelled())break;var g=c.games[i];bool converting=false;
      try{
        string dest=Safe(sd,g.canonical_output);
        if(Match(dest,g.sha256)){
          if(!verify)RomNames.FixCase(dest,g.sha256,log,res);
          if(!RomNames.ExactName(dest)){res.missing++;log("  NEEDS NAME CLEANUP: "+g.title);continue;}
          ready.Add(g.canonical_output);res.games++;res.unchanged++;log("  OK: "+g.title);continue;
        }
        if(verify){res.missing++;log("  MISSING/UNVERIFIED: "+g.title);continue;}
        string legacy=RomNames.FindLegacy(c,g,sd);
        if(legacy!=null){
          Publish(legacy,dest,g.sha256,back,g.canonical_output,res);
          RomNames.FixCase(dest,g.sha256,log,res);res.renamed++;
          log("  MIGRATED: "+Path.GetFileName(legacy)+" -> "+Path.GetFileName(dest));
        }else if(install){
          converting=true;if(c.mode!="sega")Build(c,g,i,rom,stage,exe);string source=Safe(stage,g.output);
          if(!File.Exists(source))throw new Exception("No compatible ROM output");
          if(g.size>0&&new FileInfo(source).Length!=g.size)throw new Exception("Incorrect ROM size");
          if(!Match(source,g.sha256))throw new Exception("ROM checksum mismatch.");converting=false;
          Publish(source,dest,g.sha256,back,g.canonical_output,res);RomNames.FixCase(dest,g.sha256,log,res);log("  BUILT: "+g.title);
        }else{res.missing++;log("  MISSING/UNVERIFIED: "+g.title+" (no matching legacy ROM; use Install/Update/Repair to build)");continue;}
        if(!Match(dest,g.sha256)||!RomNames.ExactName(dest))throw new Exception("Canonical ROM verification failed.");
        records[g.canonical_output]=g.sha256;ready.Add(g.canonical_output);res.games++;
      }catch(Exception e){res.missing++;log("  SKIP: "+g.title+" - "+e.Message.Split('\n')[0]);if(install&&converting){if(archiveNames==null)archiveNames=ArchiveIndex(rom);var issue=ExplainRom(c,g,archiveNames,e.Message.Split('\n')[0]);res.romIssues.Add(issue);log(issue.ToString());}}
    }
    if(cancelled())break;
    // Update APF JSON only from authentic, checksum-verified bytes. Keep existing refs
    // when no replacement is available. Never overwrite user-edited metadata in cleanup-only mode.
    foreach(var f in c.files){
      if(cancelled()){metadataSafe=false;break;}
      if(!Allowed(c,f.path))throw new Exception("Unexpected APF path.");string dest=Safe(sd,f.path);string expected=RomNames.FileHash(f);
      if(verify){if(!Match(dest,expected)){res.errors++;log("  MISSING/CHANGED: "+f.path);}else res.unchanged++;continue;}
      if(cleanOnly&&!RomNames.Named(f))continue;
      if(Match(dest,expected)){res.unchanged++;continue;}
      if(RomNames.Named(f)){
        bool depsReady=f.named_dependencies.All(a=>ready.Contains(a));
        if(!depsReady&&(cleanOnly||File.Exists(dest))){metadataSafe=false;log("  KEPT EXISTING APF (replacement ROM not verified): "+f.path);continue;}
        string original=install?Safe(stage,f.path):dest;
        if(!Match(original,f.sha256)){metadataSafe=false;res.conflicts++;log("  KEPT MODIFIED/MISSING APF: "+f.path);continue;}
        string named=Safe(stage,"named/"+f.path);RomNames.Patch(c,f,original,named);Publish(named,dest,expected,back,f.path,res);
        if(!Match(dest,expected))throw new Exception("Named APF publication failed: "+f.path);
      }else if(install)Publish(Safe(stage,f.path),dest,expected,back,f.path,res);
    }
    if(cancelled())break;
    if(!verify&&metadataSafe){
      foreach(var f in c.files.Where(RomNames.Named)){if(!Match(Safe(sd,f.path),f.named_sha256)){metadataSafe=false;break;}}
      if(metadataSafe)RomNames.Cleanup(c,sd,back,ready,res,log,cancelled);
    }
    if(!verify&&!metadataSafe)log("  Old-name cleanup deferred for this core because an APF reference is missing, changed, or not ready.");
    if(verify){var aliases=c.games.SelectMany(g=>g.legacy_outputs).Distinct(StringComparer.OrdinalIgnoreCase);foreach(string a in aliases){if(File.Exists(Safe(sd,a))){log("  LEGACY NAME STILL PRESENT: "+a);res.conflicts++;}}}
    res.cores++;
   }catch(Exception e){res.errors++;log("  ERROR: "+e.Message);}
  }
  }finally{if(!verify){Directory.CreateDirectory(Path.GetDirectoryName(ledger));File.WriteAllText(ledger,Json().Serialize(records));}try{Directory.Delete(temp,true);}catch{}}
  log(String.Format("Finished: {0} cores, {1} verified games, {2} skipped/unverified games, {3} errors, {4} written, {5} unchanged, {6} renamed/migrated, {7} old-name duplicates removed, {8} conflicts/legacy names retained.",res.cores,res.games,res.missing,res.errors,res.copied,res.unchanged,res.renamed,res.removed,res.conflicts));if(Directory.Exists(backup))log("Previous files and deleted duplicates backed up to "+backup);return res;
 }
 static string HashText(string s){using(var h=SHA256.Create())return BitConverter.ToString(h.ComputeHash(System.Text.Encoding.UTF8.GetBytes(s))).Replace("-","");}
}
static class Program {
 [STAThread] public static int Main(string[] args){try{if(args.Length==2&&args[0]=="--apply-update")return PortableUpdate.Apply(args[1]);string ack=null;if(args.Length==2&&args[0]=="--post-update"){ack=args[1];args=new string[0];}string catalog=Path.Combine(Manager.Home,"catalogue.json");if(args.Length==2&&args[0]=="--library-preview"){Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);return LibraryWindow.Preview(args[1]);}if(args.Length==2&&args[0]=="--ui-preview"){Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);return Window.Preview(Manager.Load(catalog),args[1]);}if(args.Length>0){var a=new Dictionary<string,string>();for(int i=0;i+1<args.Length;i+=2)a[args[i]]=args[i+1];if(a.ContainsKey("--catalog"))catalog=a["--catalog"];if(a.ContainsKey("--test-data")&&a.ContainsKey("--sandbox")&&a["--sandbox"]=="1")Manager.Data=Path.GetFullPath(a["--test-data"]);if(a.ContainsKey("--offline")||a.ContainsKey("--force-offline")||a.ContainsKey("--art-offline"))Manager.NetworkDisabled=true;var c=a.ContainsKey("--cached-catalogue")?Manager.Startup(catalog):Manager.Load(catalog);string report=a["--report"];using(var w=new StreamWriter(report)){w.AutoFlush=true;var selected=(a.ContainsKey("--preview")&&a["--preview"]=="1"&&a.ContainsKey("--core")?c.previews??new Core[0]:c.cores).Where(x=>!a.ContainsKey("--core")||a["--core"].Split(',').Contains(x.id));if(a.ContainsKey("--check-live")&&a.ContainsKey("--sandbox")&&a["--sandbox"]=="1"){var direct=Manager.Refresh();w.WriteLine("LIVE CATALOGUE: "+direct.generated_at+" | "+direct.cores.Length+" cores | "+direct.cores.Sum(x=>x.games.Length)+" games");if(a.ContainsKey("--test-live-art")){var one=new Catalog{cores=direct.Entries().Where(k=>!a.ContainsKey("--core")||k.id==a["--core"]).Take(1).ToArray()};int images=CatalogueArtwork.Fetch(one,x=>w.WriteLine(x));w.WriteLine("ARTWORK: "+images+" fetched; "+(CatalogueArtwork.Local(one.cores[0])!=null?"verified":"unavailable"));if(CatalogueArtwork.Local(one.cores[0])==null)return 1;}var update=ManagerUpdate.Check();w.WriteLine(update==null?"MANAGER: current":"MANAGER UPDATE: "+update.version);if(update!=null&&a.ContainsKey("--download-manager-update"))w.WriteLine("VERIFIED INSTALL: "+ManagerUpdate.Install(update));return 0;}if(a.ContainsKey("--test-folders")&&a.ContainsKey("--sandbox")&&a["--sandbox"]=="1"){string testSd=Path.Combine(Manager.Data,"fake-sd"),testRom=Path.Combine(Manager.Data,"fake-rom");Directory.CreateDirectory(testSd);Directory.CreateDirectory(testRom);FolderMemory.Save(testSd,testRom);Directory.Delete(testSd);FolderMemory.Save(testSd,testRom);var saved=FolderMemory.Load();if(saved[0]!=testSd||saved[1]!=testRom)throw new Exception("Folder persistence failed");w.WriteLine("FOLDERS: remembered after disconnect");return 0;}if(a.ContainsKey("--test-library")&&a.ContainsKey("--sandbox")&&a["--sandbox"]=="1"){var entries=Manager.NetworkDisabled?LibraryService.Cached():LibraryService.Refresh();w.WriteLine("LIBRARY: "+entries.Length+" entries; "+entries.Count(LibraryService.Installable)+" directly eligible");if(a.ContainsKey("--library-core")){var one=entries.First(k=>k.identifier==a["--library-core"]);LibraryService.Install(one,a["--sd"],x=>w.WriteLine(x),true,a.ContainsKey("--zip")?a["--zip"]:null);w.WriteLine("INSTALLED: "+LibraryService.Installed(one,a["--sd"]));if(a.ContainsKey("--test-library-remove")){LibraryService.Remove(one,a["--sd"],true);if(!String.IsNullOrEmpty(LibraryService.Installed(one,a["--sd"])))throw new Exception("Removal failed");w.WriteLine("REMOVAL: backed up and removed");}}return 0;}if(a.ContainsKey("--test-app-update")&&a.ContainsKey("--sandbox")&&a["--sandbox"]=="1"){var m=new JavaScriptSerializer().Deserialize<ManagerRelease>(File.ReadAllText(a["--test-app-update"]));var exe=ManagerUpdate.Extract(m,a["--zip"]);w.WriteLine(exe);if(a.ContainsKey("--test-in-place")){PortableUpdate.TestApply(exe,a["--test-in-place"]);w.WriteLine("IN-PLACE: "+a["--test-in-place"]);w.WriteLine("VERSION: "+System.Reflection.AssemblyName.GetAssemblyName(a["--test-in-place"]).Version);}return 0;}if(a.ContainsKey("--installed-versions")){foreach(var k in selected){var v=InstalledVersions.Read(k,a["--sd"]);w.WriteLine(k.id+" | "+v.version+" | "+v.caption);}return 0;}if(a.ContainsKey("--cached-catalogue")){w.WriteLine(c.generated_at+" | "+c.cores.Length+" cores");return 0;}if(a.ContainsKey("--remove")){if(!a.ContainsKey("--sandbox")||a["--sandbox"]!="1"||!a.ContainsKey("--core"))throw new Exception("Test removal requires an explicit sandbox and core; use the confirmed GUI for real SD cards.");foreach(var k in selected)CoreRemoval.Remove(c,k,a["--sd"],a.ContainsKey("--sandbox")&&a["--sandbox"]=="1",s=>w.WriteLine(s));return 0;}if(a.ContainsKey("--art")||a.ContainsKey("--check-art")){var ar=PocketArtwork.Sync(c,selected,a["--sd"],a.ContainsKey("--art"),a.ContainsKey("--sandbox")&&a["--sandbox"]=="1",s=>w.WriteLine(s),()=>false,a.ContainsKey("--art-offline"));return ar.errors==0?0:1;}var result=Manager.Execute(c,selected,a["--sd"],a["--roms"],a.ContainsKey("--offline")?a["--offline"]:null,a.ContainsKey("--verify")&&a["--verify"]=="1",a.ContainsKey("--sandbox")&&a["--sandbox"]=="1",s=>w.WriteLine(s),()=>false,a.ContainsKey("--clean")&&a["--clean"]=="1",a.ContainsKey("--offline")||a.ContainsKey("--force-offline"));return result.errors==0?0:1;}}
 Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);using(var window=new Window(Manager.Startup(catalog))){if(ack!=null)window.Shown+=(s,e)=>PortableUpdate.ConfirmStartup(ack);Application.Run(window);}return 0;}catch(Exception e){if(args.Length>0){string p=Array.IndexOf(args,"--report")>=0?args[Array.IndexOf(args,"--report")+1]:Path.Combine(Manager.Home,"manager-error.log");File.AppendAllText(p,e.ToString());}else MessageBox.Show(e.Message,"BAZSET Pocket Manager");return 2;}}
}

