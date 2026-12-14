// Post-conversion naming and migration. The source adapter output remains immutable.
using System;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;
using System.Linq;
using System.Collections.Generic;
using System.Web.Script.Serialization;

public static class RomNames {
 static readonly Regex FilenamePattern=new Regex("(\"filename\"\\s*:\\s*)(\"(?:\\\\.|[^\"\\\\])*\")",RegexOptions.CultureInvariant);
 static readonly JavaScriptSerializer Json=new JavaScriptSerializer();
 public static string Canon(Game g){return g.canonical_output;}
 public static string FileName(string p){return p.Substring(p.LastIndexOf('/')+1);}
 public static string Dir(string p){return p.Substring(0,p.LastIndexOf('/')+1);}
 public static bool Equal(string a,string b){return String.Equals(a,b,StringComparison.OrdinalIgnoreCase);}
 public static bool Named(Item f){return !String.IsNullOrEmpty(f.named_sha256);}
 public static string FileHash(Item f){return Named(f)?f.named_sha256:f.sha256;}
 public static void Validate(Core c){
   var paths=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
   foreach(var g in c.games){if(String.IsNullOrWhiteSpace(g.canonical_output)||!g.canonical_output.EndsWith(".rom",StringComparison.OrdinalIgnoreCase)||!Equal(Dir(g.output),Dir(g.canonical_output))||g.sha256==null||g.sha256.Length!=64||g.legacy_outputs==null||!paths.Add(g.canonical_output))throw new Exception("Missing or invalid verified ROM naming manifest for "+c.id+": "+g.title);}
   foreach(var g in c.games)foreach(var a in g.legacy_outputs){if(!Equal(Dir(g.output),Dir(a))||!a.EndsWith(".rom",StringComparison.OrdinalIgnoreCase)||paths.Contains(a))throw new Exception("Unsafe legacy alias: "+a);}
   foreach(var f in c.files)if(Named(f)&&(f.named_sha256.Length!=64||f.named_size<=0||f.named_dependencies==null||f.named_dependencies.Length==0||f.named_dependencies.Any(a=>!paths.Contains(a))))throw new Exception("Invalid named APF manifest: "+f.path);
 }
 public static void Patch(Core c,Item f,string original,string dest){
   if(!Named(f))throw new Exception("File has no naming migration");
   if(!Manager.Match(original,f.sha256))throw new Exception("Original APF file failed checksum: "+f.path);
   var bytes=File.ReadAllBytes(original);string content=new UTF8Encoding(false,true).GetString(bytes);
   var map=c.games.ToDictionary(g=>FileName(g.output),g=>FileName(g.canonical_output),StringComparer.OrdinalIgnoreCase);
   string patched=FilenamePattern.Replace(content,m=>{
       string v=Json.Deserialize<string>(m.Groups[2].Value);int slash=Math.Max(v.LastIndexOf('/'),v.LastIndexOf('\\'));string name=v.Substring(slash+1),replacement;
       if(!map.TryGetValue(name,out replacement)||name==replacement)return m.Value;
       // Quotes and backslashes only; canonical names are sanitized and UTF-8 is kept unchanged.
       string value=v.Substring(0,slash+1)+replacement;
       return m.Groups[1].Value+"\""+value.Replace("\\","\\\\").Replace("\"","\\\"")+"\"";
   });
   var data=new UTF8Encoding(false,true).GetBytes(patched);Directory.CreateDirectory(Path.GetDirectoryName(dest));File.WriteAllBytes(dest,data);
   if(data.LongLength!=f.named_size||!Manager.Match(dest,f.named_sha256))throw new Exception("Named APF checksum mismatch: "+f.path);
 }
 public static string ExactPath(string p){if(!File.Exists(p))return null;string dir=Path.GetDirectoryName(p),name=Path.GetFileName(p);return Directory.EnumerateFiles(dir).FirstOrDefault(a=>Equal(Path.GetFileName(a),name));}
 public static bool ExactName(string p){string a=ExactPath(p);return a!=null&&String.Equals(Path.GetFileName(a),Path.GetFileName(p),StringComparison.Ordinal);}
 public static void FixCase(string p,string expected,Action<string> log,Result res,uint? serial=null){
   string actual=ExactPath(p);if(actual==null||String.Equals(Path.GetFileName(actual),Path.GetFileName(p),StringComparison.Ordinal))return;
   if(!Manager.Match(actual,expected))throw new Exception("Case correction requires verified ROM content.");
   // A temporary name is necessary on FAT/exFAT and Windows' case-insensitive volumes.
   string tmp=actual+".rename-"+Guid.NewGuid().ToString("N")+".tmp";CardGuard.Check(p,serial);File.Move(actual,tmp);
   try{CardGuard.Check(p,serial);File.Move(tmp,p);}catch{CardGuard.Check(p,serial);if(File.Exists(tmp)&&!File.Exists(actual))File.Move(tmp,actual);throw;}
   if(!Manager.Match(p,expected)||!ExactName(p))throw new Exception("Could not verify corrected filename.");
   res.renamed++;log("  RENAMED: "+Path.GetFileName(actual)+" -> "+Path.GetFileName(p));
 }
 public static string FindLegacy(Core c,Game g,string sd){foreach(var rel in g.legacy_outputs){string path=Manager.Safe(sd,rel);if(Manager.Match(path,g.sha256))return path;}return null;}
 static void CollectRefs(string root,HashSet<string> refs){
   if(!Directory.Exists(root))return;var pending=new Stack<string>();pending.Push(root);
   while(pending.Count>0){var dir=pending.Pop();if((File.GetAttributes(dir)&FileAttributes.ReparsePoint)!=0)continue;
     foreach(var f in Directory.EnumerateFiles(dir,"*.json")){if((File.GetAttributes(f)&FileAttributes.ReparsePoint)!=0)continue;CollectFile(f,refs);}
     foreach(var d in Directory.EnumerateDirectories(dir))if((File.GetAttributes(d)&FileAttributes.ReparsePoint)==0)pending.Push(d);
   }
 }
 static void CollectFile(string f,HashSet<string> refs){foreach(Match m in FilenamePattern.Matches(File.ReadAllText(f))){string v=Json.Deserialize<string>(m.Groups[2].Value);refs.Add(v.Substring(Math.Max(v.LastIndexOf('/'),v.LastIndexOf('\\'))+1));}}
 public static void Cleanup(Core c,string sd,string backup,HashSet<string> ready,Result res,Action<string> log,Func<bool> cancelled,uint? serial=null){
   // The caller must have published and verified every relevant APF reference before this runs.
   var canonical=new HashSet<string>(c.games.Select(g=>g.canonical_output),StringComparer.OrdinalIgnoreCase);
   var aliases=c.games.SelectMany(g=>g.legacy_outputs).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
   if(!aliases.Any(a=>File.Exists(Manager.Safe(sd,a))))return;
   var refs=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
   // Other installed instances can reference these shared platform assets. Do not
   // alter those instances or remove a filename still referenced by one.
   foreach(string platform in c.platform_ids)CollectRefs(Manager.Safe(sd,"Assets/"+platform),refs);
   string cores=Manager.Safe(sd,"Cores");if(Directory.Exists(cores))foreach(string d in Directory.EnumerateDirectories(cores)){
     if((File.GetAttributes(d)&FileAttributes.ReparsePoint)!=0)continue;
     var f=Path.Combine(d,"data.json");if(File.Exists(f)&&(File.GetAttributes(f)&FileAttributes.ReparsePoint)==0)CollectFile(f,refs);
   }
   foreach(string rel in aliases){if(cancelled())break;if(canonical.Contains(rel))continue;string old=Manager.Safe(sd,rel);if(!File.Exists(old))continue;
      if(refs.Contains(FileName(rel))){res.conflicts++;log("  KEPT (still referenced by installed APF): "+Path.GetFileName(old));continue;}
      var games=c.games.Where(g=>g.legacy_outputs.Contains(rel,StringComparer.OrdinalIgnoreCase)).ToArray();string hash=Manager.Hash(old);
      var gmatch=games.FirstOrDefault(g=>ready.Contains(g.canonical_output)&&Equal(g.sha256,hash)&&Manager.Match(Manager.Safe(sd,g.canonical_output),g.sha256));
      if(gmatch==null){res.conflicts++;log("  KEPT (unverified/different ROM): "+Path.GetFileName(old));continue;}
      // Keep an independently verified backup on the PC before removing a duplicate from SD.
      string bak=Manager.Safe(backup,"removed-legacy/"+rel);Directory.CreateDirectory(Path.GetDirectoryName(bak));File.Copy(old,bak,false);
      if(!Manager.Match(bak,hash)||!Manager.Match(old,hash)||!Manager.Match(Manager.Safe(sd,gmatch.canonical_output),hash))throw new Exception("Duplicate changed during cleanup: "+rel);
      CardGuard.Check(sd,serial);File.Delete(old);res.removed++;log("  REMOVED DUPLICATE: "+Path.GetFileName(old)+" (verified "+FileName(gmatch.canonical_output)+")");
   }
 }
}
