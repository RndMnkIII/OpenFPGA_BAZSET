using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Collections.Generic;
using System.Diagnostics;
using System.Threading;
using System.Threading.Tasks;
using System.Drawing;
using System.Windows.Forms;
using System.Web.Script.Serialization;
class Batch045 {
 static void Need(bool b,string message){if(!b)throw new Exception(message);}
 static void Put(string root,string rel,string text){var p=Path.Combine(root,rel);Directory.CreateDirectory(Path.GetDirectoryName(p));File.WriteAllText(p,text);}
 static string NewLog(string path){return Directory.GetFiles(path,"community-batch-*.log").OrderByDescending(File.GetLastWriteTimeUtc).First();}
 static string Read(string p){try{using(var f=new FileStream(p,FileMode.Open,FileAccess.Read,FileShare.ReadWrite))using(var reader=new StreamReader(f))return reader.ReadToEnd();}catch{return "";}}
 static void Pump(Task task,Action poll){var sw=Stopwatch.StartNew();while(!task.IsCompleted&&sw.Elapsed.TotalSeconds<90){Application.DoEvents();poll();Thread.Sleep(5);}Need(task.IsCompleted,"Batch fixture timed out");task.GetAwaiter().GetResult();}
 [STAThread] static int Main(string[] a){try{
 Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
 Manager.Home=a[0];string basePath=Path.Combine(a[1],Guid.NewGuid().ToString("N"));Manager.Data=Path.Combine(basePath,"data");Directory.CreateDirectory(Manager.Data);Manager.NetworkDisabled=true;
 var library=LibraryService.Cached();var all=LibraryService.LatestEligible(library,true);var no=LibraryService.LatestEligible(library,false);var alternate=all.Where(LibraryService.IsAnalogizer).ToArray();
 Need(alternate.Length>=7&&no.All(x=>!LibraryService.IsAnalogizer(x)),"Analogizer exclusion failed");var hidden=library.First(x=>x.identifier=="RndMnkIII.XaindSleena");Need(LibraryService.IsAnalogizer(hidden)&&!no.Any(x=>x.identifier==hidden.identifier),"Repository-only Analogizer was missed");
 Need(all.Any(x=>x.identifier.EndsWith("irem_m72_Analogizer",StringComparison.OrdinalIgnoreCase)),"Include option did not return supported Analogizer");Console.WriteLine("PASS Analogizer: "+alternate.Length+" opt-in variants, none in default "+no.Length+" eligible cores; repository-only case caught.");
 var items=new[]{"jotego.jtbubl","atrac17.combatribes","ericlewis.DonkeyKong","obsidian.DonkeyKong3","obsidian.DonkeyKongJr","jotego.jtdd","jotego.jtdd2","boogermann.galaga","jotego.jtoutrun"}.Select(id=>library.First(c=>c.identifier==id)).ToArray();
 string sd=Path.Combine(basePath,"sd"),local=Path.Combine(basePath,"local"),logs=Path.Combine(Manager.Data,"logs");Directory.CreateDirectory(sd);Directory.CreateDirectory(local);
 var zips=new Dictionary<int,string>();var js=new JavaScriptSerializer();
 for(int i=0;i<items.Length;i++){
  var c=items[i];string root=Path.Combine(basePath,"zip"+i);string file="fixture-"+i+".rom";var data=new byte[1024*1024];new Random(i+7).NextBytes(data);File.WriteAllBytes(Path.Combine(local,file),data);
  string md5;using(var h=System.Security.Cryptography.MD5.Create())md5=BitConverter.ToString(h.ComputeHash(data)).Replace("-","");
  Put(root,"Cores/"+c.identifier+"/core.json",js.Serialize(new{core=new{magic="APF_VER_1",metadata=new{version=c.version,platform_ids=new[]{c.platform_id}},cores=new[]{new{filename="fixture.rbf_r"}},framework=new Dictionary<string,object>()}}));
  Put(root,"Cores/"+c.identifier+"/fixture.rbf_r","synthetic bitstream, not a functioning game");
  Put(root,"Cores/"+c.identifier+"/data.json",js.Serialize(new{data=new{magic="APF_VER_1",data_slots=new[]{new{id=0,name="Synthetic test",filename=file,required=true,parameters="0x0",size_exact=data.Length,md5=md5}}}}));
  string zip=Path.Combine(basePath,"core"+i+".zip");ZipFile.CreateFromDirectory(root,zip);zips[i]=zip;
 }
 var conf=new CommunitySourceConfig{authorized=true,fetch_after_install=true,sources=new[]{new CommunitySource{name="default",type="local",local_path=local,enabled=true}}};
 using(var win=new LibraryWindow(sd,true)){
  win.ShowInTaskbar=false;win.StartPosition=FormStartPosition.Manual;win.Location=new Point(-14000,-14000);win.Show();Application.DoEvents();SynchronizationContext.SetSynchronizationContext(new WindowsFormsSynchronizationContext());
  bool cancelled=false;
  var task=win.RunInstall(items,true,zips,conf);Pump(task,()=>{if(cancelled||!Directory.Exists(logs)||Directory.GetFiles(logs,"community-batch-*.log").Length==0)return;if(Read(NewLog(logs)).Contains("PACKAGE GROUP END")){foreach(var c in items.Take(8))Need(File.Exists(Path.Combine(sd,"Cores",c.identifier,"core.json")),"Group did not have 8 packages");Need(!File.Exists(Path.Combine(sd,"Cores",items[8].identifier,"core.json")),"All packages deferred assets again");win.CancelActive();cancelled=true;}});
  string first=Read(NewLog(logs));Need(first.IndexOf("PACKAGE INSTALL COMPLETE | "+items[0].identifier)>=0&&first.IndexOf("PACKAGE INSTALL COMPLETE | "+items[1].identifier)>=0,"Both packages did not install");
  Need(first.IndexOf("PACKAGE GROUP END")>first.LastIndexOf("PACKAGE INSTALL COMPLETE"),"Incorrect phase order");Need(cancelled,"Fixture did not reach pass1");Need(first.Contains("STOP REQUESTED")&&first.Contains("Stopped safely"),"Stop diagnostics missing");
  var saved=LibraryBatchCheckpoint.Load(CommunityPresentation.ArtChange.Identity(sd));Need(saved!=null&&saved.packages.Take(8).All(x=>x=="Ready")&&saved.packages[8]!="Ready","Checkpoint lost ready package statuses");
  Console.WriteLine("PASS real phase ordering in sandbox: both APF packages installed before any game files; stopped after pass1 with checkpoint intact.");
  var fileCount=Directory.GetFiles(logs,"community-batch-*.log").Length;task=win.RunInstall(items,true,zips,conf);Pump(task,()=>{});
  string second=Read(NewLog(logs));Need(second.Contains("PACKAGE CURRENT | "+items[0].identifier)&&second.Contains("PACKAGE CURRENT | "+items[1].identifier),"Restart redownloaded ready packages");Need(second.Contains("ASSET GROUP PIPELINE | 5 concurrent cores"),"Parallel group not logged");var firstResult=second.IndexOf("ASSETS RESULT");Need(firstResult>0&&second.Substring(0,firstResult).Split(new[]{"ASSETS START |"},StringSplitOptions.None).Length>=6,"Fewer than five cores began before first completion");Need(second.Contains("ASSET GROUP START")&&second.Contains("SD WRITE VERIFIED")&&second.Contains("ASSET TOTAL"),"Missing transfer diagnostics");Need(second.IndexOf("SD WRITE VERIFIED")<second.IndexOf("PACKAGE INSTALL START | "+items[8].identifier),"Still delaying ROMs until all packages complete");
  foreach(var c in items.Select((core,i)=>new{core,i})){var plan=CommunityAssets.Plan(c.core,sd);Need(plan.Count==1&&Manager.Hash(Manager.Safe(sd,plan[0].relative))==Manager.Hash(Path.Combine(local,"fixture-"+c.i+".rom")),"Verified file absent or wrong");}
  Need(LibraryBatchCheckpoint.Load(CommunityPresentation.ArtChange.Identity(sd))==null,"Successful checkpoint not cleared");
  task=win.RunInstall(items,true,zips,conf);Pump(task,()=>{});string third=Read(NewLog(logs));Need(third.Contains("PRESENT RECEIPT")&&!third.Contains("SD WRITE START"),"Resume receipt not utilized or unnecessary rewrite: "+third);
  Console.WriteLine("PASS restart skipped ready core ZIPs; actual sandbox asset pipeline verified nine synthetic files; repeat used receipts without rewrite. Trace retained for all three runs.");win.Close();Application.DoEvents();
 }
 int attempts=0;TransferRetry.Run(()=>{if(++attempts<3)throw new IOException("fixture transient failure");},CancellationToken.None,Console.WriteLine,"retry fixture");Need(attempts==3,"Retry did not recover");
 Console.WriteLine("PASS transient failure retry and all checkpoints");return 0;
 }catch(Exception e){Console.WriteLine(e);return 1;}}
}