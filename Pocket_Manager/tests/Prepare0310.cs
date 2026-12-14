using System;
using System.IO;
using System.Linq;
using System.Threading;
using System.Collections.Generic;
class Prepare0310 {
 static void Need(bool b,string m){if(!b)throw new Exception(m);}
 static void Throws(Action action,string title){bool failed=false;try{action();}catch(Exception e){Console.WriteLine(title+": "+e.Message);failed=true;}Need(failed,title+" did not reject");}
 static string Dir(string root,string name){string p=Path.Combine(root,name);Directory.CreateDirectory(p);return p;}
 static void Check(string sd){Need(PocketCardSetup.RequiredFolders.All(x=>Directory.Exists(Manager.Safe(sd,x))),"Missing required standard folder");Need(PocketCardSetup.Missing(sd,true).Length==0,"Prepared card still incomplete");}
 static int Main(string[] a){try{
  Manager.Home=a[0];Manager.Data=Dir(a[1],"data");var cat=Manager.Load(Path.Combine(Manager.Home,"catalogue.json"));
  Need(PocketCardSetup.SupportedFormat("FAT32")&&PocketCardSetup.SupportedFormat("exFAT")&&!PocketCardSetup.SupportedFormat("NTFS")&&!PocketCardSetup.SupportedFormat("RAW"),"Filesystem rule incorrect");Throws(()=>PocketCardSetup.RequireFormat("NTFS"),"Unsupported filesystem blocked");Throws(()=>PocketCardSetup.Prepare(Path.GetPathRoot(Environment.SystemDirectory),Console.WriteLine),"Windows system drive blocked");
  string blank=Dir(a[1],"blank");Need(PocketCardSetup.Missing(blank,true).Length==16,"Unexpected standard directory count");Need(!Directory.EnumerateFileSystemEntries(blank).Any(),"Inspection wrote files");int count=PocketCardSetup.Prepare(blank,Console.WriteLine,true);Need(count==16,"Expected 16 directories");Check(blank);Need(Directory.GetFiles(blank,"*",SearchOption.AllDirectories).Length==0,"Preparation created unexpected data");Need(PocketCardSetup.Prepare(blank,Console.WriteLine,true)==0,"Preparation not idempotent");Console.WriteLine("Blank card: 16 standard directories, zero generated files; second run no changes.");
  string existing=Dir(a[1],"existing");Directory.CreateDirectory(Path.Combine(existing,"Settings"));string settings=Path.Combine(existing,"Settings","keep.json");File.WriteAllText(settings,"user settings");PocketCardSetup.Prepare(existing,Console.WriteLine,true);Need(File.ReadAllText(settings)=="user settings","Existing file modified");Check(existing);
  string blocked=Dir(a[1],"blocked");File.WriteAllText(Path.Combine(blocked,"Settings"),"do not overwrite");Throws(()=>PocketCardSetup.Prepare(blocked,Console.WriteLine,true),"Folder obstruction preflight");Need(Directory.GetFileSystemEntries(blocked).Length==1&&File.ReadAllText(Path.Combine(blocked,"Settings"))=="do not overwrite","Obstruction caused a write");
  string stopped=Dir(a[1],"stopped");using(var t=new CancellationTokenSource()){t.Cancel();Throws(()=>PocketCardSetup.Prepare(stopped,Console.WriteLine,true,t.Token),"Cancellation");}Need(!Directory.EnumerateFileSystemEntries(stopped).Any(),"Cancelled prep wrote files");
  var gal=cat.Entries().First(x=>x.id=="galaxian_hardware");string baz=Dir(a[1],"bazset-blank"),rom=Dir(a[1],"empty-mame");Manager.NetworkDisabled=true;
  var result=Manager.Execute(cat,new[]{gal},baz,rom,a[2],false,true,Console.WriteLine,()=>false,false,true,null,new HashSet<string>());
  Need(result.cores==1&&result.errors==0&&File.Exists(Manager.Safe(baz,"Cores/"+gal.core_ids[0]+"/core.json")),"Actual BAZSET package installation failed");Check(baz);Console.WriteLine("BAZSET: real ROM-free Galaxian package installed directly onto empty layout.");
  var lib=LibraryService.Cached();var bubble=lib.First(c=>c.identifier=="jotego.jtbubl");string community=Dir(a[1],"community-blank");Manager.NetworkDisabled=false;LibraryService.Install(bubble,community,Console.WriteLine,true);Need(LibraryService.Current(bubble,community),"Community package absent");Check(community);Console.WriteLine("Community: real official Bubble Bobble package installed directly onto empty layout.");
  // Profile restores on completely blank OR prepared-only targets.
  string prof=Path.Combine(a[1],"fixture.bpmprofile");var clone=CardClone.Capture(baz,prof,cat,lib,new[]{gal.id},CancellationToken.None,(n,t,m)=>{},true);
  string dst=Dir(a[1],"prepared-clone");PocketCardSetup.Prepare(dst,Console.WriteLine,true);Manager.NetworkDisabled=true;
  string report=clone.Restore(dst,CancellationToken.None,(n,t,m)=>{},Console.WriteLine,true);Check(dst);Need(InstalledVersions.Read(gal,dst).installed&&report.Contains("Clone complete"),"Prepared-card clone failed");Console.WriteLine(report);
  // Small download profile also initializes an empty card, even with no selected cores.
  var small=new PocketProfile{manifest=new PocketProfileManifest{cores=new PocketProfileCore[0],artwork=new PocketProfileArt[0]}};string tiny=Dir(a[1],"small-blank");small.Restore(tiny,rom,cat,lib,new ManagerSettings{offline=true},new CommunitySourceConfig(),Console.WriteLine,(n,t,m)=>{},CancellationToken.None,true);Check(tiny);
  Console.WriteLine("PASS v0.3.10 SD layout qualification");return 0;
 }catch(Exception ex){Console.WriteLine(ex);return 1;}}
}
