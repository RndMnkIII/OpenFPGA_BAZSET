using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Collections.Generic;
using System.Net;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using System.Drawing;
using System.Drawing.Imaging;

public sealed class ArtResult {public int cores,checkedFiles,updated,stale,errors;public string revision; public bool live;}
public static class PocketArtwork {
 static readonly string Prefix="https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/";
 public static bool IsArt(Item f){return f.path.StartsWith("Platforms/_images/",StringComparison.OrdinalIgnoreCase)&&f.path.EndsWith(".bin",StringComparison.OrdinalIgnoreCase)||f.path.StartsWith("Cores/",StringComparison.OrdinalIgnoreCase)&&f.path.EndsWith("/icon.bin",StringComparison.OrdinalIgnoreCase);}
 public static Bitmap Decode(string file){if(!File.Exists(file))return null;byte[] b=File.ReadAllBytes(file);if(b.Length!=521*165*2)return null;var img=new Bitmap(521,165,PixelFormat.Format24bppRgb);try{var data=img.LockBits(new Rectangle(0,0,521,165),ImageLockMode.WriteOnly,PixelFormat.Format24bppRgb);try{byte[] pixels=new byte[data.Stride*165];for(int x=0;x<521;x++)for(int y=0;y<165;y++){int pos=((520-x)*165+y)*2;int v=b[pos]+b[pos+1]*256;if(v>255)throw new Exception("Invalid Pocket grayscale marquee.");byte gray=(byte)(255-v);int o=y*data.Stride+x*3;pixels[o]=pixels[o+1]=pixels[o+2]=gray;}System.Runtime.InteropServices.Marshal.Copy(pixels,0,data.Scan0,pixels.Length);}finally{img.UnlockBits(data);}return img;}catch{img.Dispose();throw;}}
 static string LiveRevision(){ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;using(var w=new TimedWebClient()){w.Headers.Add("User-Agent","BAZSET-Pocket-Manager/0.3");w.Headers.Add("Accept","application/vnd.github+json");string json=w.DownloadString("https://api.github.com/repos/bazset/OpenFPGA_BAZSET/commits/main");var d=new JavaScriptSerializer().Deserialize<Dictionary<string,object>>(json);string sha=Convert.ToString(d["sha"]);if(!Regex.IsMatch(sha,"^[a-fA-F0-9]{40}$"))throw new Exception("Invalid GitHub commit identity.");return sha.ToLowerInvariant();}}
 static void ValidateArt(Item f,byte[] bytes){if(f.path.StartsWith("Platforms/_images/",StringComparison.OrdinalIgnoreCase)){if(bytes.Length!=171930)throw new Exception("Incorrect Pocket marquee size.");for(int i=1;i<bytes.Length;i+=2)if(bytes[i]!=0)throw new Exception("Invalid grayscale marquee data.");}else if(bytes.Length!=2592)throw new Exception("Incorrect Pocket core icon size.");}
 public static int RepairBranding(Catalog cat,string sd,Action<string> log,bool sandbox=false,System.Threading.CancellationToken token=default(System.Threading.CancellationToken)){LibraryService.ValidateSD(sd,sandbox);var data=new JavaScriptSerializer().Deserialize<Dictionary<string,string>>(File.ReadAllText(Path.Combine(Manager.Home,"theme","bazset-core-icon.json")));byte[] bytes=Convert.FromBase64String(data["base64"]);const string expected="a44007aa5cd5fd9657830b2ec7f63812278f4e40d3fef0134d2699bf60062873";string tmp=Path.Combine(Path.GetTempPath(),"bpm-brand-"+Guid.NewGuid().ToString("N")+".bin");int n=0;try{File.WriteAllBytes(tmp,bytes);if(bytes.Length!=2592||!Manager.Match(tmp,expected))throw new Exception("Official menu icon checksum failed.");foreach(var id in cat.Entries().SelectMany(c=>c.core_ids).Distinct(StringComparer.OrdinalIgnoreCase)){token.ThrowIfCancellationRequested();if(!id.StartsWith("bazset.",StringComparison.OrdinalIgnoreCase))continue;string core=Manager.Safe(sd,"Cores/"+id+"/core.json");if(!File.Exists(core))continue;string rel="Cores/"+id+"/icon.bin",dst=Manager.Safe(sd,rel);if(Manager.Match(dst,expected))continue;CommunityPresentation.Backup(sd,rel);CommunityPresentation.WriteVerified(tmp,dst,expected);n++;log("BAZSET menu icon repaired: "+id);}}finally{if(File.Exists(tmp))File.Delete(tmp);}return n;}
 public static ArtResult Sync(Catalog cat,IEnumerable<Core> selected,string sd,bool update,bool sandbox,Action<string> log,Func<bool> cancelled,bool offline=false,string local=null){
   sd=Path.GetFullPath(sd);if(!Directory.Exists(sd))throw new Exception("Select an existing Pocket SD root.");if(!sandbox){string root=Path.GetPathRoot(sd);if(!String.Equals(root.TrimEnd('\\'),sd.TrimEnd('\\'),StringComparison.OrdinalIgnoreCase)||String.Equals(root,Path.GetPathRoot(Environment.SystemDirectory),StringComparison.OrdinalIgnoreCase))throw new Exception("Select the root of a non-system Pocket SD drive.");}
   var res=new ArtResult();if(update&&!cancelled()){try{res.updated+=RepairBranding(cat,sd,log,sandbox,Manager.WorkToken);}catch(Exception e){log("Branding check: "+e.Message);}}string rev=cat.revision;var run=DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-art-"+Guid.NewGuid().ToString("N").Substring(0,6);string stage=Path.Combine(Manager.Data,"staging",run),backup=Path.Combine(Manager.Data,"backups",run);Directory.CreateDirectory(stage);try{
    if(!offline&&!Manager.NetworkDisabled){try{rev=LiveRevision();res.live=true;log("Artwork: checking official GitHub revision "+rev.Substring(0,12));}catch(Exception e){log("Artwork: live GitHub check unavailable; checking the pinned release catalogue instead. "+e.Message);}}
    res.revision=rev;
    foreach(var c in selected){if(cancelled())break;if(!c.core_ids.Any(id=>File.Exists(Manager.Safe(sd,"Cores/"+id+"/core.json"))))continue;try{
      if(!c.url.StartsWith(Prefix,StringComparison.Ordinal))throw new Exception("Invalid official package URL.");string remainder=c.url.Substring(Prefix.Length);int slash=remainder.IndexOf('/');if(slash!=40||!Regex.IsMatch(remainder.Substring(0,slash),"^[a-fA-F0-9]{40}$"))throw new Exception("Package is not pinned to a GitHub commit.");
      string pack;bool pinned=offline||Manager.NetworkDisabled||!res.live||String.Equals(rev,remainder.Substring(0,slash),StringComparison.OrdinalIgnoreCase);
      if(pinned){pack=Manager.Package(c,Path.Combine(Manager.Data,"cache"),local,log,offline||Manager.NetworkDisabled);}
      else{pack=Manager.Safe(Path.Combine(Manager.Data,"art-cache"),rev+"/"+c.id+".zip");if(!File.Exists(pack))Manager.Download(Prefix+rev+remainder.Substring(slash),pack);}
      using(var z=ZipFile.OpenRead(pack)){
        // Only extract known, selected BAZSET platform marquees and core icons.
        foreach(var id in c.core_ids)if(z.GetEntry("Cores/"+id+"/core.json")==null)throw new Exception("Latest package no longer identifies the expected core.");
        foreach(var f in c.files.Where(IsArt)){if(cancelled())break;var entry=z.GetEntry(f.path);if(entry==null||entry.Length>200000)throw new Exception("Missing official artwork "+f.path);
          byte[] bytes;using(var stream=entry.Open())using(var mem=new MemoryStream()){stream.CopyTo(mem);bytes=mem.ToArray();}ValidateArt(f,bytes);
          string p=Manager.Safe(stage,c.id+"/"+f.path);Directory.CreateDirectory(Path.GetDirectoryName(p));File.WriteAllBytes(p,bytes);string expected=Manager.Hash(p);
          if(pinned&&!String.Equals(expected,f.sha256,StringComparison.OrdinalIgnoreCase))throw new Exception("Artwork manifest checksum mismatch.");
          string dest=Manager.Safe(sd,f.path);res.checkedFiles++;if(CommunityPresentation.IsChosenArt(sd,f.path)){log("  PRESERVED your selected marquee: "+f.path);continue;}
          if(Manager.Match(dest,expected)){log("  ART OK: "+f.path);continue;}
          res.stale++;if(update){var r=new Result();Manager.Publish(p,dest,expected,Path.Combine(backup,c.id),f.path,r);res.updated++;log("  ART UPDATED: "+f.path);}else log("  ART OUTDATED/MISSING: "+f.path);
        }
      }res.cores++;
     }catch(Exception e){res.errors++;log("  ART ERROR "+c.title+": "+e.Message);}
    }
   }finally{try{Directory.Delete(stage,true);}catch{}}
   log("Artwork: "+res.cores+" installed cores, "+res.checkedFiles+" images/icons checked, "+res.updated+" updated, "+res.errors+" errors. "+(res.live?"Live GitHub verified.":"Pinned catalogue verified."));
   if(Directory.Exists(backup))log("Previous artwork backed up to "+backup);return res;
 }
}

