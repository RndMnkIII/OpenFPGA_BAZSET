using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Collections.Generic;
using System.Text.RegularExpressions;

public static class CatalogueArtwork {
 public static void Validate(Core c){
   if(String.IsNullOrEmpty(c.artwork_sha256)&&String.IsNullOrEmpty(c.artwork_url))return; // schema 1 legacy catalogue
   if(c.artwork_sha256==null||!Regex.IsMatch(c.artwork_sha256,"^[0-9a-fA-F]{64}$")||c.artwork_size<=0||c.artwork_size>4*1024*1024||c.artwork_url==null||!c.artwork_url.StartsWith("https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager_Public/",StringComparison.Ordinal)||!c.artwork_url.EndsWith(".jpg",StringComparison.OrdinalIgnoreCase))throw new Exception("Invalid catalogue artwork: "+c.id);
 }
 public static string Local(Core c) {
   if(String.IsNullOrEmpty(c.artwork_sha256))return null;
   string bundled=Manager.Safe(Manager.Home,"theme/marquees/"+c.id+".jpg");
   if(Manager.Match(bundled,c.artwork_sha256))return bundled;
   string cached=Manager.Safe(Manager.Data,"preview-art/"+c.artwork_sha256+".jpg");
   return Manager.Match(cached,c.artwork_sha256)?cached:null;
 }
 public static int Fetch(Catalog cat,Action<string> log){
   int updated=0;if(Manager.NetworkDisabled)return updated;
   foreach(var c in cat.Entries().Concat(cat.development??new Core[0])){if(Manager.NetworkDisabled)break;try{
     if(String.IsNullOrEmpty(c.artwork_url)||Local(c)!=null)continue;
     string dest=Manager.Safe(Manager.Data,"preview-art/"+c.artwork_sha256+".jpg"),tmp=Path.Combine(Path.GetDirectoryName(dest),"."+Guid.NewGuid().ToString("N").Substring(0,12)+".download");
     try{Manager.Download(c.artwork_url,tmp);if(new FileInfo(tmp).Length!=c.artwork_size||!Manager.Match(tmp,c.artwork_sha256))throw new Exception("Artwork checksum mismatch.");
       using(var im=Image.FromFile(tmp)){if(im.Width>4096||im.Height>4096||im.Width<1||im.Height<1)throw new Exception("Artwork dimensions invalid.");}
       if(File.Exists(dest))File.Delete(dest);File.Move(tmp,dest);updated++;
     }finally{if(File.Exists(tmp))File.Delete(tmp);}
   }catch(Exception e){log("Artwork for "+c.title+": "+e.Message);}}
   return updated;
 }
}
