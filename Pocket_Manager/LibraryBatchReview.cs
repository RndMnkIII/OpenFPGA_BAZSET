using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Collections.Generic;
using System.Web.Script.Serialization;
using System.Windows.Forms;
public sealed class LibraryBatchPreferences {
 public bool includeAnalogizer=false;public string[] categories=new[]{"Arcade","Arcade Multi"}; public string[] excluded=new string[0];
 static string FileName{get{return Path.Combine(Manager.Data,"library-batch.json");}}
 public static LibraryBatchPreferences Load(){try{if(File.Exists(FileName)){var p=new JavaScriptSerializer().Deserialize<LibraryBatchPreferences>(File.ReadAllText(FileName));if(p!=null&&p.categories!=null&&p.excluded!=null)return p;}}catch{}return new LibraryBatchPreferences();}
 public void Save(){try{Directory.CreateDirectory(Manager.Data);string tmp=FileName+"."+Guid.NewGuid().ToString("N")+".tmp";File.WriteAllText(tmp,new JavaScriptSerializer().Serialize(this));if(File.Exists(FileName))File.Replace(tmp,FileName,null);else File.Move(tmp,FileName);}catch{}}
}
public static class LibraryBatchReview {
 public static LibraryCore[] Choose(IWin32Window owner,LibraryCore[] entries,string sd=null){var prefs=LibraryBatchPreferences.Load();var excluded=new HashSet<string>(prefs.excluded,StringComparer.OrdinalIgnoreCase);var all=LibraryService.LatestEligible(entries,true);using(var form=new Form{Text="Unattended Library batch",ClientSize=new Size(900,615),MinimumSize=new Size(900,615),StartPosition=FormStartPosition.CenterParent,BackColor=ArcadeTheme.Bg,ForeColor=ArcadeTheme.Ink,Font=ArcadeTheme.Body(10)}){
  var header=ArcadeTheme.Label("BUILD YOUR POCKET COLLECTION",ArcadeTheme.Cyan,ArcadeTheme.Font("Russo",20));header.SetBounds(16,10,868,38);bool interrupted=false;try{if(LibraryDrive.Ready(sd))interrupted=LibraryBatchCheckpoint.Load(CommunityPresentation.ArtChange.Identity(sd))!=null;}catch{}var sub=ArcadeTheme.Label(interrupted?"Previous batch detected: verified packages and game files will be reused.":"Choose categories and exclude individual cores. Core packages and game files are checked in small groups; only verified cores are ready.",ArcadeTheme.Muted,ArcadeTheme.Body(9));sub.SetBounds(16,49,868,36);
  var analog=new CheckBox{Text="Include Analogizer hardware variants",Checked=prefs.includeAnalogizer,ForeColor=ArcadeTheme.Cyan,Bounds=new Rectangle(16,86,660,28)};var categories=new CheckedListBox{Bounds=new Rectangle(16,120,250,386),BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,CheckOnClick=true};var cores=new CheckedListBox{Bounds=new Rectangle(278,120,605,386),BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,CheckOnClick=true};var categoryNames=all.Select(c=>c.Category).Distinct().OrderBy(c=>c=="Arcade"?0:c=="Arcade Multi"?1:2).ThenBy(c=>c).ToArray();
  foreach(var cat in categoryNames)categories.Items.Add(cat,prefs.categories.Contains(cat,StringComparer.OrdinalIgnoreCase));var select=ArcadeTheme.Button("Include all shown");select.SetBounds(16,517,145,34);var none=ArcadeTheme.Button("Exclude all shown");none.SetBounds(169,517,145,34);var ok=ArcadeTheme.Button("Start batch",true);ok.SetBounds(595,517,170,34);var cancel=ArcadeTheme.Button("Cancel");cancel.SetBounds(773,517,111,34);cancel.DialogResult=DialogResult.Cancel;var summary=ArcadeTheme.Label("",ArcadeTheme.Gold,ArcadeTheme.Body(10,FontStyle.Bold));summary.SetBounds(16,566,868,26);
  LibraryCore[] visible=new LibraryCore[0];bool populating=false;Action count=()=>{summary.Text=cores.CheckedItems.Count+" core packages selected | Missing/bad files use your configured source | Existing cores preserved";ok.Enabled=cores.CheckedItems.Count>0;};
  Action rebuild=()=>{populating=true;var cats=categories.CheckedIndices.Cast<int>().Select(i=>categoryNames[i]).ToArray();visible=all.Where(c=>cats.Contains(c.Category)&&(analog.Checked||!LibraryService.IsAnalogizer(c))).ToArray();cores.Items.Clear();foreach(var c in visible)cores.Items.Add(c.Title+" | "+c.Author+" | "+c.version+" | "+c.identifier.Split('.').Last(),!excluded.Contains(c.identifier));populating=false;count();};
  analog.CheckedChanged+=(s,e)=>rebuild();categories.ItemCheck+=(s,e)=>{if(form.IsHandleCreated)form.BeginInvoke(rebuild);};cores.ItemCheck+=(s,e)=>{if(populating)return;string id=visible[e.Index].identifier;if(e.NewValue==CheckState.Checked)excluded.Remove(id);else excluded.Add(id);if(form.IsHandleCreated)form.BeginInvoke(count);};select.Click+=(s,e)=>{for(int i=0;i<visible.Length;i++)cores.SetItemChecked(i,true);};none.Click+=(s,e)=>{for(int i=0;i<visible.Length;i++)cores.SetItemChecked(i,false);};ok.Click+=(s,e)=>{form.DialogResult=DialogResult.OK;form.Close();};form.Controls.AddRange(new Control[]{header,sub,analog,categories,cores,select,none,ok,cancel,summary});rebuild();if(form.ShowDialog(owner)!=DialogResult.OK)return new LibraryCore[0];prefs.categories=categories.CheckedIndices.Cast<int>().Select(i=>categoryNames[i]).ToArray();prefs.excluded=excluded.ToArray();prefs.includeAnalogizer=analog.Checked;prefs.Save();return cores.CheckedIndices.Cast<int>().Select(i=>visible[i]).ToArray();
 }}
}

