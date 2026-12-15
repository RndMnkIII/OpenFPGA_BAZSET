using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
public static class GalleryRemoval {
 static bool Id(string x){return Regex.IsMatch(x??"", @"^[A-Za-z0-9_.-]+$")&&x!="."&&x!="..";}
 static string[] Platforms(string sd,string id){
  var js=new JavaScriptSerializer();
  var d=js.Deserialize<Dictionary<string,object>>(File.ReadAllText(Manager.Safe(sd,"Cores/"+id+"/core.json")));
  var meta=(Dictionary<string,object>)((Dictionary<string,object>)d["core"])["metadata"];
  var list=meta["platform_ids"] as System.Collections.IEnumerable;
  if(list==null)throw new IOException("Missing platform IDs: "+id);
  var a=list.Cast<object>().Select(Convert.ToString).ToArray();
  if(a.Length==0||a.Any(x=>!Id(x)))throw new IOException("Invalid platform IDs: "+id);
  return a;
 }
 public sealed class Plan {public string sd;public uint? serial;public string[] ids,files,dirs,shared;public long bytes;public bool sandbox;}
 static void Gather(string sd,string rel,HashSet<string> files,HashSet<string> dirs){
  string path=Manager.Safe(sd,rel);
  if(File.Exists(path)){files.Add(rel);return;}if(!Directory.Exists(path))return;
  dirs.Add(rel);foreach(var f in Directory.GetFiles(path))Gather(sd,rel+"/"+Path.GetFileName(f),files,dirs);
  foreach(var d in Directory.GetDirectories(path))Gather(sd,rel+"/"+Path.GetFileName(d),files,dirs);
 }
 public static Plan Inspect(string sd,string[] ids,bool sandbox=false,uint? serial=null){
  CardValidation.ValidateSD(sd,sandbox);serial=CardGuard.Pin(sd,sandbox,serial);
  var selected=new HashSet<string>(ids,StringComparer.OrdinalIgnoreCase);
  if(selected.Count==0||selected.Any(x=>!Id(x)))throw new IOException("Invalid selected core.");
  var platforms=new HashSet<string>(StringComparer.OrdinalIgnoreCase);var others=new HashSet<string>(StringComparer.OrdinalIgnoreCase);bool unknown=false;
  foreach(var id in selected)foreach(var x in Platforms(sd,id))platforms.Add(x);
  foreach(var d in Directory.GetDirectories(Manager.Safe(sd,"Cores"))){
   var id=Path.GetFileName(d);if(selected.Contains(id))continue;
   if(!File.Exists(Path.Combine(d,"core.json"))){unknown=true;continue;}
   try{foreach(var x in Platforms(sd,id))others.Add(x);}catch{unknown=true;}
  }
  var files=new HashSet<string>(StringComparer.OrdinalIgnoreCase);var dirs=new HashSet<string>(StringComparer.OrdinalIgnoreCase);var shared=new List<string>();
  foreach(var id in selected)Gather(sd,"Cores/"+id,files,dirs);
  var assets=Manager.Safe(sd,"Assets");
  if(Directory.Exists(assets))foreach(var d in Directory.GetDirectories(assets)){
   string platform=Path.GetFileName(d);if(!Id(platform))continue;
   foreach(var id in selected)Gather(sd,"Assets/"+platform+"/"+id,files,dirs);
  }
  foreach(var p in platforms){
   if(unknown||others.Contains(p)||p.Equals("_none",StringComparison.OrdinalIgnoreCase)||p.Equals("jtpatreon",StringComparison.OrdinalIgnoreCase)){shared.Add(p);continue;}
   // Never remove a different developer's private asset folder even if it resides under this platform.
   Gather(sd,"Assets/"+p+"/common",files,dirs);
   Gather(sd,"Platforms/"+p+".json",files,dirs);Gather(sd,"Platforms/_images/"+p+".bin",files,dirs);
  }
  return new Plan{sd=sd,serial=serial,ids=selected.ToArray(),files=files.OrderBy(x=>x).ToArray(),dirs=dirs.OrderByDescending(x=>x.Length).ToArray(),shared=shared.ToArray(),bytes=files.Sum(f=>new FileInfo(Manager.Safe(sd,f)).Length),sandbox=sandbox};
 }
 public static string Execute(Plan plan,Action<string> log){
  // Replan to prevent removal if card or ownership has changed since confirmation.
  var now=Inspect(plan.sd,plan.ids,plan.sandbox,plan.serial);
  if(!now.files.SequenceEqual(plan.files,StringComparer.OrdinalIgnoreCase)||!now.shared.SequenceEqual(plan.shared,StringComparer.OrdinalIgnoreCase)||now.bytes!=plan.bytes)throw new IOException("Card changed. Review the removal again.");
  var backup=Path.Combine(Manager.Data,"removed-cores","gallery-"+DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,8));
  if(Path.GetFullPath(backup).StartsWith(Path.GetFullPath(plan.sd).TrimEnd('\\')+"\\",StringComparison.OrdinalIgnoreCase))throw new IOException("Backup must be on the PC.");
  var hashes=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);var removed=new List<string>();
  foreach(var rel in now.files){CardGuard.Check(plan.sd,plan.serial);var src=Manager.Safe(plan.sd,rel);var dst=Manager.Safe(backup,rel);Directory.CreateDirectory(Path.GetDirectoryName(dst));var h=Manager.Hash(src);File.Copy(src,dst,false);if(!Manager.Match(dst,h))throw new IOException("Backup verification failed. Nothing deleted.");hashes.Add(rel,h);}
  try{
   var latest=Inspect(plan.sd,plan.ids,plan.sandbox,plan.serial);
   if(!latest.files.SequenceEqual(now.files,StringComparer.OrdinalIgnoreCase)||latest.files.Any(f=>!Manager.Match(Manager.Safe(plan.sd,f),hashes[f])))throw new IOException("Files changed during backup.");
   foreach(var rel in now.files){CardGuard.Check(plan.sd,plan.serial);var f=Manager.Safe(plan.sd,rel);if(!Manager.Match(f,hashes[rel]))throw new IOException("File changed: "+rel);File.Delete(f);removed.Add(rel);}
   foreach(var rel in now.dirs){CardGuard.Check(plan.sd,plan.serial);var d=Manager.Safe(plan.sd,rel);if(Directory.Exists(d)&&!Directory.EnumerateFileSystemEntries(d).Any())Directory.Delete(d);}
  }catch{foreach(var rel in removed){try{CardGuard.Check(plan.sd,plan.serial);var dest=Manager.Safe(plan.sd,rel);if(!File.Exists(dest))CardFiles.WriteVerified(Manager.Safe(backup,rel),dest,hashes[rel],false,plan.serial,"");}catch{}}throw new IOException("Removal stopped. Verified backup: "+backup);}
  log("Deleted "+now.files.Length+" files ("+(now.bytes/1048576.0).ToString("0.0")+" MB). Saves and shared assets retained. Backup: "+backup);
  return backup;
 }
}

