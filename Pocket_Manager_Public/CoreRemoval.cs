using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;

public static class CoreRemoval {
 // Delete only catalogued BAZSET Cores/<author.core> directories. Assets, Memories,
 // Saves, Platforms and every other developer's files are intentionally preserved.
 static void Gather(string root,string rel,List<string> files,List<string> dirs){
   string p=Manager.Safe(root,rel);if(!Directory.Exists(p))return;
   if((File.GetAttributes(p)&FileAttributes.ReparsePoint)!=0)throw new Exception("Unsafe core directory: "+rel);
   dirs.Add(rel);
   foreach(var f in Directory.GetFiles(p)){string r=rel+"/"+Path.GetFileName(f);Manager.Safe(root,r);files.Add(r);}
   foreach(var f in Directory.GetDirectories(p))Gather(root,rel+"/"+Path.GetFileName(f),files,dirs);
 }
 public static string Remove(Catalog cat,Core c,string sd,bool sandbox,Action<string> log,uint? serial=null) {
   sd=Path.GetFullPath(sd);
   if(!Directory.Exists(sd))throw new Exception("SD card not found.");
   if(!sandbox&&(!String.Equals(sd.TrimEnd('\\'),Path.GetPathRoot(sd).TrimEnd('\\'),StringComparison.OrdinalIgnoreCase)||String.Equals(Path.GetPathRoot(sd),Path.GetPathRoot(Environment.SystemDirectory),StringComparison.OrdinalIgnoreCase)))throw new Exception("Select the root of a non-system Pocket SD card.");
   serial=CardGuard.Pin(sd,sandbox,serial);if(!cat.Entries().Any(k=>Object.ReferenceEquals(k,c)))throw new Exception("Core not in validated catalogue.");
   var files=new List<string>();var dirs=new List<string>();
   foreach(string id in c.core_ids){
     if(!id.StartsWith("bazset.",StringComparison.OrdinalIgnoreCase)||id.IndexOfAny(new[]{'/','\\',':'})>=0||cat.Entries().Any(k=>k.id!=c.id&&k.core_ids.Contains(id,StringComparer.OrdinalIgnoreCase)))throw new Exception("Core is not exclusively owned by BAZSET: "+id);
     Gather(sd,"Cores/"+id,files,dirs);
   }
   if(files.Count==0)throw new Exception("No installed core files found.");
   var hashes=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);
   string backup=Path.Combine(Manager.Data,"removed-cores",DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,8),c.id);
   if(Path.GetFullPath(backup).StartsWith(sd.TrimEnd('\\')+"\\",StringComparison.OrdinalIgnoreCase))throw new Exception("Backup must be on the PC, not the SD card.");
   log("Backing up "+files.Count+" core files to "+backup);
   foreach(string rel in files){string src=Manager.Safe(sd,rel),dst=Manager.Safe(backup,rel);string h=Manager.Hash(src);Directory.CreateDirectory(Path.GetDirectoryName(dst));File.Copy(src,dst,false);if(!Manager.Match(dst,h))throw new Exception("Backup checksum failed: "+rel);hashes.Add(rel,h);}
   // Check the whole file set before removing anything; don't delete unknown new files.
   var verifyFiles=new List<string>();var verifyDirs=new List<string>();foreach(string id in c.core_ids)Gather(sd,"Cores/"+id,verifyFiles,verifyDirs);
   if(!new HashSet<string>(files,StringComparer.OrdinalIgnoreCase).SetEquals(verifyFiles)||!new HashSet<string>(dirs,StringComparer.OrdinalIgnoreCase).SetEquals(verifyDirs)||files.Any(rel=>!Manager.Match(Manager.Safe(sd,rel),hashes[rel])))throw new Exception("Files changed during backup. Nothing removed.");
   var deleted=new List<string>();
   try{foreach(string rel in files){var src=Manager.Safe(sd,rel);if(!Manager.Match(src,hashes[rel]))throw new Exception("File changed before removal: "+rel);CardGuard.Check(sd,serial);File.Delete(src);deleted.Add(rel);}
     foreach(string rel in dirs.OrderByDescending(x=>x.Length)){var p=Manager.Safe(sd,rel);if(Directory.Exists(p)){CardGuard.Check(sd,serial);Directory.Delete(p,false);}}
   }catch(Exception e){foreach(string rel in deleted){try{string dst=Manager.Safe(sd,rel);if(!File.Exists(dst)){CardFiles.WriteVerified(Manager.Safe(backup,rel),dst,hashes[rel],false,serial,"");}}catch(Exception restore){log("Restore failed for "+rel+": "+restore.Message);}}throw new Exception("Removal stopped; see backup at "+backup+" - "+e.Message);}
   log("Removed "+c.title+" ("+files.Count+" files). ROMs, platform artwork, saves and unrelated cores were retained.");
   return backup;
 }
}