// A per-card checkpoint contains only release IDs, versions and phase status.
// It never stores game data, credentials or source paths.
public sealed class LibraryBatchCheckpoint {
 public uint volume;public string[] keys=new string[0],packages=new string[0],assets=new string[0];public bool gameFiles;
 static string FileName(uint volume){return Path.Combine(Manager.Data,"batch-checkpoints",volume.ToString("X8")+".json");}
 public static LibraryBatchCheckpoint Load(uint volume){try{var p=FileName(volume);if(File.Exists(p)){var x=new JavaScriptSerializer().Deserialize<LibraryBatchCheckpoint>(File.ReadAllText(p));if(x!=null&&x.volume==volume&&x.keys!=null&&x.packages!=null&&x.assets!=null&&x.keys.Length==x.packages.Length&&x.keys.Length==x.assets.Length)return x;}}catch{}return null;}
 public static string Key(LibraryCore c){return c.identifier+"|"+c.version;}
 public static LibraryBatchCheckpoint Begin(uint volume,LibraryCore[] items,bool auto){var keys=items.Select(Key).ToArray();var previous=Load(volume);if(previous!=null&&previous.gameFiles==auto&&previous.keys.SequenceEqual(keys,StringComparer.OrdinalIgnoreCase))return previous;return new LibraryBatchCheckpoint{volume=volume,keys=keys,packages=keys.Select(x=>"Pending").ToArray(),assets=keys.Select(x=>auto?"Pending":"Disabled").ToArray(),gameFiles=auto};}
 public void Save(){string p=FileName(volume),tmp=p+"."+Guid.NewGuid().ToString("N")+".tmp";Directory.CreateDirectory(Path.GetDirectoryName(p));try{File.WriteAllText(tmp,new JavaScriptSerializer().Serialize(this));if(File.Exists(p))File.Replace(tmp,p,null);else File.Move(tmp,p);}finally{if(File.Exists(tmp))File.Delete(tmp);}}
 public void Finish(){if(packages.All(x=>x=="Ready")&&assets.All(x=>x=="Ready"||x=="Disabled")){var p=FileName(volume);if(File.Exists(p))File.Delete(p);}else Save();}
}
public sealed class LibraryBatchTrace {
 readonly object gate=new object();public readonly string PathName;
 public LibraryBatchTrace(string kind="community-batch"){string name=kind+"-"+DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,6)+".log";Exception failure=null;foreach(string dir in new[]{Path.Combine(Manager.Data,"logs"),Path.Combine(Manager.Home,"logs"),Path.Combine(Path.GetTempPath(),"BAZSET-PocketManager-logs")}.Distinct(StringComparer.OrdinalIgnoreCase)){try{Directory.CreateDirectory(dir);string candidate=Path.Combine(dir,name);using(var f=new FileStream(candidate,FileMode.CreateNew,FileAccess.Write,FileShare.ReadWrite)){}PathName=candidate;return;}catch(Exception e){failure=e;}}throw new IOException("No writable diagnostic log location.",failure);}
 public void Write(string msg){lock(gate){string line=DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss.fff")+" [T"+System.Threading.Thread.CurrentThread.ManagedThreadId+"] "+(msg??"").Replace("\r"," ").Replace("\n"," ")+Environment.NewLine;for(int n=0;n<6;n++){try{using(var f=new FileStream(PathName,FileMode.Append,FileAccess.Write,FileShare.ReadWrite))using(var w=new StreamWriter(f)){w.Write(line);w.Flush();}return;}catch(IOException){if(n<5)System.Threading.Thread.Sleep(20);}catch{return;}}try{File.AppendAllText(PathName+".fallback",line);}catch{}}}
}

// The session log is live, not dependent on waiting for the window to exit.
public static class ManagerSessionTrace {
 static LibraryBatchTrace trace;
 public static void Start(){try{trace=new LibraryBatchTrace("manager-session");Write("START | "+System.Reflection.Assembly.GetExecutingAssembly().GetName().Version.ToString());}catch{}}
 public static void Write(string line){var t=trace;if(t!=null)t.Write(line);}
}
