using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Threading;
using System.Collections.Generic;
using System.Reflection;
using System.Windows.Forms;
class Clone039 {
 static void Need(bool b,string m){if(!b)throw new Exception(m);}
 static void Put(string root,string relative,byte[] bytes){string p=Manager.Safe(root,relative);Directory.CreateDirectory(Path.GetDirectoryName(p));File.WriteAllBytes(p,bytes);}
 static void Text(string root,string relative,string content){Put(root,relative,System.Text.Encoding.UTF8.GetBytes(content));}
 static void Throws(Action a,string title){bool failed=false;try{a();}catch(Exception e){Console.WriteLine(title+": "+e.Message);failed=true;}Need(failed,title+" unexpectedly succeeded");}
 static Dictionary<string,string> Map(string p){return Directory.GetFiles(p,"*",SearchOption.AllDirectories).Where(x=>!x.Contains("\\System Volume Information\\")).ToDictionary(x=>x.Substring(p.Length+1),Manager.Hash,StringComparer.OrdinalIgnoreCase);}
 [STAThread] static int Main(string[] a){try{
  Manager.Home=a[0];Manager.Data=Path.Combine(a[1],"data");Directory.CreateDirectory(Manager.Data);Manager.NetworkDisabled=true;
  var cat=Manager.Load(Path.Combine(Manager.Home,"catalogue.json"));var lib=LibraryService.Cached();var gal=cat.Entries().First(x=>x.id=="galaxian_hardware");var missing=cat.Entries().First(x=>x.id!=gal.id);string src=Path.Combine(a[1],"source"),dst=Path.Combine(a[1],"target"),profile=Path.Combine(a[1],"collection.bpmprofile");Directory.CreateDirectory(src);Directory.CreateDirectory(dst);
  Text(src,"Cores/"+gal.core_ids[0]+"/core.json","{\"private-fixture\":true}");Text(src,"Cores/owner.Custom/core.json","manual core metadata fixture");
  Text(src,"Platforms/galaxian_hardware.json","custom title name");string native="Platforms/_images/"+gal.platform_ids[0]+".bin";var art=new byte[171930];for(int i=0;i<art.Length;i+=2)art[i]=(byte)(i%255);Put(src,native,art);
  Text(src,"Settings/"+gal.core_ids[0]+"/options.json","rotation=270; volume=7");
  Text(src,"Presets/owner.Custom/controls.json","button map");Text(src,"Saves/owner.Custom/slot1.sav","private test save");
  Text(src,"Memories/owner.Custom/screenshot.bin","private fixture memory");
  Text(src,"Assets/owner.Custom/common/Game Chosen.rom","synthetic local game fixture; not a real game");
  var bytes=new byte[8*1024*1024];new Random(1234).NextBytes(bytes);Put(src,"Assets/owner.Custom/common/Custom Unicode \u00e9.bin",bytes);Put(src,"Assets/owner.Custom/common/empty.dat",new byte[0]);Directory.CreateDirectory(Path.Combine(src,"Assets","emptydir"));Text(src,"System Volume Information/host.dat","ignore host metadata");
  var clone=CardClone.Capture(src,profile,cat,lib,new[]{gal.id,missing.id},CancellationToken.None,(n,t,m)=>{},true);
  Need(clone.Manifest.installed.Length==2&&clone.Manifest.installed.Contains("owner.Custom")&&clone.Manifest.excludedBazset.Contains(missing.id)&&clone.Manifest.selectedBazset.Contains(missing.id)&&clone.Manifest.marquees==1,"Installed/excluded/pending decision inventory");
  var open=CardClone.Open(profile);Need(open.Manifest.files.Length==Map(src).Count,"Card inventory mismatch");
  // Full profile restored with source physically unavailable and no network.
  string renamed=src+"-disconnected";Directory.Move(src,renamed);src=renamed;
  string result=open.Restore(dst,CancellationToken.None,(n,t,m)=>{},Console.WriteLine,true);
  Need(Map(src).OrderBy(x=>x.Key).SequenceEqual(Map(dst).OrderBy(x=>x.Key))&&Directory.Exists(Path.Combine(dst,"Assets","emptydir")),"Byte-for-byte full card restore failed");Need(!Directory.Exists(Path.Combine(dst,"Cores",missing.core_ids[0])),"Uninstalled core was added");Need(CommunityPresentation.IsChosenArt(dst,native),"Saved marquee choice not registered");Console.WriteLine(result+"; source unavailable; all hashes identical, settings/saves/ROM fixture/custom art preserved, absent core stays absent");
  // Resume a verified partial copy, preserving the first file.
  string resume=Path.Combine(a[1],"resume");Directory.CreateDirectory(resume);var first=open.Manifest.files.First();Put(resume,first.path,File.ReadAllBytes(Manager.Safe(src,first.path)));result=open.Restore(resume,CancellationToken.None,(n,t,m)=>{},Console.WriteLine,true);Need(result.Contains("1 already matched")&&Map(dst).OrderBy(x=>x.Key).SequenceEqual(Map(resume).OrderBy(x=>x.Key)),"Resume failed");Console.WriteLine("Partial restore resumed without rewriting matching file.");
  string conflict=Path.Combine(a[1],"conflict");Directory.CreateDirectory(conflict);Text(conflict,first.path,"different");Throws(()=>open.Restore(conflict,CancellationToken.None,(n,t,m)=>{},Console.WriteLine,true),"Different destination blocked");Need(Directory.GetFiles(conflict,"*",SearchOption.AllDirectories).Length==1&&File.ReadAllText(Manager.Safe(conflict,first.path))=="different","Existing file overwritten");
  string corrupt=Path.Combine(a[1],"bad.bpmprofile");File.Copy(profile,corrupt);using(var z=ZipFile.Open(corrupt,ZipArchiveMode.Update)){var f=open.Manifest.files.First(x=>x.size>0);z.GetEntry("card/"+f.path).Delete();using(var o=z.CreateEntry("card/"+f.path).Open()){var b=new byte[(int)f.size];o.Write(b,0,b.Length);}}
  string badTarget=Path.Combine(a[1],"corrupt-target");Directory.CreateDirectory(badTarget);Throws(()=>CardClone.Open(corrupt).Restore(badTarget,CancellationToken.None,(n,t,m)=>{},Console.WriteLine,true),"Corrupt backup blocked");Need(!Directory.EnumerateFileSystemEntries(badTarget).Any(),"Corrupt archive modified destination");
  string cancel=Path.Combine(a[1],"cancel");Directory.CreateDirectory(cancel);using(var token=new CancellationTokenSource()){token.Cancel();Throws(()=>open.Restore(cancel,token.Token,(n,t,m)=>{},Console.WriteLine,true),"Cancelled clone");}Need(!Directory.EnumerateFileSystemEntries(cancel).Any(),"Cancelled restore modified destination");
  Throws(()=>CardClone.Capture(src,Path.Combine(src,"self.bpmprofile"),cat,lib,null,CancellationToken.None,(n,t,m)=>{},true),"Profile on source card blocked");
  // Tampered path entry is rejected before writing.
  string unsafeFile=Path.Combine(a[1],"unsafe.bpmprofile");File.Copy(profile,unsafeFile);using(var z=ZipFile.Open(unsafeFile,ZipArchiveMode.Update)){z.CreateEntry("card/../escape.txt");}Throws(()=>CardClone.Open(unsafeFile),"Unexpected traversal ZIP entry blocked");
  Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);using(var w=new Window(cat,true)){var flags=BindingFlags.Instance|BindingFlags.NonPublic;typeof(Window).GetMethod("ApplyProfileSelection",flags).Invoke(w,new object[]{open.Manifest.installed});var chosen=(HashSet<string>)typeof(Window).GetField("chosen",flags).GetValue(w);Need(chosen.SetEquals(new[]{gal.id}),"Manager did not select actual restored BAZSET core only");}
  Console.WriteLine("PASS 0.3.9 complete card qualification");return 0;
 }catch(Exception e){Console.WriteLine(e);return 1;}}
}
