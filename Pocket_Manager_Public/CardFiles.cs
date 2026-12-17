using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Text;
using System.Text.RegularExpressions;
public static class CardFiles {
static bool Id(string s){return Regex.IsMatch(s??"", @"^[A-Za-z0-9_.-]+$");}
public static string Backup(string sd,string rel){string dest=Manager.Safe(sd,rel);if(!File.Exists(dest))return null;string dir=Path.Combine(Manager.Data,"artwork-backups","presentation-"+DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,8));string backup=Manager.Safe(dir,rel);Directory.CreateDirectory(Path.GetDirectoryName(backup));string hash=Manager.Hash(dest);File.Copy(dest,backup);if(!Manager.Match(backup,hash))throw new Exception("Backup verification failed.");return backup;}
public static void WriteVerified(string source,string dest,string hash,bool renameOnly=false,uint? serial=null,string prior=null){
  Action check=()=>CardGuard.Check(dest,serial);
  check();Directory.CreateDirectory(Path.GetDirectoryName(dest));
  string tmp=dest+".bpm-"+Guid.NewGuid().ToString("N")+".tmp",old=tmp+".original";
  bool moved=false,placed=false;
  try {
   check();File.Copy(source,tmp);
   if(!Manager.Match(tmp,hash))throw new IOException("SD copy integrity failed.");
   check();
   if(prior!=null&&(prior.Length==0?File.Exists(dest):!Manager.Match(dest,prior)))throw new IOException("Destination changed during backup. Rescan before retrying.");
   if(File.Exists(dest)){
    if(!renameOnly){
     check();
     try{File.Replace(tmp,dest,old);placed=true;moved=true;}
     catch(PlatformNotSupportedException){}
     catch(IOException){check();if(!File.Exists(tmp)||File.Exists(old)||!File.Exists(dest))throw;}
    }
    if(!placed){check();File.Move(dest,old);moved=true;}
   }
   if(!placed){check();File.Move(tmp,dest);placed=true;}
   check();
   if(!Manager.Match(dest,hash))throw new IOException("Destination checksum failed.");
   if(moved){check();File.Delete(old);}
  }catch(Exception original){
   try{
    check();
    if(moved&&!File.Exists(old))throw new IOException("The original file cannot be located.");
    if(placed&&File.Exists(dest)){check();File.Move(dest,tmp);}
    if(moved){
     check();File.Move(old,dest);
     if(!String.IsNullOrEmpty(prior)&&!Manager.Match(dest,prior))throw new IOException("Restored file failed verification.");
    }
   }catch(Exception rollback){
    throw new IOException(original.Message+" Recovery paused. Check the original card for "+old+". "+rollback.Message,original);
   }
   throw;
  }finally{try{check();File.Delete(tmp);}catch{}}
 }
static string OverridePath(string platform,string hash){return Manager.Safe(Path.Combine(Manager.Data,"marquee-choices"),platform+"/"+hash+".txt");}
public static void RememberChoice(string platform,string hash){try{string p=OverridePath(platform,hash);Directory.CreateDirectory(Path.GetDirectoryName(p));File.WriteAllText(p,hash);}catch{}}
public static bool IsChosenArt(string sd,string rel){try{if(!rel.StartsWith("Platforms/_images/",StringComparison.OrdinalIgnoreCase)||!rel.EndsWith(".bin",StringComparison.OrdinalIgnoreCase))return false;string platform=Path.GetFileNameWithoutExtension(rel);if(!Id(platform))return false;string dest=Manager.Safe(sd,rel);if(!File.Exists(dest)||new FileInfo(dest).Length!=171930)return false;string hash=Manager.Hash(dest);return File.Exists(OverridePath(platform,hash));}catch{return false;}}
public static byte[] ImportNativeMarquee(string path){return ImportNativeMarquee(path,null,false);}
 public static byte[] ImportNativeMarquee(string path,Rectangle? crop,bool fullBleed){if(new FileInfo(path).Length>40L*1024*1024)throw new Exception("Image is too large.");using(var src=Image.FromFile(path)){if(src.Width<=0||src.Height<=0||(long)src.Width*src.Height>40000000)throw new Exception("Image dimensions too large.");using(var fitted=new Bitmap(521,165,System.Drawing.Imaging.PixelFormat.Format24bppRgb)){using(var g=Graphics.FromImage(fitted)){g.Clear(Color.Black);g.InterpolationMode=System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;Rectangle area=crop??new Rectangle(0,0,src.Width,src.Height);if(area.X<0||area.Y<0||area.Width<1||area.Height<1||area.Right>src.Width||area.Bottom>src.Height)throw new IOException("Marquee crop is outside original image.");float scale=Math.Min(521f/area.Width,165f/area.Height);int w=Math.Max(1,(int)Math.Round(area.Width*scale)),h=Math.Max(1,(int)Math.Round(area.Height*scale));double ratio=area.Width/(double)area.Height;if(fullBleed&&ratio>=2.4&&ratio<=4.1){w=521;h=165;}g.DrawImage(src,new Rectangle((521-w)/2,(165-h)/2,w,h),area,GraphicsUnit.Pixel);}byte[] result=new byte[171930];for(int x=0;x<521;x++)for(int y=0;y<165;y++){Color c=fitted.GetPixel(x,y);int gray=(299*c.R+587*c.G+114*c.B+500)/1000;if(fullBleed)gray=(int)Math.Round(255*Math.Pow(gray/255.0,0.74));int pos=((520-x)*165+y)*2;result[pos]=(byte)(255-gray);}return result;}}}
public static class ArtChange {
  [System.Runtime.InteropServices.DllImport("kernel32.dll",CharSet=System.Runtime.InteropServices.CharSet.Unicode,SetLastError=true)]
  static extern bool GetVolumeInformation(string path,StringBuilder name,uint capacity,out uint id,out uint length,out uint flags,StringBuilder fs,uint fsSize);
  public static uint Identity(string sd){
   uint id,length,flags;
   if(!GetVolumeInformation(Path.GetPathRoot(Path.GetFullPath(sd)),null,0,out id,out length,out flags,null,0))
    throw new IOException("Cannot identify the SD card. Reconnect it and refresh inventory.");
   return id;
  }

}
}