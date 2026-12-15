using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
public sealed class InstalledCore {public string version,date,caption;public bool installed,update;public string id;}
public static class InstalledVersions {
 public static Dictionary<string,object> Object(object o){return o as Dictionary<string,object>;}
 public static Dictionary<string,object> Metadata(string path){var j=new JavaScriptSerializer().Deserialize<Dictionary<string,object>>(File.ReadAllText(path));return Object(Object(j["core"])["metadata"]);}
 public static string Field(Dictionary<string,object> d,string key){object v;return d!=null&&d.TryGetValue(key,out v)?Convert.ToString(v):"";}
 // Natural comparisons are conservative: compare the same version family only.
 public static int? Compare(string installed,string latest,string installedDate,string latestDate){
   if(String.Equals(installed,latest,StringComparison.OrdinalIgnoreCase))return 0;
   if(String.IsNullOrWhiteSpace(installed)||String.IsNullOrWhiteSpace(latest))return null;
   string a=installed.Trim().ToLowerInvariant(),b=latest.Trim().ToLowerInvariant();
   var famA=Regex.Match(a,@"^[a-z]+").Value;var famB=Regex.Match(b,@"^[a-z]+").Value;
   if(famA==famB||famA=="v"&&famB==""||famB=="v"&&famA==""){
     var aa=Regex.Matches(a,@"\d+").Cast<Match>().Select(m=>m.Value).ToArray();var bb=Regex.Matches(b,@"\d+").Cast<Match>().Select(m=>m.Value).ToArray();
     if(aa.Length>0&&bb.Length>0){for(int i=0;i<Math.Max(aa.Length,bb.Length);i++){long x=0,y=0;if(i<aa.Length)Int64.TryParse(aa[i],out x);if(i<bb.Length)Int64.TryParse(bb[i],out y);if(x!=y)return x<y?-1:1;}}
   }
   DateTime da,db;if(DateTime.TryParse(installedDate,out da)&&DateTime.TryParse(latestDate,out db)&&da.Date!=db.Date)return da.Date<db.Date?-1:1;
   return null;
 }
 public static InstalledCore Read(Core c,string sd){
   var r=new InstalledCore{caption="Select SD card",version="",id=""};if(String.IsNullOrWhiteSpace(sd)||!Directory.Exists(sd))return r;
   r.caption="Not installed";try{foreach(string id in c.core_ids){string dir=Manager.Safe(sd,"Cores/"+id);string p=Manager.Safe(sd,"Cores/"+id+"/core.json");if(!Directory.Exists(dir))continue;if(!File.Exists(p)){if(Directory.EnumerateFileSystemEntries(dir).Any()){r.installed=true;r.id=id;r.caption="Installed - metadata missing";return r;}continue;}r.installed=true;r.id=id;var md=Metadata(p);r.version=Field(md,"version");r.date=Field(md,"date_release");var cmp=Compare(r.version,c.version,r.date,c.release_date);r.update=cmp.HasValue&&cmp.Value<0;r.caption=r.update?"Update available":cmp==0?"Installed - current":cmp>0?"Installed - newer":"Installed - version differs";return r;}}catch{r.caption="Version unavailable";}return r;
 }
}
