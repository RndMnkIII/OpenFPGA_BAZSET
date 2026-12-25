using System;
using System.IO;
using System.Linq;
using System.Diagnostics;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;
using System.Web.Script.Serialization;
using System.Collections.Generic;
using System.Text;
public sealed class UpdateJob { public string target;public int parent;public long started;public bool test; }
public static class PortableUpdate {
 const string Prefix="BAZSET-public-update-";
 static string Root(string payloadExe){return Path.GetDirectoryName(Path.GetDirectoryName(payloadExe));}
 static bool Same(string a,string b){return String.Equals(Path.GetFullPath(a),Path.GetFullPath(b),StringComparison.OrdinalIgnoreCase);}
 static bool ValidRoot(string root){return Same(Path.GetDirectoryName(root),Path.GetTempPath().TrimEnd('\\'))&&System.Text.RegularExpressions.Regex.IsMatch(Path.GetFileName(root),@"^BAZSET-public-update-[0-9a-f]{32}$");}
 static string Quote(string s){return "\""+s+"\"";}
 public static void Begin(string payloadExe){string root=Root(payloadExe);if(!ValidRoot(root))throw new Exception("Invalid update staging directory.");var p=Process.GetCurrentProcess();string target=Application.ExecutablePath;string helper=Path.Combine(root,"updater.exe"),job=Path.Combine(root,"job.json");try{File.Copy(target,helper,false);File.WriteAllText(job,new JavaScriptSerializer().Serialize(new UpdateJob{target=target,parent=p.Id,started=p.StartTime.ToUniversalTime().Ticks}));Process.Start(new ProcessStartInfo(helper,"--apply-update "+Quote(job)){UseShellExecute=false,WorkingDirectory=root,CreateNoWindow=true});}catch{try{Directory.Delete(root,true);}catch{}throw;}}
 static void Retry(Action action){for(int i=0;;i++){try{action();return;}catch(IOException){if(i>=14)throw;Thread.Sleep(150);}catch(UnauthorizedAccessException){if(i>=14)throw;Thread.Sleep(150);}}}
 static void CopyVerified(string source,string dest,Action afterSwap=null){string hash=Manager.Hash(source);Directory.CreateDirectory(Path.GetDirectoryName(dest));string temp=dest+".bpm-"+Guid.NewGuid().ToString("N").Substring(0,8)+".tmp";try{File.Copy(source,temp,false);if(!Manager.Match(temp,hash))throw new Exception("Copied file failed verification.");Retry(()=>{if(File.Exists(dest))File.Replace(temp,dest,null);else File.Move(temp,dest);});if(afterSwap!=null)afterSwap();if(!Manager.Match(dest,hash))throw new Exception("Installed file failed verification.");}finally{try{File.Delete(temp);}catch{}}}
 static void Restore(List<Tuple<string,string>> changed){foreach(var item in changed.AsEnumerable().Reverse()){if(item.Item2==null)Retry(()=>{if(File.Exists(item.Item1))File.Delete(item.Item1);});else CopyVerified(item.Item2,item.Item1);}}
 static void CopyFiles(string root,string target,List<Tuple<string,string>> changed){string payload=Path.Combine(root,"payload"),destRoot=Path.GetDirectoryName(target),backup=Path.Combine(root,"rollback");string sourceExe=Path.Combine(payload,"BAZSET_Pocket_Manager_Public.exe");if(!File.Exists(target)||!File.Exists(sourceExe))throw new Exception("Update target or package is missing.");var oldAssembly=AssemblyName.GetAssemblyName(target);var newAssembly=AssemblyName.GetAssemblyName(sourceExe);if(oldAssembly.Name!="BAZSET_Pocket_Manager_Public"||newAssembly.Name!="BAZSET_Pocket_Manager_Public")throw new IOException("Cross-edition update refused.");var old=oldAssembly.Version;var next=newAssembly.Version;if(next<old)throw new Exception("Refusing to downgrade the manager.");
   foreach(var src in Directory.GetFiles(payload,"*",SearchOption.AllDirectories).OrderBy(x=>Same(x,sourceExe)?1:0)){string rel=src.Substring(payload.Length+1).Replace('\\','/');string dst=Same(src,sourceExe)?target:Manager.Safe(destRoot,rel);if(Manager.Match(dst,Manager.Hash(src)))continue;string saved=null;if(File.Exists(dst)){saved=Manager.Safe(backup,rel);Directory.CreateDirectory(Path.GetDirectoryName(saved));Retry(()=>File.Copy(dst,saved,true));if(!Manager.Match(saved,Manager.Hash(dst)))throw new Exception("Rollback backup failed.");}CopyVerified(src,dst,()=>changed.Add(Tuple.Create(dst,saved)));}
   if(AssemblyName.GetAssemblyName(target).Version!=next)throw new Exception("Installed manager version mismatch.");Manager.Load(Path.Combine(destRoot,"catalogue.json"));
 }
 // Sandbox qualification exercises the exact file replacement and rollback implementation without opening a user window.
 public static void TestApply(string payloadExe,string target){string root=Root(payloadExe);if(!ValidRoot(root))throw new Exception("Bad test staging directory.");var changed=new List<Tuple<string,string>>();bool cleanup=true;try{CopyFiles(root,target,changed);}catch{try{Restore(changed);}catch{cleanup=false;throw;}throw;}finally{if(cleanup)try{Directory.Delete(root,true);}catch{}}}
 static void Relaunch(string exe,string ack=null){var start=new ProcessStartInfo(exe,ack==null?"":"--post-update "+Quote(ack)){WorkingDirectory=Path.GetDirectoryName(exe),UseShellExecute=false};using(var app=Process.Start(start)){if(ack==null)return;for(int i=0;i<120;i++){if(File.Exists(ack))return;if(app.HasExited)throw new Exception("Updated application closed before startup completed.");Thread.Sleep(250);}if(!app.HasExited){app.Kill();app.WaitForExit();}throw new Exception("Updated application did not confirm startup.");}}
// A finished staging folder is marked here and removed by the manager itself; no script host is launched.
 const string Done="cleanup.ok";
 static void MarkForCleanup(string root){if(!ValidRoot(root))return;try{File.WriteAllText(Path.Combine(root,Done),"OK");}catch{}}
 public static void SweepFinished(){foreach(var root in Directory.GetDirectories(Path.GetTempPath(),Prefix+"*")){try{
   string marker=Path.Combine(root,Done);if(!ValidRoot(root)||!File.Exists(marker)||(File.GetAttributes(root)&FileAttributes.ReparsePoint)!=0)continue;
   // The marker goes last, so a folder that is still locked is retried on a later start.
   foreach(var dir in Directory.GetDirectories(root))Directory.Delete(dir,true);
   foreach(var file in Directory.GetFiles(root))if(!Same(file,marker))File.Delete(file);
   File.Delete(marker);Directory.Delete(root);
  }catch{}}}
 public static void SweepLater(){var worker=new Thread(()=>{for(int i=0;i<5;i++){Thread.Sleep(4000);try{SweepFinished();}catch{}}}){IsBackground=true};worker.Start();}
 public static int Apply(string jobPath){string root=Path.GetDirectoryName(Path.GetFullPath(jobPath));if(!ValidRoot(root)||!Same(Application.ExecutablePath,Path.Combine(root,"updater.exe")))throw new Exception("Invalid updater invocation.");var job=new JavaScriptSerializer().Deserialize<UpdateJob>(File.ReadAllText(jobPath));var changed=new List<Tuple<string,string>>();bool rollbackFailed=false;try{
   try{using(var parent=Process.GetProcessById(job.parent)){if(parent.StartTime.ToUniversalTime().Ticks==job.started&&!parent.WaitForExit(120000))throw new Exception("Close the running Pocket Manager, then retry the update.");}}catch(ArgumentException){}catch(InvalidOperationException){}
   CopyFiles(root,job.target,changed);Relaunch(job.target,Path.Combine(root,"started.ok"));return 0;
  }catch(Exception e){try{Restore(changed);if(changed.Count>0)Relaunch(job.target);}catch(Exception rollback){rollbackFailed=true;MessageBox.Show("The update was stopped and automatic rollback needs attention.\nRecovery files: "+root+"\n"+rollback.Message,"Pocket Manager update",MessageBoxButtons.OK,MessageBoxIcon.Error);}if(!rollbackFailed)MessageBox.Show("The update was not installed; your previous program is unchanged.\n"+e.Message,"Pocket Manager update",MessageBoxButtons.OK,MessageBoxIcon.Warning);return 1;}
  finally{if(!rollbackFailed)MarkForCleanup(root);}
 }
 public static void ConfirmStartup(string ack){if(String.IsNullOrWhiteSpace(ack))return;string root=Path.GetDirectoryName(Path.GetFullPath(ack));if(ValidRoot(root)&&Path.GetFileName(ack)=="started.ok"){File.WriteAllText(ack,"OK");}}
}
public static class FolderMemory {
 static string PathName{get{return Path.Combine(Manager.Data,"folders.txt");}}
 public static string[] Load(){try{var s=File.ReadAllLines(PathName);if(s.Length>=2)return s;}catch{}return new[]{"",""};}
 public static void Save(string sd,string rom){try{var saved=Load();if(Directory.Exists(sd))saved[0]=sd.Trim();if(Directory.Exists(rom))saved[1]=rom.Trim();Directory.CreateDirectory(Manager.Data);string tmp=PathName+".tmp";File.WriteAllLines(tmp,saved);if(File.Exists(PathName))File.Replace(tmp,PathName,null);else File.Move(tmp,PathName);}catch{}}
}
