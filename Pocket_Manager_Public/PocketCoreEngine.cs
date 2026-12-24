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
public class Core { public string id,title,version,url,package_sha256,adapter,adapter_sha256,mode,release_date,first_release_at,studio,description,artwork_url,artwork_sha256,preview_status,known_issues; public bool IsPreview(){return !String.IsNullOrWhiteSpace(preview_status);} public long package_size,artwork_size; public string[] core_ids,platform_ids; public Item[] files,extras; public Game[] games; }
public class Catalog { public int schema; public string revision,generated_at; public Core[] cores,previews,development; public IEnumerable<Core> Entries(){return cores.Concat(previews??new Core[0]);} }
public class RomIssue {public string core,title,expected,found,absent,reason;public override string ToString(){return core+" - "+title+"\r\n  Expected MAME ZIPs: "+expected+"\r\n  Found by name: "+found+"\r\n  Not found by name: "+absent+"\r\n  Builder result: "+reason+"\r\n";}}
public class Result { public List<RomIssue> romIssues=new List<RomIssue>(); public int cores, games, missing, errors, unchanged, copied, renamed, removed, conflicts; }
public static class Manager {
 [ThreadStatic] static CancellationToken workToken;
 public static T WithCancellation<T>(CancellationToken token,Func<T> run){var previous=workToken;workToken=token;try{token.ThrowIfCancellationRequested();return run();}finally{workToken=previous;}}
 public static CancellationToken WorkToken{get{return workToken;}}
 public static string Home=AppDomain.CurrentDomain.BaseDirectory;
 public static string Data=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"BAZSET","PocketManagerPublic");
 public static string CatalogUrl="https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager_Public/catalogue.json";
 public static bool NetworkDisabled=false;
 public static string AdapterBase="https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager_Public/";
 public static string Hash(string p) {using(var f=File.OpenRead(p))using(var h=SHA256.Create())return BitConverter.ToString(h.ComputeHash(f)).Replace("-","").ToLowerInvariant();}
 public static bool Match(string p,string hash) {return File.Exists(p)&&!String.IsNullOrEmpty(hash)&&String.Equals(Hash(p),hash,StringComparison.OrdinalIgnoreCase);}
 static JavaScriptSerializer Json(){return new JavaScriptSerializer{MaxJsonLength=Int32.MaxValue,RecursionLimit=100};}
 public static Catalog Load(string path) {var c=Json().Deserialize<Catalog>(File.ReadAllText(path));if(c==null||c.schema!=1||c.cores==null||c.cores.Length==0)throw new Exception("Unsupported or empty catalogue.");var ids=new HashSet<string>(StringComparer.OrdinalIgnoreCase);if(c.cores.Any(k=>k==null||k.IsPreview())||(c.previews??new Core[0]).Any(k=>k==null||!k.IsPreview()))throw new Exception("Invalid preview classification.");foreach(var k in c.Entries()){if(k==null||String.IsNullOrWhiteSpace(k.id)||!System.Text.RegularExpressions.Regex.IsMatch(k.id,"^[a-zA-Z0-9_-]+$")||!ids.Add(k.id))throw new Exception("Invalid or duplicate catalogue ID.");CatalogueArtwork.Validate(k);if(k.core_ids==null||k.core_ids.Any(id=>!id.StartsWith("bazset.",StringComparison.OrdinalIgnoreCase)))throw new Exception("Non-BAZSET core forbidden.");if(k.files==null||k.games==null||k.core_ids==null||k.platform_ids==null||!k.url.StartsWith("https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/")||!k.adapter.StartsWith("adapters/")||k.package_sha256.Length!=64||k.adapter_sha256.Length!=64)throw new Exception("Invalid catalogue entry: "+k.id);RomNames.Validate(k);}foreach(var k in c.development??new Core[0]){if(k==null||!System.Text.RegularExpressions.Regex.IsMatch(k.id??"","^[a-zA-Z0-9_-]+$")||!ids.Add(k.id)||String.IsNullOrWhiteSpace(k.title)||!k.IsPreview()||!String.IsNullOrEmpty(k.url)||k.package_size!=0)throw new Exception("Invalid non-installable development entry.");CatalogueArtwork.Validate(k);}return c;}
 public static void Download(string url,string dest){workToken.ThrowIfCancellationRequested();if(NetworkDisabled)throw new Exception("Offline mode: download not attempted.");if(!url.StartsWith("https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/"))throw new Exception("Unexpected download host.");Directory.CreateDirectory(Path.GetDirectoryName(dest));string temp=Path.Combine(Path.GetDirectoryName(dest),"."+Guid.NewGuid().ToString("N").Substring(0,12)+".part");try{ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;var req=(HttpWebRequest)WebRequest.Create(url);req.AllowAutoRedirect=false;req.UserAgent="BAZSET-Pocket-Manager-Public/0.1";req.Timeout=30000;req.ReadWriteTimeout=30000;using(var registration=workToken.Register(()=>req.Abort()))using(var response=(HttpWebResponse)req.GetResponse())using(var input=response.GetResponseStream())using(var output=new FileStream(temp,FileMode.CreateNew,FileAccess.Write,FileShare.None)){byte[] buffer=new byte[65536];int n;while((n=input.Read(buffer,0,buffer.Length))>0){workToken.ThrowIfCancellationRequested();output.Write(buffer,0,n);}}workToken.ThrowIfCancellationRequested();if(File.Exists(dest))File.Delete(dest);File.Move(temp,dest);}finally{if(File.Exists(temp))File.Delete(temp);}}
 public static Catalog Startup(string bundled){var fallback=Load(bundled);string p=Path.Combine(Data,"catalogue.json");try{if(File.Exists(p)){var cached=Load(p);DateTime a,b;if(DateTime.TryParse(cached.generated_at,out a)&&(!DateTime.TryParse(fallback.generated_at,out b)||a>=b))return cached;}}catch{}return fallback;}
 public static Catalog Refresh(){string p=Path.Combine(Data,"catalogue.download.json");Download(CatalogUrl,p);var c=Load(p);var previous=Startup(Path.Combine(Home,"catalogue.json"));DateTime a,b;if(DateTime.TryParse(c.generated_at,out a)&&DateTime.TryParse(previous.generated_at,out b)&&a<b){File.Delete(p);return previous;}string final=Path.Combine(Data,"catalogue.json");if(File.Exists(final)){try{File.Replace(p,final,null);}catch(PlatformNotSupportedException){File.Copy(p,final,true);File.Delete(p);}}else File.Move(p,final);return c;}
 public static string Safe(string root,string rel) {if(String.IsNullOrWhiteSpace(rel)||rel.Contains(":")||rel.StartsWith("/")||rel.StartsWith("\\")||rel.IndexOf('\0')>=0)throw new Exception("Invalid relative path");var pieces=rel.Replace('\\','/').Split('/');if(pieces.Any(x=>x==".."||x=="."||x.Length==0||x.IndexOfAny(Path.GetInvalidFileNameChars())>=0||x.EndsWith(".")||x.EndsWith(" ")))throw new Exception("Unsafe path: "+rel);root=Path.GetFullPath(root).TrimEnd('\\')+"\\";string target=Path.GetFullPath(Path.Combine(root,rel.Replace('/','\\')));if(!target.StartsWith(root,StringComparison.OrdinalIgnoreCase))throw new Exception("Path escapes destination");string p=root.TrimEnd('\\');if(p.EndsWith(":"))p+="\\";if(Directory.Exists(p)&&(File.GetAttributes(p)&FileAttributes.ReparsePoint)!=0)throw new Exception("Reparse root forbidden");foreach(string x in pieces){p=Path.Combine(p,x);if((File.Exists(p)||Directory.Exists(p))&&(File.GetAttributes(p)&FileAttributes.ReparsePoint)!=0)throw new Exception("Reparse destination forbidden: "+p);}return target;}
 static bool Allowed(Core c,string rel) {
  var a=rel.Split('/');
  if(a.Length<2)return false;
  if(a[0]=="Cores")return a.Length>2&&c.core_ids.Contains(a[1],StringComparer.OrdinalIgnoreCase);
  if(a[0]=="Platforms")return a.Length==2&&c.platform_ids.Any(x=>a[1].Equals(x+".json",StringComparison.OrdinalIgnoreCase))||a.Length==3&&a[1]=="_images"&&c.platform_ids.Any(x=>a[2].Equals(x+".bin",StringComparison.OrdinalIgnoreCase));
  if(a[0]=="Assets")return a.Length>=4&&c.platform_ids.Contains(a[1],StringComparer.OrdinalIgnoreCase)&&(a[2]=="common"||c.core_ids.Contains(a[2],StringComparer.OrdinalIgnoreCase));
  if(a[0]=="Presets")return a.Length==6&&c.core_ids.Contains(a[1],StringComparer.OrdinalIgnoreCase)&&a[2]=="Input"&&c.platform_ids.Contains(a[3],StringComparer.OrdinalIgnoreCase)&&a[4].Equals(a[1],StringComparison.OrdinalIgnoreCase)&&a[5].EndsWith(".json",StringComparison.OrdinalIgnoreCase);
  return false;
}
 static string CacheFile(Core c,string cache) {return Path.Combine(cache,c.package_sha256+".zip");}
 internal static string Package(Core c,string cache,string local,Action<string> log,bool forceOffline=false) {
  PackageTransfer.Validate(c);string p=CacheFile(c,cache);if(Match(p,c.package_sha256))return p;
  if(!String.IsNullOrWhiteSpace(local)&&Directory.Exists(local)){var names=new[]{c.id+".zip",Uri.UnescapeDataString(new Uri(c.url).Segments.Last())};var candidates=names.Select(n=>Path.Combine(local,n)).Concat(Directory.EnumerateFiles(local,"*.zip").Where(x=>new FileInfo(x).Length==c.package_size)).Distinct(StringComparer.OrdinalIgnoreCase);
    foreach(var file in candidates){if(File.Exists(file)&&Match(file,c.package_sha256)){Directory.CreateDirectory(cache);File.Copy(file,p,true);if(!Match(p,c.package_sha256))throw new Exception("Local package cache copy failed SHA-256.");log("  Using verified local release ZIP: "+Path.GetFileName(file));return p;}}
  }
  if(forceOffline||NetworkDisabled)throw new Exception("Offline package unavailable or wrong SHA-256. Select a folder with the matching official release ZIP or download once when online.");
  log("  Downloading official release...");PackageTransfer.Fetch(c,p,log,workToken);return p;
 }
 static string Dependency(string rel,string hash){string p=Safe(Home,rel);if(Match(p,hash))return p;if(!rel.StartsWith("adapters/",StringComparison.Ordinal)||!System.Text.RegularExpressions.Regex.IsMatch(hash??"","^[a-fA-F0-9]{64}$"))throw new IOException("Invalid local converter dependency.");string cached=Safe(Path.Combine(Data,"dependencies"),hash+"/"+Path.GetFileName(rel));if(Match(cached,hash))return cached;if(NetworkDisabled)throw new IOException("Offline: bundled local converter unavailable: "+rel);Download(AdapterBase+String.Join("/",rel.Split('/').Select(Uri.EscapeDataString)),cached);if(!Match(cached,hash)){File.Delete(cached);throw new IOException("Official converter checksum mismatch.");}return cached;} static string Adapter(Core c){return Dependency(c.adapter,c.adapter_sha256);}
 internal static void Publish(string src,string dest,string expected,string backup,string rel,Result r,uint? serial=null){
  CardGuard.Check(dest,serial);
  if(Match(dest,expected)){r.unchanged++;return;}
  string prior="";
  if(File.Exists(dest)){
   string original=Safe(backup,rel);
   Directory.CreateDirectory(Path.GetDirectoryName(original));
   prior=Hash(dest);CardGuard.Check(dest,serial);
   File.Copy(dest,original,false);
   if(!Match(original,prior))throw new IOException("Backup verification failed. Original retained: "+rel);
  }
  try{CardFiles.WriteVerified(src,dest,expected,false,serial,prior);}
  catch(Exception ex){throw new IOException("Write stopped for "+rel+". "+ex.Message+(prior.Length>0?" Original backup: "+Safe(backup,rel):""),ex);}
  r.copied++;
 }
 static string Q(string a){return "\""+a.Replace("\"","\\\"").TrimEnd('\\')+"\"";}
 static string Run(string exe,params string[] args){var psi=new ProcessStartInfo(exe,String.Join(" ",args.Select(Q))){UseShellExecute=false,CreateNoWindow=true,RedirectStandardError=true,RedirectStandardOutput=true,WorkingDirectory=Path.GetDirectoryName(exe)};using(var p=Process.Start(psi)){var so=p.StandardOutput.ReadToEndAsync();var se=p.StandardError.ReadToEndAsync();var timer=Stopwatch.StartNew();while(!p.WaitForExit(100)){if(workToken.IsCancellationRequested||timer.ElapsedMilliseconds>=180000){try{p.Kill();p.WaitForExit(3000);}catch{}workToken.ThrowIfCancellationRequested();throw new Exception("ROM builder timed out.");}}Task.WaitAll(so,se);if(p.ExitCode!=0)throw new Exception((se.Result+" "+so.Result).Trim().Length>0?(se.Result+" "+so.Result).Trim():"ROM builder exit "+p.ExitCode);return so.Result;}}
 static string FindArchive(string rom,string name){string p=Path.Combine(rom,name);if(File.Exists(p))return p;var pending=new Stack<string>();pending.Push(rom);while(pending.Count>0){var dir=pending.Pop();try{var match=Directory.GetFiles(dir,name).FirstOrDefault();if(match!=null)return match;foreach(var sub in Directory.GetDirectories(dir))if((File.GetAttributes(sub)&FileAttributes.ReparsePoint)==0)pending.Push(sub);}catch(UnauthorizedAccessException){}catch(IOException){}}return p;}
 static HashSet<string> ArchiveIndex(string folder){var names=new HashSet<string>(StringComparer.OrdinalIgnoreCase);if(!Directory.Exists(folder))return names;var todo=new Stack<string>();todo.Push(folder);while(todo.Count>0){var dir=todo.Pop();try{foreach(var file in Directory.GetFiles(dir,"*.zip"))names.Add(Path.GetFileName(file));foreach(var sub in Directory.GetDirectories(dir))if((File.GetAttributes(sub)&FileAttributes.ReparsePoint)==0)todo.Push(sub);}catch(UnauthorizedAccessException){}catch(IOException){}}return names;}
 static RomIssue ExplainRom(Core c,Game g,HashSet<string> names,string error){var expected=g.archives??new string[0];var found=expected.Where(names.Contains).ToArray();var absent=expected.Where(n=>!names.Contains(n)).ToArray();return new RomIssue{core=c.title,title=g.title,expected=expected.Length==0?"Consult the core builder":String.Join(", ",expected),found=found.Length==0?"None":String.Join(", ",found),absent=absent.Length==0?"None (named archives present; check contents/revision)":String.Join(", ",absent),reason=error};}
 static void Build(Core c,Game g,int i,string rom,string stage,string exe){string receipt=Path.Combine(stage,"receipt-"+i+".txt");string output=Safe(stage,g.output);Directory.CreateDirectory(Path.GetDirectoryName(output));if(c.mode=="common")Run(exe,rom,stage,i.ToString());else if(c.mode=="speech"){var a=new List<string>{"--verify",FindArchive(rom,g.archives[0]),FindArchive(rom,g.archives[1]),stage,receipt};if(c.id=="gorf")a.Add("standard");Run(exe,a.ToArray());}else if(c.mode=="diamond")Run(exe,FindArchive(rom,g.archives[0]),output);else if(c.mode=="upl")Run(exe,g.set,FindArchive(rom,g.archives[0]),Path.GetDirectoryName(output));else if(c.mode=="gp2"){var args=new List<string>{"--archives"};args.AddRange(g.archives.Select(n=>FindArchive(rom,n)).Where(File.Exists).Distinct());if(args.Count==1)throw new Exception("Required MAME archives not found.");args.AddRange(new[]{"--region",g.set,"--output",Path.GetDirectoryName(output)});Run(exe,args.ToArray());}else throw new Exception("Unsupported adapter");}
 public static Result Execute(Catalog cat,IEnumerable<Core> selected,string sd,string rom,string offline,bool verify,bool sandbox,Action<string> log,Func<bool> cancelled,bool cleanOnly=false,bool forceOffline=false,HashSet<string> requestedGames=null,Action<int,string> jobChanged=null,uint? serial=null){
  bool install=!verify&&!cleanOnly;
  sd=Path.GetFullPath(sd);bool localAvailable=Directory.Exists(rom);rom=localAvailable?Path.GetFullPath(rom):"";if(install)LocalAgreement.Require();
  if(!Directory.Exists(sd)||(install&&!localAvailable))throw new Exception("Choose the SD card and your own local MAME ZIP folder.");
  if(install&&localAvailable&&(String.Equals(sd.TrimEnd('\\'),rom.TrimEnd('\\'),StringComparison.OrdinalIgnoreCase)||rom.StartsWith(sd.TrimEnd('\\')+"\\",StringComparison.OrdinalIgnoreCase)))throw new Exception("MAME folder must be separate from SD card.");
  if(!sandbox){string root=Path.GetPathRoot(sd);if(!String.Equals(sd.TrimEnd('\\'),root.TrimEnd('\\'),StringComparison.OrdinalIgnoreCase)||String.Equals(root,Path.GetPathRoot(Environment.SystemDirectory),StringComparison.OrdinalIgnoreCase))throw new Exception("Select the root of a non-system SD drive (e.g. D:\\).");}
  CardValidation.ValidateSD(sd,sandbox);serial=CardGuard.Pin(sd,sandbox,serial);if(install&&!cancelled())PocketCardSetup.Prepare(sd,log,sandbox,workToken,serial);
  string run=DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,6);string temp=Path.Combine(Path.GetTempPath(),"BPM-Public-"+Guid.NewGuid().ToString("N").Substring(0,12)),backup=Path.Combine(Data,"backups",run),cache=Path.Combine(Data,"cache");Directory.CreateDirectory(temp);Directory.CreateDirectory(cache);
  var res=new Result();HashSet<string> archiveNames=null;var records=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);string ledger=Path.Combine(Data,"ledgers",HashText(sd.ToUpperInvariant())+".json");if(File.Exists(ledger))try{records=Json().Deserialize<Dictionary<string,string>>(File.ReadAllText(ledger));}catch{}
  int position=-1;try{foreach(var c in selected){if(cancelled())break;CardGuard.Check(sd,serial);position++;int oldMissing=res.missing,oldConflicts=res.conflicts,oldErrors=res.errors;string state="Skipped";if(jobChanged!=null)jobChanged(position,"Active");log(c.title+"  |  "+c.version);string stage=Path.Combine(temp,c.id);Directory.CreateDirectory(stage);string back=Path.Combine(backup,c.id);var ready=new HashSet<string>(StringComparer.OrdinalIgnoreCase);bool metadataSafe=true;
   try {
    RomNames.Validate(c);
    foreach(var g in c.games)if(!Allowed(c,g.output)||!Allowed(c,g.canonical_output)||g.legacy_outputs.Any(a=>!Allowed(c,a)))throw new Exception("Unexpected ROM output or alias path.");
    if(cleanOnly&&!c.core_ids.Any(id=>File.Exists(Safe(sd,"Cores/"+id+"/data.json")))){log("  SKIP: core is not installed.");continue;}
    string exe=null,profiles=null;bool segaConverted=false;
    Action prepareLocal=()=>{if(!localAvailable)throw new Exception("Supply the required local MAME ZIPs.");if(exe==null){exe=Adapter(c);if(c.mode=="sega"){profiles=Path.Combine(stage,"profiles");Directory.CreateDirectory(profiles);foreach(var e in c.extras){string src=Dependency(e.path,e.sha256);File.Copy(src,Path.Combine(profiles,Path.GetFileName(e.path)),true);}}}if(c.mode=="sega"&&!segaConverted){segaConverted=true;string receipt=Path.Combine(stage,"sega.log");Run(exe,"--batch",rom,stage,profiles,receipt);if(File.Exists(receipt))foreach(string l in File.ReadAllLines(receipt))log("  "+l);}};
    if(install){
      string pack=Package(c,cache,offline,log,forceOffline);using(var z=ZipFile.OpenRead(pack)){foreach(var f in c.files){if(!Allowed(c,f.path))throw new Exception("Unexpected APF path: "+f.path);var entry=z.GetEntry(f.path);if(entry==null||entry.Length!=f.size)throw new Exception("Missing or invalid package file "+f.path);string p=Safe(stage,f.path);Directory.CreateDirectory(Path.GetDirectoryName(p));entry.ExtractToFile(p,true);if(!Match(p,f.sha256))throw new Exception("Package entry checksum failed: "+f.path);}}

    }
    // Materialize verified canonical ROMs first. Leave every original name intact until
    // the new APF references are installed and checked, so cancellation is recoverable.
    for(int i=0;i<c.games.Length;i++){if(cancelled())break;var g=c.games[i];bool converting=false;if(requestedGames!=null&&!requestedGames.Contains(g.canonical_output)&&!File.Exists(Safe(sd,g.canonical_output)))continue;
      try{
        string dest=Safe(sd,g.canonical_output);
        if(Match(dest,g.sha256)){
          if(!verify)RomNames.FixCase(dest,g.sha256,log,res,serial);
          if(!RomNames.ExactName(dest)){res.missing++;log("  NEEDS NAME CLEANUP: "+g.title);continue;}
          ready.Add(g.canonical_output);res.games++;res.unchanged++;log("  OK: "+g.title);continue;
        }
        if(verify){res.missing++;log("  MISSING/UNVERIFIED: "+g.title);continue;}
        string legacy=RomNames.FindLegacy(c,g,sd);
        if(legacy!=null){
          Publish(legacy,dest,g.sha256,back,g.canonical_output,res,serial);
          RomNames.FixCase(dest,g.sha256,log,res,serial);res.renamed++;
          log("  MIGRATED: "+Path.GetFileName(legacy)+" -> "+Path.GetFileName(dest));
        }else if(install){
          converting=true;string source=Safe(stage,g.output);prepareLocal();if(c.mode!="sega")Build(c,g,i,rom,stage,exe);
          if(!File.Exists(source))throw new Exception("No compatible ROM output");
          if(g.size>0&&new FileInfo(source).Length!=g.size)throw new Exception("Incorrect ROM size");
          if(!Match(source,g.sha256))throw new Exception("ROM checksum mismatch.");converting=false;
          Publish(source,dest,g.sha256,back,g.canonical_output,res,serial);RomNames.FixCase(dest,g.sha256,log,res,serial);log("  BUILT LOCALLY: "+g.title);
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
      if(cleanOnly&&!RomNames.Named(f))continue;if(CardFiles.IsChosenArt(sd,f.path)){log("  PRESERVED selected marquee: "+f.path);continue;}
      if(Match(dest,expected)){res.unchanged++;continue;}
      if(RomNames.Named(f)){
        bool depsReady=f.named_dependencies.All(a=>ready.Contains(a));
        if(!depsReady&&(cleanOnly||File.Exists(dest))){metadataSafe=false;log("  KEPT EXISTING APF (replacement ROM not verified): "+f.path);continue;}
        string original=install?Safe(stage,f.path):dest;
        if(!Match(original,f.sha256)){metadataSafe=false;res.conflicts++;log("  KEPT MODIFIED/MISSING APF: "+f.path);continue;}
        string named=Safe(stage,"named/"+f.path);RomNames.Patch(c,f,original,named);Publish(named,dest,expected,back,f.path,res,serial);
        if(!Match(dest,expected))throw new Exception("Named APF publication failed: "+f.path);
      }else if(install)Publish(Safe(stage,f.path),dest,expected,back,f.path,res,serial);
    }
    if(cancelled())break;
    if(!verify&&metadataSafe){
      foreach(var f in c.files.Where(RomNames.Named)){if(!Match(Safe(sd,f.path),f.named_sha256)){metadataSafe=false;break;}}
      if(metadataSafe)RomNames.Cleanup(c,sd,back,ready,res,log,cancelled,serial);
    }
    if(!verify&&!metadataSafe)log("  Old-name cleanup deferred for this core because an APF reference is missing, changed, or not ready.");
    if(verify){var aliases=c.games.SelectMany(g=>g.legacy_outputs).Distinct(StringComparer.OrdinalIgnoreCase);foreach(string a in aliases){if(File.Exists(Safe(sd,a))){log("  LEGACY NAME STILL PRESENT: "+a);res.conflicts++;}}}
    res.cores++;state=res.errors>oldErrors?"Failed":res.missing>oldMissing||res.conflicts>oldConflicts?"Needs attention":"Completed";
   }catch(Exception e){state="Failed";res.errors++;log("  ERROR: "+e.Message);}finally{if(jobChanged!=null)jobChanged(position,cancelled()?"Stopped":state);}
  }
  }finally{if(!verify){Directory.CreateDirectory(Path.GetDirectoryName(ledger));File.WriteAllText(ledger,Json().Serialize(records));}try{Directory.Delete(temp,true);}catch{}}
  log(String.Format("Finished: {0} cores, {1} verified games, {2} skipped/unverified games, {3} errors, {4} written, {5} unchanged, {6} renamed/migrated, {7} old-name duplicates removed, {8} conflicts/legacy names retained.",res.cores,res.games,res.missing,res.errors,res.copied,res.unchanged,res.renamed,res.removed,res.conflicts));if(Directory.Exists(backup))log("Previous files and deleted duplicates backed up to "+backup);return res;
 }
 static string HashText(string s){using(var h=SHA256.Create())return BitConverter.ToString(h.ComputeHash(System.Text.Encoding.UTF8.GetBytes(s))).Replace("-","");}
}
