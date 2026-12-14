using System;
using System.IO;
using System.Net;
using System.Linq;
using System.Collections;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using System.Windows.Forms;
using System.Drawing;
using System.Threading;
using System.Threading.Tasks;

public sealed class CommunitySource {
 public string type,name,archive_name,url,index,local_path;public bool? enabled;public string[] file_extensions,files;
 public bool IsCustom{get{return type=="custom_archive"||type=="core_specific_custom_archive";}}
 public bool IsLocal{get{return type=="local";}}
}
public sealed class CommunitySourceConfig {
 public CommunitySource[] sources=new CommunitySource[0];public bool use_custom_archive,fetch_after_install,authorized;
 static string Location{get{return Path.Combine(Manager.Data,"community-sources.json");}}
 public static CommunitySourceConfig Load(){try{if(File.Exists(Location))return new JavaScriptSerializer().Deserialize<CommunitySourceConfig>(File.ReadAllText(Location));}catch{}return new CommunitySourceConfig();}
 public void Save(){Directory.CreateDirectory(Manager.Data);string temp=Location+".tmp";File.WriteAllText(temp,new JavaScriptSerializer().Serialize(this));if(File.Exists(Location))File.Replace(temp,Location,null);else File.Move(temp,Location);}
 public CommunitySource For(string id){var src=sources??new CommunitySource[0];return src.FirstOrDefault(s=>s!=null&&s.enabled==true&&String.Equals(s.name,id,StringComparison.OrdinalIgnoreCase))??src.FirstOrDefault(s=>s!=null&&s.name==(use_custom_archive?"custom":"default"));}
 public static CommunitySourceConfig Import(string path){var js=new JavaScriptSerializer{MaxJsonLength=8*1024*1024};if(new FileInfo(path).Length>8*1024*1024)throw new Exception("Settings file too large.");var root=js.Deserialize<Dictionary<string,object>>(File.ReadAllText(path));object config;var d=root.TryGetValue("config",out config)&&config is Dictionary<string,object>?(Dictionary<string,object>)config:root;object archives;if(!d.TryGetValue("archives",out archives))throw new Exception("No Pupdate archive sources found.");var sources=js.Deserialize<CommunitySource[]>(js.Serialize(archives));object use;return new CommunitySourceConfig{sources=sources,use_custom_archive=d.TryGetValue("use_custom_archive",out use)&&Convert.ToString(use).Equals("True",StringComparison.OrdinalIgnoreCase)};}
 public static bool Edit(IWin32Window owner){
  var old=Load();using(var form=new Form{Text="Game file sources",ClientSize=new Size(730,410),StartPosition=FormStartPosition.CenterParent,BackColor=ArcadeTheme.Bg,ForeColor=ArcadeTheme.Ink,FormBorderStyle=FormBorderStyle.FixedDialog,MaximizeBox=false,MinimizeBox=false,Font=ArcadeTheme.Body(10)}){
   var title=ArcadeTheme.Label("CHOOSE GAME FILE SOURCE",ArcadeTheme.Cyan,ArcadeTheme.Font("Russo",19));title.SetBounds(20,8,690,35);
   var intro=ArcadeTheme.Label("Select a provider or use files from your own PC. Only named, verified assets are retrieved.",ArcadeTheme.Muted,ArcadeTheme.Body(9));intro.SetBounds(20,44,690,27);
   var presets=new FlowLayoutPanel{Bounds=new Rectangle(20,79,690,41),WrapContents=false};var ia=ArcadeTheme.Button("Pupdate online");var retro=ArcadeTheme.Button("RetroDriven");var local=ArcadeTheme.Button("Local folder");var advanced=ArcadeTheme.Button("Advanced");presets.Controls.AddRange(new Control[]{ia,retro,local,advanced});
   var active=old.For("");int selected=active==null?0:active.IsLocal?2:active.IsCustom&&String.Equals(active.url,"https://updater.retrodriven.com",StringComparison.OrdinalIgnoreCase)?1:!active.IsCustom&&active.archive_name=="openFPGA-Files"?0:3;
   var chosen=ArcadeTheme.Label("",ArcadeTheme.Cyan,ArcadeTheme.Body(12,FontStyle.Bold));chosen.SetBounds(20,123,690,30);
   var mode=new ComboBox{DropDownStyle=ComboBoxStyle.DropDownList,Bounds=new Rectangle(20,155,690,27),BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink};Window.StyleChoice(mode);mode.Items.AddRange(new[]{"Custom Internet Archive item","Custom HTTPS archive index","Import Pupdate settings"});mode.SelectedIndex=active!=null&&active.IsCustom?1:0;
   var field=new TextBox{Bounds=new Rectangle(20,190,540,29),BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,Text=active==null?"":active.IsLocal?active.local_path:active.IsCustom?active.url:active.archive_name};
   var browse=ArcadeTheme.Button("Browse...");browse.SetBounds(575,189,134,32);
   var index=new TextBox{Bounds=new Rectangle(20,226,690,28),BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,Text=active!=null&&active.IsCustom?active.index:""};
   var detail=ArcadeTheme.Label("",ArcadeTheme.Muted,ArcadeTheme.Body(9));detail.SetBounds(20,156,690,68);
   var agree=new CheckBox{Text="1. I am authorized to obtain files from the selected source.",Bounds=new Rectangle(20,269,690,30),ForeColor=ArcadeTheme.Ink,Checked=old.authorized};
   var auto=new CheckBox{Text="2. Automatically get missing game files when I install or update cores.",Bounds=new Rectangle(20,303,690,30),ForeColor=ArcadeTheme.Ink,Checked=old.fetch_after_install};
   var ok=ArcadeTheme.Button("Save & enable",true);ok.SetBounds(433,355,155,36);var cancel=ArcadeTheme.Button("Cancel");cancel.SetBounds(601,355,108,36);cancel.DialogResult=DialogResult.Cancel;var disable=ArcadeTheme.Button("Disable retrieval");disable.SetBounds(20,355,152,36);
   form.Controls.AddRange(new Control[]{title,intro,presets,chosen,mode,field,browse,index,detail,agree,auto,ok,cancel,disable});
   Action layout=()=>{var buttons=new[]{ia,retro,local,advanced};for(int i=0;i<buttons.Length;i++){buttons[i].BackColor=i==selected?ArcadeTheme.Cyan:ArcadeTheme.Panel;buttons[i].ForeColor=i==selected?ArcadeTheme.Bg:ArcadeTheme.Ink;buttons[i].Invalidate();}
    chosen.Text=new[]{"PUPDATE - INTERNET ARCHIVE","RETRODRIVEN - ONLINE","LOCAL ASSET FOLDER","ADVANCED / IMPORT"}[selected];detail.Visible=selected<2;detail.Text=selected==0?"Uses the Pupdate-compatible online archive. No manual URL or configuration needed.": "Uses the RetroDriven-compatible online index. No manual URL or configuration needed.";
    mode.Visible=selected==3;field.Visible=selected>=2;field.Width=selected==3&&mode.SelectedIndex==1?690:540;browse.Visible=selected==2||selected==3&&mode.SelectedIndex==2;index.Visible=selected==3&&mode.SelectedIndex==1;};
   Action<int> choose=i=>{if(selected!=i){selected=i;agree.Checked=false;auto.Checked=false;field.Clear();index.Clear();}layout();};
   ia.Click+=(s,e)=>choose(0);retro.Click+=(s,e)=>choose(1);local.Click+=(s,e)=>choose(2);advanced.Click+=(s,e)=>choose(3);mode.SelectedIndexChanged+=(s,e)=>{field.Clear();index.Clear();agree.Checked=false;auto.Checked=false;layout();};layout();
   browse.Click+=(s,e)=>{if(selected==2){using(var f=new FolderBrowserDialog()){if(f.ShowDialog(form)==DialogResult.OK)field.Text=f.SelectedPath;}}else{using(var f=new OpenFileDialog{Filter="Pupdate settings JSON|*.json"}){if(f.ShowDialog(form)==DialogResult.OK)field.Text=f.FileName;}}};
   disable.Click+=(s,e)=>{old.authorized=false;old.fetch_after_install=false;old.Save();form.DialogResult=DialogResult.OK;form.Close();};
   ok.Click+=(s,e)=>{try{if(!agree.Checked){MessageBox.Show(form,"Tick box 1 to confirm authorization before game files can be retrieved. Tick box 2 if you want them downloaded automatically during installation.","Check the source permissions",MessageBoxButtons.OK,MessageBoxIcon.Information);agree.Focus();return;}if(!auto.Checked&&MessageBox.Show(form,"Box 2 is unchecked. The manager will install core packages but will not automatically retrieve game files. Save for manual Get missing assets only? Choose No to check box 2.","Automatic retrieval is off",MessageBoxButtons.YesNo,MessageBoxIcon.Question)!=DialogResult.Yes){auto.Focus();return;}
    CommunitySourceConfig next;if(selected==3&&mode.SelectedIndex==2)next=Import(field.Text);else{var src=new CommunitySource{name="default",enabled=true};if(selected==0){src.type="internet_archive";src.archive_name="openFPGA-Files";}else if(selected==1){src.name="custom";src.type="custom_archive";src.url="https://updater.retrodriven.com";src.index="updater.php";}else if(selected==2){src.type="local";src.local_path=Path.GetFullPath(field.Text);}else if(mode.SelectedIndex==1){src.name="custom";src.type="custom_archive";src.url=field.Text.Trim();src.index=index.Text.Trim();}else{src.type="internet_archive";src.archive_name=field.Text.Trim();}next=new CommunitySourceConfig{sources=new[]{src},use_custom_archive=src.IsCustom};}
    foreach(var src in next.sources.Where(x=>x!=null&&(x.name=="default"||x.name=="custom"||x.enabled==true)))CommunityAssets.ValidateSource(src);next.authorized=true;next.fetch_after_install=auto.Checked;next.Save();form.DialogResult=DialogResult.OK;form.Close();
   }catch(Exception ex){MessageBox.Show(form,ex.Message,"Invalid source");}};return form.ShowDialog(owner)==DialogResult.OK;
  }}

}
public sealed class NamedCommunityAsset {public string file,platform,relative,md5;public long exact,max,slotId;public bool optional;}
public sealed class CommunityArchiveIndex {public CommunityArchiveFile[] files;}
public sealed class CommunityArchiveFile {public string name,md5,sha1,sha256,crc32,size;}
public sealed class CommunityIndexCache {internal readonly System.Collections.Concurrent.ConcurrentDictionary<string,CommunityArchiveFile[]> data=new System.Collections.Concurrent.ConcurrentDictionary<string,CommunityArchiveFile[]>();internal readonly System.Collections.Concurrent.ConcurrentDictionary<string,ILookup<string,CommunityArchiveFile>> names=new System.Collections.Concurrent.ConcurrentDictionary<string,ILookup<string,CommunityArchiveFile>>();internal readonly System.Collections.Concurrent.ConcurrentDictionary<string,string> failures=new System.Collections.Concurrent.ConcurrentDictionary<string,string>();internal readonly System.Collections.Concurrent.ConcurrentDictionary<string,DateTime> failureTimes=new System.Collections.Concurrent.ConcurrentDictionary<string,DateTime>();internal readonly System.Collections.Concurrent.ConcurrentDictionary<string,object> indexGates=new System.Collections.Concurrent.ConcurrentDictionary<string,object>();}
public sealed class AssetReadiness {
 public int required,missing,unresolved;public string[] missingPaths=new string[0];public bool Ready{get{return missing==0&&unresolved==0;}}
 public string Status{get{return unresolved>0?"Manual files / "+unresolved+" unresolved slot(s)":missing>0?"Missing "+missing+" of "+required+" required files":required==0?"No required game files":"Files present "+required+"/"+required;}}
}
// One coordinator per batch: independent network lanes, bounded media reads, one physical SD writer.
public sealed class CommunityTransferCoordinator {
 public readonly SemaphoreSlim Network=new SemaphoreSlim(12),CardRead=new SemaphoreSlim(2),CardWrite=new SemaphoreSlim(1);
 readonly object gate=new object();long net,read,lastNet,lastRead,lastTick=System.Diagnostics.Stopwatch.GetTimestamp();double nr,rr;
 public void Net(long n){Interlocked.Add(ref net,n);} public void Read(long n){Interlocked.Add(ref read,n);}
 public string Status(){lock(gate){long now=System.Diagnostics.Stopwatch.GetTimestamp(),a=Interlocked.Read(ref net),b=Interlocked.Read(ref read);double sec=(now-lastTick)/(double)System.Diagnostics.Stopwatch.Frequency;if(sec>=0.5){nr=(a-lastNet)/sec/1048576;rr=(b-lastRead)/sec/1048576;lastTick=now;lastNet=a;lastRead=b;}return "Network "+nr.ToString("F1")+" MiB/s | SD verify "+rr.ToString("F1")+" MiB/s | "+(a/1048576.0).ToString("F0")+" MiB downloaded";}}
 sealed class Lease:IDisposable {readonly SemaphoreSlim s;public Lease(SemaphoreSlim x){s=x;}public void Dispose(){s.Release();}}
 public static IDisposable Take(SemaphoreSlim s,CancellationToken t){s.Wait(t);return new Lease(s);}
}
public static class CommunityAssets {
 public static AssetReadiness Inspect(LibraryCore c,string sd){
  var a=new AssetReadiness();try{
   var plan=Plan(c,sd);var required=plan.Where(x=>!x.optional).ToArray();var missing=new List<string>();
   a.required=required.Length;foreach(var x in required){try{var f=new FileInfo(Manager.Safe(sd,x.relative));if(!f.Exists||f.Length<=0||x.exact>0&&f.Length!=x.exact||x.max>0&&f.Length>x.max)missing.Add(x.relative);}catch{missing.Add(x.relative);}}
   a.missing=missing.Count;a.missingPaths=missing.ToArray();
   var slots=Parse(Manager.Safe(sd,"Cores/"+c.identifier+"/data.json"),"data");if(slots==null||Str(slots,"magic")!="APF_VER_1"){a.unresolved++;return a;}
   foreach(var ob in ArrayOf(Get(slots,"data_slots"))){var s=Obj(ob);if(s==null||String.Equals(Str(s,"required"),"False",StringComparison.OrdinalIgnoreCase))continue;long bits=Num(Get(s,"parameters"));if((bits&16)!=0){if(!required.Any())a.unresolved++;continue;}if(!required.Any(x=>x.slotId==Num(Get(s,"id"))))a.unresolved++;}
   return a;
  }catch{a.unresolved++;return a;}
 }
 public static bool HasIssues(string result){return String.IsNullOrEmpty(result)||Regex.IsMatch(result,@"[1-9]\d* required missing/unverified")||result.Contains("not processed (stopped)")||result.Contains("manual required slots")||result.Contains("No fixed named");}
 static bool Compatible(NamedCommunityAsset a,CommunityArchiveFile e){if(e==null)return false;long n;if(Int64.TryParse(e.size,out n)&&(a.exact>0&&n!=a.exact||a.max>0&&n>a.max))return false;return !Hex(a.md5,32)||!Hex(e.md5,32)||Match(a.md5,e.md5);}
 static NamedCommunityAsset ReceiptAsset(NamedCommunityAsset a,CommunityArchiveFile e){if(Hex(a.md5,32)||e==null||!Hex(e.md5,32))return a;return new NamedCommunityAsset{relative=a.relative,md5=e.md5,exact=a.exact,max=a.max};}

