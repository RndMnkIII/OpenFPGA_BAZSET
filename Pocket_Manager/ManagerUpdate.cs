using System;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using System.Reflection;
using System.Linq;

public sealed class ManagerRelease {public string version,url,sha256;public long size;}
public static class ManagerUpdate {
 public static readonly string ManifestUrl="https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager/manager-release.json";
 static Version Validate(ManagerRelease m){Version v;if(m==null||!Version.TryParse(m.version,out v)||m.sha256==null||!Regex.IsMatch(m.sha256,"^[a-fA-F0-9]{64}$")||m.size<=0||m.size>250L*1024*1024||m.url==null||!m.url.StartsWith("https://github.com/bazset/OpenFPGA_BAZSET/releases/download/pocket-manager-v",StringComparison.Ordinal)||!m.url.EndsWith(".zip",StringComparison.OrdinalIgnoreCase))throw new Exception("Invalid manager release manifest.");return v;}
 public static ManagerRelease Check(){string p=Path.Combine(Manager.Data,"manager-release.download.json");Manager.Download(ManifestUrl,p);var m=new JavaScriptSerializer().Deserialize<ManagerRelease>(File.ReadAllText(p));return Validate(m)>Assembly.GetExecutingAssembly().GetName().Version?m:null;}
 public static string Download(ManagerRelease m){Validate(m);if(Manager.NetworkDisabled)throw new Exception("Offline: application update not downloaded.");string dir=Path.Combine(Manager.Data,"app-downloads");Directory.CreateDirectory(dir);string dest=Path.Combine(dir,"BAZSET_Pocket_Manager_v"+m.version+"-"+m.sha256.Substring(0,12)+".zip"),tmp=Path.Combine(dir,"."+Guid.NewGuid().ToString("N").Substring(0,12)+".part");try{if(File.Exists(dest)&&new FileInfo(dest).Length==m.size&&Manager.Match(dest,m.sha256))return dest;ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;using(var w=new TimedWebClient()){w.Headers.Add("User-Agent","BAZSET-Pocket-Manager/0.3");w.DownloadFile(m.url,tmp);}if(new FileInfo(tmp).Length!=m.size||!Manager.Match(tmp,m.sha256))throw new Exception("Manager update failed its SHA-256 check.");if(File.Exists(dest))File.Delete(dest);File.Move(tmp,dest);return dest;}finally{if(File.Exists(tmp))File.Delete(tmp);}}
 public static string Install(ManagerRelease m){return Extract(m,Download(m));}
 internal static string Extract(ManagerRelease m,string zip){
   var expected=Validate(m);if(new FileInfo(zip).Length!=m.size||!Manager.Match(zip,m.sha256))throw new Exception("Update package SHA-256 mismatch.");
   string root=Path.Combine(Manager.Data,"versions"),stage=Path.Combine(root,".s-"+Guid.NewGuid().ToString("N").Substring(0,12)),final=Path.Combine(root,"v"+m.version+"-"+Guid.NewGuid().ToString("N").Substring(0,6));Directory.CreateDirectory(stage);
   try{using(var z=ZipFile.OpenRead(zip)){long total=0;foreach(var e in z.Entries){
       if(String.IsNullOrEmpty(e.Name))continue;
       string rel=e.FullName.Replace('\\','/');const string prefix="BAZSET Pocket Manager/";if(!rel.StartsWith(prefix,StringComparison.Ordinal))throw new Exception("Unexpected application archive structure.");rel=rel.Substring(prefix.Length);
       if(rel!="BAZSET_Pocket_Manager.exe"&&rel!="catalogue.json"&&rel!="README.txt"&&!rel.StartsWith("adapters/")&&!rel.StartsWith("theme/"))throw new Exception("Unexpected application file: "+rel);
       total+=e.Length;if(total>500L*1024*1024)throw new Exception("Application update is too large.");
       string dst=Manager.Safe(stage,rel);Directory.CreateDirectory(Path.GetDirectoryName(dst));e.ExtractToFile(dst,false);
     }}
     string exe=Manager.Safe(stage,"BAZSET_Pocket_Manager.exe");var actual=AssemblyName.GetAssemblyName(exe).Version;
     if(actual.Major!=expected.Major||actual.Minor!=expected.Minor||Math.Max(0,actual.Build)!=Math.Max(0,expected.Build)||Math.Max(0,actual.Revision)!=Math.Max(0,expected.Revision)||!File.Exists(Manager.Safe(stage,"catalogue.json")))throw new Exception("Application update version or content mismatch.");
     Directory.Move(stage,final);return Manager.Safe(final,"BAZSET_Pocket_Manager.exe");
   }finally{if(Directory.Exists(stage))Directory.Delete(stage,true);}
 }
}
