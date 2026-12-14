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
 public static readonly string ManifestUrl="https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager_Public/manager-release.json";
 static Version Validate(ManagerRelease m){Version v;if(m==null||!Version.TryParse(m.version,out v)||m.sha256==null||!Regex.IsMatch(m.sha256,"^[a-fA-F0-9]{64}$")||m.size<=0||m.size>250L*1024*1024||m.url==null||!m.url.StartsWith("https://github.com/bazset/OpenFPGA_BAZSET/releases/download/pocket-manager-public-v",StringComparison.Ordinal)||!m.url.EndsWith(".zip",StringComparison.OrdinalIgnoreCase))throw new Exception("Invalid manager release manifest.");return v;}
 public static ManagerRelease Check(){string p=Path.Combine(Manager.Data,"manager-release.download.json");ManagerRelease newest=null;Exception failure=null;foreach(string url in new[]{"https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/refs/heads/main/Pocket_Manager_Public/manager-release.json?check="+DateTime.UtcNow.ToString("yyyyMMddHHmm"),ManifestUrl}){try{Manager.Download(url,p);var m=new JavaScriptSerializer().Deserialize<ManagerRelease>(File.ReadAllText(p));var version=Validate(m);if(newest==null||version>Validate(newest))newest=m;}catch(Exception e){failure=e;}}if(newest==null)throw failure??new Exception("Manager update manifest unavailable.");return Validate(newest)>Assembly.GetExecutingAssembly().GetName().Version?newest:null;}
 static void DeleteTemp(string p){for(int i=0;i<10;i++){try{if(File.Exists(p))File.Delete(p);return;}catch(IOException){System.Threading.Thread.Sleep(100);}catch(UnauthorizedAccessException){System.Threading.Thread.Sleep(100);}}}
 public static string Install(ManagerRelease m,Action<int> progress=null){Validate(m);if(Manager.NetworkDisabled)throw new Exception("Offline: application update not downloaded.");string tmp=Path.Combine(Path.GetTempPath(),"BAZSET-PocketManagerPublic-"+Guid.NewGuid().ToString("N")+".zip.part");try{
  ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;var req=(HttpWebRequest)WebRequest.Create(m.url);req.UserAgent="BAZSET-Pocket-Manager/0.3";req.Timeout=30000;req.ReadWriteTimeout=30000;
  using(var registration=Manager.WorkToken.Register(()=>req.Abort()))using(var response=(HttpWebResponse)req.GetResponse())using(var input=response.GetResponseStream())using(var output=new FileStream(tmp,FileMode.CreateNew,FileAccess.Write,FileShare.None)){byte[] buffer=new byte[65536];long done=0;int count,last=-1;while((count=input.Read(buffer,0,buffer.Length))>0){Manager.WorkToken.ThrowIfCancellationRequested();done+=count;if(done>m.size)throw new Exception("Application download exceeds published size.");output.Write(buffer,0,count);int percent=(int)(done*100/m.size);if(percent!=last&&progress!=null){last=percent;progress(percent);}}}
  Manager.WorkToken.ThrowIfCancellationRequested();if(new FileInfo(tmp).Length!=m.size||!Manager.Match(tmp,m.sha256))throw new Exception("Manager update failed its SHA-256 check.");return Extract(m,tmp);
 }finally{DeleteTemp(tmp);}}
 internal static string Extract(ManagerRelease m,string zip){
   var expected=Validate(m);if(new FileInfo(zip).Length!=m.size||!Manager.Match(zip,m.sha256))throw new Exception("Update package SHA-256 mismatch.");
   string root=Path.Combine(Path.GetTempPath(),"BAZSET-public-update-"+Guid.NewGuid().ToString("N")),stage=Path.Combine(root,"payload");Directory.CreateDirectory(stage);bool complete=false;
   try{using(var z=ZipFile.OpenRead(zip)){long total=0;foreach(var e in z.Entries){
       Manager.WorkToken.ThrowIfCancellationRequested();if(String.IsNullOrEmpty(e.Name))continue;
       string rel=e.FullName.Replace('\\','/');const string prefix="BAZSET Pocket Manager Public/";if(!rel.StartsWith(prefix,StringComparison.Ordinal))throw new Exception("Unexpected application archive structure.");rel=rel.Substring(prefix.Length);
       if(rel!="BAZSET_Pocket_Manager_Public.exe"&&rel!="catalogue.json"&&rel!="README.txt"&&!rel.StartsWith("adapters/")&&!rel.StartsWith("theme/")&&!rel.StartsWith("upstream-licenses/"))throw new Exception("Unexpected application file: "+rel);
       total+=e.Length;if(total>500L*1024*1024)throw new Exception("Application update is too large.");
       string dst=Manager.Safe(stage,rel);Directory.CreateDirectory(Path.GetDirectoryName(dst));e.ExtractToFile(dst,false);
     }}
     string exe=Manager.Safe(stage,"BAZSET_Pocket_Manager_Public.exe");var identity=AssemblyName.GetAssemblyName(exe);if(identity.Name!="BAZSET_Pocket_Manager_Public")throw new IOException("Not a public-edition updater.");var actual=identity.Version;
     if(actual.Major!=expected.Major||actual.Minor!=expected.Minor||Math.Max(0,actual.Build)!=Math.Max(0,expected.Build)||Math.Max(0,actual.Revision)!=Math.Max(0,expected.Revision)||!File.Exists(Manager.Safe(stage,"catalogue.json")))throw new Exception("Application update version or content mismatch.");
     Manager.Load(Manager.Safe(stage,"catalogue.json"));complete=true;return exe;
   }finally{if(!complete)try{Directory.Delete(root,true);}catch{}}
 }
}