 static Dictionary<string,object> Obj(object o){return o as Dictionary<string,object>;}
 static object Get(Dictionary<string,object> d,string k){object o;return d!=null&&d.TryGetValue(k,out o)?o:null;}
 static string Str(Dictionary<string,object> d,string k){return Convert.ToString(Get(d,k));}
 static long Num(object v){try{string s=Convert.ToString(v);return s.StartsWith("0x",StringComparison.OrdinalIgnoreCase)?Convert.ToInt64(s.Substring(2),16):Convert.ToInt64(s);}catch{return 0;}}
 static IEnumerable<object> ArrayOf(object v){var e=v as IEnumerable;if(e==null||v is string)return new object[0];return e.Cast<object>();}
 static Dictionary<string,object> Parse(string path,string section){if(!File.Exists(path)||new FileInfo(path).Length>2*1024*1024)return null;return Obj(Get(new JavaScriptSerializer().Deserialize<Dictionary<string,object>>(File.ReadAllText(path)),section));}
 static bool SafeRel(string s){return !String.IsNullOrWhiteSpace(s)&&s.Length<=255&&!s.Contains(":")&&!s.StartsWith("/")&&!s.StartsWith("\\")&&!s.Split('/','\\').Any(p=>p=="."||p==".."||p==""||p.EndsWith(".")||p.EndsWith(" ")||p.IndexOfAny(Path.GetInvalidFileNameChars())>=0);}
 static bool IsProtected(string file,string name,long bits){string ext=Path.GetExtension(file).ToLowerInvariant();return (bits&4)!=0||(bits&16)!=0||new[]{".log",".sav",".srm",".nv",".nvr",".eeprom",".key",".zip",".7z",".exe",".dll",".bat",".ps1",".cmd",".json",".ini",".cfg"}.Contains(ext)||Regex.IsMatch(Path.GetFileName(file)+" "+name,@"(?i)(license|licence|jtbeta|beta.?key|save.?state|eeprom|nvram)");}
 static void Add(List<NamedCommunityAsset> list,LibraryCore c,string[] platforms,Dictionary<string,object> slot,string file,string prefix="",string md5=null){if(!SafeRel(file))return;long bits=Num(Get(slot,"parameters"));if(IsProtected(file,Str(slot,"name"),bits))return;int platform=(int)((bits>>24)&3);if(platform>=platforms.Length)return;string id=platforms[platform];if(!SafeRel(id)||id.Contains("/")||id.Contains("\\"))return;string name=file.Replace('\\','/');if(!String.IsNullOrWhiteSpace(prefix)){prefix=prefix.TrimEnd('/','\\');if(!SafeRel(prefix))return;name=prefix.Replace('\\','/')+"/"+name;}string relative="Assets/"+id+"/"+((bits&2)!=0?c.identifier:"common")+"/"+name;list.Add(new NamedCommunityAsset{file=name,platform=id,relative=relative,slotId=Num(Get(slot,"id")),md5=String.IsNullOrWhiteSpace(md5)?Str(slot,"md5"):md5,exact=Num(Get(slot,"size_exact")),max=Num(Get(slot,"size_maximum")),optional=String.Equals(Str(slot,"required"),"False",StringComparison.OrdinalIgnoreCase)});}
 public static List<NamedCommunityAsset> Plan(LibraryCore c,string sd){var assets=new List<NamedCommunityAsset>();if(c.requires_license!=false||LibraryService.IsBazset(c))return assets;var cfg=Parse(Manager.Safe(sd,"Cores/"+c.identifier+"/core.json"),"core");var slots=Parse(Manager.Safe(sd,"Cores/"+c.identifier+"/data.json"),"data");if(cfg==null||slots==null||Str(cfg,"magic")!="APF_VER_1"||Str(slots,"magic")!="APF_VER_1")return assets;var platforms=ArrayOf(Get(Obj(Get(cfg,"metadata")),"platform_ids")).Select(Convert.ToString).ToArray();if(platforms.Length==0)return assets;var byId=new Dictionary<long,Dictionary<string,object>>();foreach(var ob in ArrayOf(Get(slots,"data_slots"))){var slot=Obj(ob);if(slot==null)continue;byId[Num(Get(slot,"id"))]=slot;Add(assets,c,platforms,slot,Str(slot,"filename"));foreach(var alt in ArrayOf(Get(slot,"alternate_filenames")))Add(assets,c,platforms,slot,Convert.ToString(alt));}
   if(byId.Values.Any(s=>(Num(Get(s,"parameters"))&16)!=0)){foreach(var p in platforms){string folder=Manager.Safe(sd,"Assets/"+p+"/"+c.identifier);if(!Directory.Exists(folder))continue;var todo=new Stack<string>();todo.Push(folder);while(todo.Count>0){var dir=todo.Pop();foreach(var sub in Directory.GetDirectories(dir))if((File.GetAttributes(sub)&FileAttributes.ReparsePoint)==0)todo.Push(sub);foreach(var file in Directory.GetFiles(dir,"*.json")){if((File.GetAttributes(file)&FileAttributes.ReparsePoint)!=0)continue;try{var instance=Parse(file,"instance");if(instance==null||Str(instance,"magic")!="APF_VER_1")continue;foreach(var item in ArrayOf(Get(instance,"data_slots"))){var inst=Obj(item);Dictionary<string,object> slot;if(inst!=null&&byId.TryGetValue(Num(Get(inst,"id")),out slot))Add(assets,c,platforms,slot,Str(inst,"filename"),Str(instance,"data_path"),Str(inst,"md5"));}}catch{}}}}}
   return assets.GroupBy(x=>x.relative,StringComparer.OrdinalIgnoreCase).Where(g=>g.Select(x=>x.md5??"").Where(x=>x.Length>0).Distinct(StringComparer.OrdinalIgnoreCase).Count()<=1&&g.Select(x=>x.exact).Where(x=>x>0).Distinct().Count()<=1).Select(g=>{var item=g.OrderByDescending(x=>!String.IsNullOrWhiteSpace(x.md5)).ThenByDescending(x=>x.exact).First();item.optional=g.All(x=>x.optional);return item;}).ToList();
 }
 public static void ValidateSource(CommunitySource s){if(s.IsLocal){if(!Directory.Exists(s.local_path))throw new Exception("Local asset source folder not found.");return;}if(s.IsCustom){Uri u;if(!Uri.TryCreate(s.url,UriKind.Absolute,out u)||u.Scheme!="https"||!String.IsNullOrEmpty(u.UserInfo)||!String.IsNullOrEmpty(u.Query)||!String.IsNullOrEmpty(u.Fragment)||!SafeRel(s.index))throw new Exception("Custom source requires an HTTPS base URL and safe relative index path.");return;}if(s.type!="internet_archive"&&s.type!="core_specific_archive")throw new Exception("Unsupported archive source: "+s.type);if(String.IsNullOrWhiteSpace(s.archive_name)||!Regex.IsMatch(s.archive_name,@"^[A-Za-z0-9_.-]{1,180}$"))throw new Exception("Invalid Internet Archive identifier.");}
 static string Esc(string relative){return String.Join("/",relative.Split('/').Select(Uri.EscapeDataString));}
 static string[] Candidates(NamedCommunityAsset asset){return new[]{asset.platform+"/"+asset.file,asset.file,asset.platform+"/"+Path.GetFileName(asset.file),Path.GetFileName(asset.file)}.Distinct(StringComparer.OrdinalIgnoreCase).ToArray();}
 static string IndexUrl(CommunitySource s){return s.IsCustom?s.url.TrimEnd('/')+"/"+Esc(s.index):"https://archive.org/metadata/"+Uri.EscapeDataString(s.archive_name);}
 static string FileUrl(CommunitySource s,string name){return s.IsCustom?s.url.TrimEnd('/')+"/"+Esc(name):"https://archive.org/download/"+Uri.EscapeDataString(s.archive_name)+"/"+Esc(name);}
 static void Fetch(string url,string path,long max,Action<int> progress=null,CancellationToken token=default(CancellationToken),Action<long> bytes=null){token.ThrowIfCancellationRequested();if(Manager.NetworkDisabled)throw new Exception("Offline mode: remote assets unavailable.");ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;var req=(HttpWebRequest)WebRequest.Create(url);req.UserAgent="BAZSET Pocket Manager/0.3";req.Timeout=25000;req.ReadWriteTimeout=30000;req.ServicePoint.ConnectionLimit=Math.Max(req.ServicePoint.ConnectionLimit,16);using(var registration=token.Register(()=>req.Abort()))using(var resp=(HttpWebResponse)req.GetResponse()){if(resp.ResponseUri.Scheme!="https"||resp.ContentLength>max)throw new Exception("Unexpected remote asset or size.");using(var stream=resp.GetResponseStream())using(var dest=new FileStream(path,FileMode.CreateNew,FileAccess.Write,FileShare.None)){byte[] buf=new byte[65536];int n,last=-10;long total=0;while((n=stream.Read(buf,0,buf.Length))>0){token.ThrowIfCancellationRequested();total+=n;if(total>max)throw new Exception("Remote file exceeds allowed size.");dest.Write(buf,0,n);if(bytes!=null)bytes(n);if(progress!=null&&resp.ContentLength>0){int pct=(int)(100*total/resp.ContentLength);if(pct-last>=10||pct==100){last=pct;progress(pct);}}}}}}
 static bool Hex(string s,int length){return !String.IsNullOrEmpty(s)&&s.Length==length&&Regex.IsMatch(s,@"^[a-fA-F0-9]+$");}
 static string Digest(string path,HashAlgorithm h,CancellationToken token=default(CancellationToken),Action<long> bytes=null){using(h)using(var f=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.Read,262144,FileOptions.SequentialScan)){byte[] buf=new byte[262144];int n;while((n=f.Read(buf,0,buf.Length))>0){token.ThrowIfCancellationRequested();h.TransformBlock(buf,0,n,buf,0);if(bytes!=null)bytes(n);}h.TransformFinalBlock(new byte[0],0,0);return BitConverter.ToString(h.Hash).Replace("-","").ToLowerInvariant();}}
 static readonly uint[] table=Enumerable.Range(0,256).Select(i=>{uint v=(uint)i;for(int j=0;j<8;j++)v=(v&1)!=0?0xedb88320u^(v>>1):v>>1;return v;}).ToArray();
 static string Crc32(string file,CancellationToken token=default(CancellationToken),Action<long> bytes=null){uint crc=0xffffffffu;using(var f=new FileStream(file,FileMode.Open,FileAccess.Read,FileShare.Read,262144,FileOptions.SequentialScan)){byte[] buf=new byte[262144];int n;while((n=f.Read(buf,0,buf.Length))>0){token.ThrowIfCancellationRequested();for(int i=0;i<n;i++)crc=table[(crc^buf[i])&255]^(crc>>8);if(bytes!=null)bytes(n);}}return (crc^0xffffffffu).ToString("x8");}
 static bool Match(string a,string b){return String.Equals(a,b,StringComparison.OrdinalIgnoreCase);}
 static bool Verify(string file,NamedCommunityAsset asset,CommunityArchiveFile entry,CancellationToken token=default(CancellationToken),Action<long> bytes=null){long n=new FileInfo(file).Length;if(n<=0||asset.exact>0&&n!=asset.exact||asset.max>0&&n>asset.max)return false;if(Hex(asset.md5,32)&&!Match(Digest(file,MD5.Create(),token,bytes),asset.md5))return false;if(entry==null)return true;long declared;if(Int64.TryParse(entry.size,out declared)&&declared!=n)return false;if(Hex(entry.sha256,64))return Match(Digest(file,SHA256.Create(),token,bytes),entry.sha256);if(Hex(entry.sha1,40))return Match(Digest(file,SHA1.Create(),token,bytes),entry.sha1);if(Hex(entry.md5,32))return Match(Digest(file,MD5.Create(),token,bytes),entry.md5);if(Hex(entry.crc32,8))return Match(Crc32(file,token,bytes),entry.crc32);return false;}
 static CommunityArchiveFile[] Index(CommunitySource src,string temp,CancellationToken token){string path=Path.Combine(temp,"archive-index.json");Fetch(IndexUrl(src),path,32L*1024*1024,null,token);var value=new JavaScriptSerializer{MaxJsonLength=32*1024*1024,RecursionLimit=100}.Deserialize<CommunityArchiveIndex>(File.ReadAllText(path));if(value==null||value.files==null||value.files.Length>500000)throw new Exception("Invalid asset index.");return value.files.Where(x=>x!=null&&SafeRel(x.name)).ToArray();}
 static bool SourcePermits(CommunitySource src,string filename){if(src.files!=null&&src.files.Length>0&&!src.files.Contains(Path.GetFileName(filename),StringComparer.OrdinalIgnoreCase))return false;if(src.file_extensions!=null&&src.file_extensions.Length>0&&!src.file_extensions.Select(x=>x.TrimStart('.')).Contains(Path.GetExtension(filename).TrimStart('.'),StringComparer.OrdinalIgnoreCase))return false;return true;}
 static string LocalFile(CommunitySource src,NamedCommunityAsset a){foreach(var rel in new[]{a.relative}.Concat(Candidates(a))){try{var f=Manager.Safe(src.local_path,rel);if(File.Exists(f)&&Verify(f,a,null))return f;}catch{}}return null;}
 static CommunityArchiveFile Select(CommunitySource src,NamedCommunityAsset a,ILookup<string,CommunityArchiveFile> index){foreach(var key in Candidates(a)){var hits=index[key].Where(x=>SourcePermits(src,x.name)).ToArray();if(hits.Length==1&&(Hex(hits[0].sha256,64)||Hex(hits[0].sha1,40)||Hex(hits[0].md5,32)||Hex(hits[0].crc32,8)))return hits[0];}return null;}
 static string IndexCachePath(string key){using(var h=SHA256.Create()){return Path.Combine(Manager.Data,"community-source-index",BitConverter.ToString(h.ComputeHash(System.Text.Encoding.UTF8.GetBytes(key))).Replace("-","")+".json");}}
 static CommunityArchiveFile[] ReadIndexCache(string path){var fs=new FileInfo(path);if(!fs.Exists||fs.Length>32L*1024*1024)return null;var x=new JavaScriptSerializer{MaxJsonLength=32*1024*1024,RecursionLimit=100}.Deserialize<CommunityArchiveIndex>(File.ReadAllText(path));return x==null||x.files==null||x.files.Length>500000?null:x.files.Where(f=>f!=null&&SafeRel(f.name)).ToArray();}
 static CommunityArchiveFile[] CachedIndex(CommunitySource src,string temp,CommunityIndexCache cache,Action<string> log,CancellationToken token){string key=IndexUrl(src);lock(cache.indexGates.GetOrAdd(key,k=>new object())){CommunityArchiveFile[] result;string error;if(cache.data.TryGetValue(key,out result)){log("Reusing verified source index ("+result.Length+" entries).");return result;}DateTime failTime;if(cache.failures.TryGetValue(key,out error)&&cache.failureTimes.TryGetValue(key,out failTime)&&DateTime.UtcNow-failTime<TimeSpan.FromSeconds(45))throw new Exception("Source index temporarily unavailable (will retry after cooldown): "+error);try{string p=IndexCachePath(key);try{if(File.Exists(p)&&File.GetLastWriteTimeUtc(p)>DateTime.UtcNow.AddHours(-6)){result=ReadIndexCache(p);if(result!=null){cache.data[key]=result;log("Source index loaded from local metadata cache: "+result.Length+" entries.");return result;}}}catch{}token.ThrowIfCancellationRequested();try{result=null;TransferRetry.Run(()=>{try{File.Delete(Path.Combine(temp,"archive-index.json"));result=Index(src,temp,token);}catch{try{File.Delete(Path.Combine(temp,"archive-index.json"));}catch{}throw;}},token,log,"source index",3);try{Directory.CreateDirectory(Path.GetDirectoryName(p));string pending=p+"."+Guid.NewGuid().ToString("N")+".tmp";try{File.WriteAllText(pending,new JavaScriptSerializer{MaxJsonLength=32*1024*1024}.Serialize(new CommunityArchiveIndex{files=result}));if(File.Exists(p))File.Replace(pending,p,null);else File.Move(pending,p);}finally{if(File.Exists(pending))File.Delete(pending);}}catch{}}catch{token.ThrowIfCancellationRequested();result=File.Exists(p)&&File.GetLastWriteTimeUtc(p)>DateTime.UtcNow.AddDays(-7)?ReadIndexCache(p):null;if(result==null)throw;log("Source index refresh failed; using previously cached metadata, with file checksum verification.");}cache.data[key]=result;log("Source index loaded: "+result.Length+" entries (reused for this batch).");return result;}catch(Exception e){cache.failures[key]=e.Message;cache.failureTimes[key]=DateTime.UtcNow;throw;}}}
 public static bool TryBazsetRom(Core c,Game g,string output,string temp,CommunitySourceConfig cfg,CommunityIndexCache cache,Action<string> log,CancellationToken token){
  if(cfg==null||!cfg.authorized||!Hex(g.sha256,64)||g.size<=0)return false;var src=cfg.For(c.core_ids[0])??cfg.For(c.id);if(src==null||src.IsLocal||Manager.NetworkDisabled)return false;
  token.ThrowIfCancellationRequested();try{ValidateSource(src);var rows=CachedIndex(src,temp,cache,log,token);string key=IndexUrl(src);ILookup<string,CommunityArchiveFile> names;lock(cache){if(!cache.names.TryGetValue(key,out names)){names=rows.ToLookup(x=>x.name,StringComparer.OrdinalIgnoreCase);cache.names[key]=names;}}
  var paths=new[]{g.canonical_output,g.output}.Concat(g.legacy_outputs??new string[0]).Where(SafeRel).Distinct(StringComparer.OrdinalIgnoreCase);var candidates=new List<string>();foreach(var path in paths){string p=path.Replace('\\','/');var parts=p.Split('/');candidates.Add(p);if(parts.Length>=4){candidates.Add(String.Join("/",parts.Skip(1)));candidates.Add(parts[1]+"/"+Path.GetFileName(p));}candidates.Add(Path.GetFileName(p));}foreach(string k in candidates.Distinct(StringComparer.OrdinalIgnoreCase)){var matches=names[k].Where(x=>SourcePermits(src,x.name)&&(!Hex(x.sha256,64)||Match(x.sha256,g.sha256))).Where(x=>{long n;return Int64.TryParse(x.size,out n)&&n==g.size;}).ToArray();if(matches.Length!=1)continue;var item=matches[0];string file=Path.Combine(temp,Guid.NewGuid().ToString("N")+".rom.part");try{log("  Online: "+g.title+" (checking exact recipe SHA-256)");string url=FileUrl(src,item.name);if(!FastAssetDownload.TryFetch(url,file,g.size,g.size,null,token))Fetch(url,file,g.size,null,token);if(!Manager.Match(file,g.sha256)){log("  Online file did not match this BAZSET recipe; local conversion required.");continue;}Directory.CreateDirectory(Path.GetDirectoryName(output));File.Copy(file,output,true);return Manager.Match(output,g.sha256);}finally{if(File.Exists(file))File.Delete(file);}}
  }catch(Exception e){token.ThrowIfCancellationRequested();log("  Online game source unavailable: "+e.Message);}return false;
 }

 sealed class StagedAsset {public NamedCommunityAsset asset;public string source,destination,sha,originalHash;public NamedCommunityAsset receipt;public bool temporary;}
 sealed class FileReceipt {public long size,ticks;public string md5;}
 sealed class ResumeReceipts {
  readonly string path;readonly object gate=new object();Dictionary<string,FileReceipt> data=new Dictionary<string,FileReceipt>(StringComparer.OrdinalIgnoreCase);int dirty;
  public ResumeReceipts(string sd,LibraryCore c,uint? serial,bool enabled){if(!enabled||!serial.HasValue)return;try{using(var h=SHA256.Create()){string key=BitConverter.ToString(h.ComputeHash(System.Text.Encoding.UTF8.GetBytes(serial.Value.ToString("X8")+"|"+c.identifier))).Replace("-","");path=Path.Combine(Manager.Data,"community-asset-receipts",key+".json");}if(File.Exists(path)&&new FileInfo(path).Length<8*1024*1024){var x=new JavaScriptSerializer{MaxJsonLength=8*1024*1024}.Deserialize<Dictionary<string,FileReceipt>>(File.ReadAllText(path));if(x!=null)data=new Dictionary<string,FileReceipt>(x,StringComparer.OrdinalIgnoreCase);}}catch{}}
  public bool Hit(string file,NamedCommunityAsset a){if(path==null||!Hex(a.md5,32))return false;try{var f=new FileInfo(file);FileReceipt rec;lock(gate)return data.TryGetValue(a.relative,out rec)&&f.Exists&&f.Length==rec.size&&f.LastWriteTimeUtc.Ticks==rec.ticks&&Match(rec.md5,a.md5)&&f.Length>0&&(a.exact<=0||f.Length==a.exact)&&(a.max<=0||f.Length<=a.max);}catch{return false;}}
  public void Remember(string file,NamedCommunityAsset a){if(path==null||!Hex(a.md5,32))return;try{var f=new FileInfo(file);lock(gate){data[a.relative]=new FileReceipt{size=f.Length,ticks=f.LastWriteTimeUtc.Ticks,md5=a.md5};if(++dirty>=16)Save();}}catch{}}
  public void Save(){if(path==null)return;lock(gate){if(dirty==0)return;string tmp=path+"."+Guid.NewGuid().ToString("N")+".tmp";try{Directory.CreateDirectory(Path.GetDirectoryName(path));File.WriteAllText(tmp,new JavaScriptSerializer{MaxJsonLength=8*1024*1024}.Serialize(data));if(File.Exists(path))File.Replace(tmp,path,null);else File.Move(tmp,path);dirty=0;}catch{}finally{try{File.Delete(tmp);}catch{}}}}
 }
 sealed class AggregateRate {
  long bytes;long lastBytes,lastTick=System.Diagnostics.Stopwatch.GetTimestamp();double rate;readonly object gate=new object();
  public void Add(long n){Interlocked.Add(ref bytes,n);}
  public string Text(){lock(gate){long now=System.Diagnostics.Stopwatch.GetTimestamp(),b=Interlocked.Read(ref bytes);double dt=(now-lastTick)/(double)System.Diagnostics.Stopwatch.Frequency;if(dt>=0.75){rate=(b-lastBytes)/dt/1048576.0;lastBytes=b;lastTick=now;}return " | net "+rate.ToString("F1")+" MiB/s combined | "+(b/1048576.0).ToString("F1")+" MiB transferred";}}
 }
 public static string Sync(LibraryCore c,string sd,CommunitySourceConfig config,Action<string> log,bool sandbox=false,Action<int,string> progress=null,CommunityIndexCache cache=null,Func<bool> cancelled=null,CancellationToken token=default(CancellationToken),string[] requestedAssets=null,uint? serial=null,bool fastResume=false,CommunityTransferCoordinator coordinator=null){
  token.ThrowIfCancellationRequested();if(!sandbox&&!serial.HasValue)serial=CommunityPresentation.ArtChange.Identity(sd);LibraryService.RequireCard(sd,serial,sandbox);
  if(!config.authorized)throw new Exception("Configure an authorized asset source before retrieving files.");if(!LibraryService.Installable(c))throw new Exception("Use the original developer for this core's licensing or asset requirements.");var src=config.For(c.identifier);if(src==null)throw new Exception("No enabled source for this core.");ValidateSource(src);if(Manager.NetworkDisabled&&!src.IsLocal)throw new Exception("Offline mode: select a local asset source or enable online mode in Settings.");
  var plan=Plan(c,sd);if(requestedAssets!=null){var set=new HashSet<string>(requestedAssets,StringComparer.OrdinalIgnoreCase);plan=plan.Where(a=>set.Contains(a.relative)).ToList();}if(plan.Count==0){var check=Inspect(c,sd);return check.Ready?"No required game files declared.":"No fixed named downloadable assets declared | "+check.unresolved+" manual required slots. Use the developer's loader or your own game library.";}
  string temp=Path.Combine(Path.GetTempPath(),"bpm-assets-"+Guid.NewGuid().ToString("N"));Directory.CreateDirectory(temp);
  int installed=0,present=0,missing=0,optionalMissing=0,processed=0;object logLock=new object();Action<string> say=m=>{lock(logLock)log(m);};var rate=new AggregateRate();coordinator=coordinator??new CommunityTransferCoordinator();var receipts=new ResumeReceipts(sd,c,serial,fastResume);
  var totalWatch=System.Diagnostics.Stopwatch.StartNew();Action<int,string> show=(n,m)=>{if(progress!=null)progress(n,m+rate.Text()+" | "+coordinator.Status());};
  Action<NamedCommunityAsset,bool,bool,bool> done=(a,ok,wasPresent,stopped)=>{if(ok){if(wasPresent)Interlocked.Increment(ref present);else Interlocked.Increment(ref installed);}else if(!stopped){if(a.optional)Interlocked.Increment(ref optionalMissing);else Interlocked.Increment(ref missing);}if(!stopped||ok)Interlocked.Increment(ref processed);int n=Volatile.Read(ref processed);show(n*100/plan.Count,"Game files "+n+"/"+plan.Count+" checked | "+c.Title);};
  cache=cache??new CommunityIndexCache();ILookup<string,CommunityArchiveFile> index=null;string indexError=null;string cardError=null;
  try{
   if(!src.IsLocal&&plan.Any(a=>SourcePermits(src,a.file))){show(-1,"Reading game-file source index");say("INDEX START | "+c.identifier);try{var rows=CachedIndex(src,temp,cache,say,token);string key=IndexUrl(src);lock(cache){if(!cache.names.TryGetValue(key,out index)){index=rows.ToLookup(x=>x.name,StringComparer.OrdinalIgnoreCase);cache.names[key]=index;}}}catch(Exception e){indexError=e.Message;say("INDEX ERROR | "+indexError);}}
   int workers=src.IsLocal?2:8;ServicePointManager.DefaultConnectionLimit=Math.Max(ServicePointManager.DefaultConnectionLimit,16);
   say("ASSET PLAN | "+c.identifier+" | "+plan.Count+" files | "+workers+" download workers | 2 existing-file workers | shared card-reader / network / writer limits | bounded staged queue");
   using(var linked=CancellationTokenSource.CreateLinkedTokenSource(token))
   using(var staged=new System.Collections.Concurrent.BlockingCollection<StagedAsset>(8)){
    var ct=linked.Token;
    // The writer runs independently. Download workers can keep receiving while SD readback verification runs.
    var writer=Task.Factory.StartNew(()=>{
     foreach(var job in staged.GetConsumingEnumerable()){
      var a=job.asset;bool ok=false,wasPresent=false;var sw=System.Diagnostics.Stopwatch.StartNew();
      try{
       using(CommunityTransferCoordinator.Take(coordinator.CardWrite,ct)){
        ct.ThrowIfCancellationRequested();LibraryService.RequireCard(sd,serial,sandbox);
        if(File.Exists(job.destination)){
         if(Manager.Match(job.destination,job.sha)){ok=true;wasPresent=true;receipts.Remember(job.destination,job.receipt??a);continue;}
         if(String.IsNullOrEmpty(job.originalHash)||!Manager.Match(job.destination,job.originalHash))throw new IOException("Existing asset changed during repair; preserved.");
         string backup=Manager.Safe(Path.Combine(Manager.Data,"bad-asset-backups",Guid.NewGuid().ToString("N")),a.relative+".bak");Directory.CreateDirectory(Path.GetDirectoryName(backup));File.Copy(job.destination,backup,false);if(!Manager.Match(backup,job.originalHash))throw new IOException("Bad-file backup verification failed; original preserved.");
         ct.ThrowIfCancellationRequested();LibraryService.RequireCard(sd,serial,sandbox);show(-1,"Repair + verify | "+a.file);say("SD REPAIR START | "+a.relative+" | local backup "+backup);
         CommunityPresentation.WriteVerified(job.source,job.destination,job.sha,true);ok=true;receipts.Remember(job.destination,job.receipt??a);say("SD REPAIR VERIFIED | "+a.relative);continue;
        }
       string pending=job.destination+".bpm-"+Guid.NewGuid().ToString("N").Substring(0,8)+".tmp";long length=new FileInfo(job.source).Length;if(!sandbox&&new DriveInfo(Path.GetPathRoot(sd)).AvailableFreeSpace<length+1048576){cardError="Not enough free space on Pocket SD card for "+a.relative;linked.Cancel();throw new IOException(cardError);}
       show(-1,"SD write + verify | "+a.file);say("SD WRITE START | "+a.relative+" | "+length+" bytes");
       Directory.CreateDirectory(Path.GetDirectoryName(job.destination));
       try{File.Copy(job.source,pending,false);ct.ThrowIfCancellationRequested();if(!Manager.Match(pending,job.sha))throw new IOException("SD copy failed SHA-256.");LibraryService.RequireCard(sd,serial,sandbox);File.Move(pending,job.destination);ok=true;receipts.Remember(job.destination,job.receipt??a);say("SD WRITE VERIFIED | "+a.relative+" | "+length+" bytes | "+sw.Elapsed.TotalSeconds.ToString("F2")+" s | "+(length/1048576.0/Math.Max(0.001,sw.Elapsed.TotalSeconds)).ToString("F1")+" MiB/s copy+readback");}
       finally{try{LibraryService.RequireCard(sd,serial,sandbox);File.Delete(pending);}catch{}}
        }
       }catch(Exception e){say((ct.IsCancellationRequested?"SD CANCELLED | ":"SD ERROR | ")+a.relative+" | "+e.GetType().Name+" | "+e.Message);try{LibraryService.RequireCard(sd,serial,sandbox);}catch(Exception card){cardError=card.Message;try{linked.Cancel();}catch{}}}
      finally{if(job.temporary)try{File.Delete(job.source);}catch{}done(a,ok,wasPresent,ct.IsCancellationRequested);}
     }
    },CancellationToken.None,TaskCreationOptions.LongRunning,TaskScheduler.Default);
    try{
     Action<NamedCommunityAsset,ParallelLoopState> work=(a,state)=>{
      if(ct.IsCancellationRequested||cancelled!=null&&cancelled()){state.Stop();return;}
      string path=null;bool temporary=false,enqueued=false,ok=false,wasPresent=false;
      try{
       bool permitted=SourcePermits(src,a.file);
       string destination=Manager.Safe(sd,a.relative);
       CommunityArchiveFile item=!permitted||src.IsLocal||index==null?null:Select(src,a,index);
        bool compatible=item!=null&&Compatible(a,item);var receipt=ReceiptAsset(a,compatible?item:null);string originalHash=null;
        if(src.IsLocal&&permitted)path=LocalFile(src,a);
        if(File.Exists(destination)){
         if(receipts.Hit(destination,receipt)){ok=wasPresent=true;say("PRESENT RECEIPT | "+a.relative);return;}
         using(CommunityTransferCoordinator.Take(coordinator.CardRead,ct)){
          bool apfValid=Verify(destination,a,null,ct,coordinator.Read);
         bool verified=apfValid&&(Hex(a.md5,32)||(compatible&&Verify(destination,a,item,ct,coordinator.Read))||(src.IsLocal&&path!=null&&Manager.Match(destination,Manager.Hash(path)))||(!compatible&&path==null&&a.exact>0));
         if(verified){ok=wasPresent=true;receipts.Remember(destination,receipt);say("PRESENT CHECKED | "+a.relative);return;}
         if(apfValid&&!compatible&&path==null){say("PRESENT UNVERIFIED (preserved) | "+a.relative);return;}
         originalHash=Digest(destination,SHA256.Create(),ct,coordinator.Read);say("PRESENT INVALID | "+a.relative+" | will repair only from verified source");
          }
        }
        if(!permitted){say((a.optional?"OPTIONAL":"REQUIRED")+" SOURCE EXCLUDED | "+a.relative);return;}
        if(src.IsLocal){if(path==null){say("LOCAL MISSING | "+a.relative);return;}}
        else{
         if(index==null)throw new IOException("Asset index unavailable: "+indexError);
         if(item==null){say((a.optional?"OPTIONAL":"REQUIRED")+" SOURCE MISSING | "+a.relative);return;}
         if(!compatible){say("SOURCE INCOMPATIBLE | "+a.relative+" | declared size or checksum differs");return;}
        path=Path.Combine(temp,Guid.NewGuid().ToString("N")+".part");temporary=true;
        long limit=a.exact>0?a.exact:a.max>0?a.max:128L*1024*1024;long declared;if(Int64.TryParse(item.size,out declared)&&declared>0)limit=Math.Min(limit,declared);long max=Math.Min(limit,512L*1024*1024);string url=FileUrl(src,item.name);
        using(CommunityTransferCoordinator.Take(coordinator.Network,ct)){
         var sw=System.Diagnostics.Stopwatch.StartNew();say("NET START | "+a.relative+" | declared "+declared+" bytes");
        Action<int> report=pct=>show(Volatile.Read(ref processed)*100/plan.Count,"Download "+a.file+" "+pct+"% | "+Volatile.Read(ref processed)+"/"+plan.Count+" files");
        TransferRetry.Run(()=>{
         try{using(var deadline=CancellationTokenSource.CreateLinkedTokenSource(ct)){deadline.CancelAfter(TimeSpan.FromMinutes(declared>64L*1024*1024?12:5));if(!FastAssetDownload.TryFetchWithBytes(url,path,declared,max,report,deadline.Token,n=>{rate.Add(n);coordinator.Net(n);}))Fetch(url,path,max,report,deadline.Token,n=>{rate.Add(n);coordinator.Net(n);});}ct.ThrowIfCancellationRequested();if(!Verify(path,a,item))throw new IOException("Source file failed declared checksum or size.");}
         catch{try{File.Delete(path);}catch{}throw;}
        },ct,say,a.relative);
        say("NET VERIFIED | "+a.relative+" | "+new FileInfo(path).Length+" bytes | "+sw.Elapsed.TotalSeconds.ToString("F2")+" s"+rate.Text());
         }
       }
       ct.ThrowIfCancellationRequested();var sha=item!=null&&Hex(item.sha256,64)?item.sha256:Manager.Hash(path);staged.Add(new StagedAsset{asset=a,source=path,destination=destination,sha=sha,temporary=temporary,receipt=receipt,originalHash=originalHash},ct);enqueued=true;
      }catch(Exception e){say((ct.IsCancellationRequested?"CANCELLED | ":"ASSET ERROR | ")+a.relative+" | "+e.GetType().Name+" | "+e.Message);if(ct.IsCancellationRequested)state.Stop();}
      finally{if(!enqueued){if(temporary&&path!=null)try{File.Delete(path);}catch{}done(a,ok,wasPresent,ct.IsCancellationRequested);}}
           };
      // Partition before hashing; existing files cannot occupy the missing-file download lane.
      var existing=new List<NamedCommunityAsset>();var absent=new List<NamedCommunityAsset>();
      foreach(var a in plan){ct.ThrowIfCancellationRequested();if(File.Exists(Manager.Safe(sd,a.relative)))existing.Add(a);else absent.Add(a);}
      say("PIPELINE | "+c.identifier+" | "+existing.Count+" existing | "+absent.Count+" missing | independent lanes");
      var checker=Task.Factory.StartNew(()=>Parallel.ForEach(existing,new ParallelOptions{MaxDegreeOfParallelism=2},work),CancellationToken.None,TaskCreationOptions.LongRunning,TaskScheduler.Default);
      try{Parallel.ForEach(absent,new ParallelOptions{MaxDegreeOfParallelism=workers},work);}finally{checker.GetAwaiter().GetResult();}
     }finally{staged.CompleteAdding();try{writer.GetAwaiter().GetResult();}catch(Exception e){say("WRITER ERROR | "+e.Message);throw;}}
   }
   if(cardError!=null)throw new IOException("SD card unavailable: "+cardError);
   var finalCheck=Inspect(c,sd);if(requestedAssets==null)missing=Math.Max(missing,finalCheck.missing);string result=installed+" assets installed/repaired | "+present+" already present | "+missing+" required missing/unverified | "+optionalMissing+" optional unavailable"+(finalCheck.unresolved>0?" | "+finalCheck.unresolved+" manual required slots":"")+(processed<plan.Count?" | "+(plan.Count-processed)+" not processed (stopped)":"");say("ASSET TOTAL | "+c.identifier+" | "+result+" | "+totalWatch.Elapsed.TotalSeconds.ToString("F1")+" s"+rate.Text());return result;
  }finally{receipts.Save();try{Directory.Delete(temp,true);}catch(Exception e){say("TEMP CLEANUP ERROR | "+e.Message);}}
 }
}
