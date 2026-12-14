using System;
using System.IO;
using System.Net;
using System.Linq;
using System.Drawing;
using System.Collections.Generic;
using System.Windows.Forms;
using System.Threading.Tasks;
using System.Threading;
using System.Text;
using System.Text.RegularExpressions;
using System.Security.Cryptography;
using System.Web.Script.Serialization;

public sealed class CommunityArtOption {
 public string label,repo,@ref,path,sha;
 public override string ToString(){return label;}
}
public sealed class CommunityArtIndex {
 public Dictionary<string,string> names;
 public Dictionary<string,CommunityArtOption[]> art;
}
public static class CommunityPresentation {
 static readonly Lazy<CommunityArtIndex> index=new Lazy<CommunityArtIndex>(()=>new JavaScriptSerializer{MaxJsonLength=8*1024*1024}.Deserialize<CommunityArtIndex>(File.ReadAllText(Path.Combine(Manager.Home,"theme","community-platform-art.json"))));
 static bool Id(string name){return !String.IsNullOrEmpty(name)&&Regex.IsMatch(name,@"^[A-Za-z0-9_.-]+$")&&name!="."&&name!="..";}
 public static string Friendly(string id){try{string title;if(Id(id)&&index.Value.names.TryGetValue(id.ToLowerInvariant(),out title))return title;}catch{}return null;}
 static bool Raw(string name,LibraryCore c){return String.IsNullOrWhiteSpace(name)||String.Equals(name,c.platform_id,StringComparison.OrdinalIgnoreCase)||String.Equals(name,c.identifier,StringComparison.OrdinalIgnoreCase)||String.Equals(name,c.identifier.Split('.').Last(),StringComparison.OrdinalIgnoreCase);}
 public static string Title(LibraryCore c){string name=c.platform==null?null:c.platform.name;return Raw(name,c)?Friendly(c.platform_id)??(String.IsNullOrWhiteSpace(name)?c.identifier:name):name;}
 public static string PathFor(LibraryCore c,string sd){if(!Id(c.platform_id))throw new Exception("Invalid platform ID.");return Manager.Safe(sd,"Platforms/_images/"+c.platform_id+".bin");}
 // The Jotego generic placeholder is not game artwork (confirmed identical across 19 platforms).
 public const string GenericJotegoSha="bfef09e2d1bccc73e8955e73d2cd0db3acdf22e9";
 public static bool GenericJotego(string sha){return String.Equals(sha,GenericJotegoSha,StringComparison.OrdinalIgnoreCase);}
 static string LocalArtRoot{get{return Path.Combine(Manager.Data,"custom-marquees");}}
 public static CommunityArtOption RememberLocalArt(string platform,byte[] bytes,string label){
  if(!Id(platform)||bytes==null||!PocketProfile.NativeArt(bytes))throw new IOException("Invalid custom marquee.");
  string sha=BlobHash(bytes),rel=platform.ToLowerInvariant()+"/"+sha+".bin",dest=Manager.Safe(LocalArtRoot,rel);Directory.CreateDirectory(Path.GetDirectoryName(dest));
  if(!File.Exists(dest)){string temp=dest+"."+Guid.NewGuid().ToString("N")+".tmp";try{File.WriteAllBytes(temp,bytes);if(!File.Exists(dest))File.Move(temp,dest);}finally{try{File.Delete(temp);}catch{}}}
  if(!String.IsNullOrWhiteSpace(label))File.WriteAllText(dest+".txt",label.Replace("\r"," ").Replace("\n"," ").Substring(0,Math.Min(label.Length,120)));
  return new CommunityArtOption{repo="BAZSET/local",path=rel,sha=sha,label=label??"My artwork"};
 }
 public static CommunityArtOption[] Options(LibraryCore c){var result=new List<CommunityArtOption>();if(!Id(c.platform_id))return result.ToArray();try{string id=c.platform_id.ToLowerInvariant(),dir=Manager.Safe(LocalArtRoot,id);if(Directory.Exists(dir))foreach(var f in Directory.EnumerateFiles(dir,"*.bin").Take(50)){string sha=Path.GetFileNameWithoutExtension(f);if(!Regex.IsMatch(sha,@"^[0-9a-f]{40}$")||new FileInfo(f).Length!=171930||GenericJotego(sha))continue;string label="My artwork";try{if(File.Exists(f+".txt")&&new FileInfo(f+".txt").Length<1024)label=File.ReadAllText(f+".txt");}catch{}result.Add(new CommunityArtOption{repo="BAZSET/local",path=id+"/"+sha+".bin",sha=sha,label=label});}}catch{}try{CommunityArtOption[] a;if(index.Value.art.TryGetValue(c.platform_id.ToLowerInvariant(),out a))result.AddRange(a.Where(x=>!GenericJotego(x.sha)));}catch{}return result.ToArray();}
 public static string Backup(string sd,string rel){string dest=Manager.Safe(sd,rel);if(!File.Exists(dest))return null;string dir=Path.Combine(Manager.Data,"library-backups","presentation-"+DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,8));string backup=Manager.Safe(dir,rel);Directory.CreateDirectory(Path.GetDirectoryName(backup));string hash=Manager.Hash(dest);File.Copy(dest,backup);if(!Manager.Match(backup,hash))throw new Exception("Backup verification failed.");return backup;}
 // An exFAT/FAT-compatible same-directory replacement with an intact original until verification.
 public static void WriteVerified(string source,string dest,string hash, bool renameOnly=false){
  Directory.CreateDirectory(Path.GetDirectoryName(dest));string tmp=dest+".bpm-"+Guid.NewGuid().ToString("N")+".tmp",old=tmp+".original";bool moved=false,placed=false;
  try{File.Copy(source,tmp);if(!Manager.Match(tmp,hash))throw new Exception("SD copy integrity failed.");
   if(File.Exists(dest)){if(!renameOnly){try{File.Replace(tmp,dest,old);placed=true;moved=true;}catch(PlatformNotSupportedException){}catch(IOException){if(!File.Exists(tmp)||File.Exists(old)||!File.Exists(dest))throw;}}
    if(!placed){File.Move(dest,old);moved=true;File.Move(tmp,dest);placed=true;}
   }else{File.Move(tmp,dest);placed=true;}
   if(!Manager.Match(dest,hash))throw new Exception("Destination checksum failed.");if(moved)File.Delete(old);
  }catch{if(moved&&File.Exists(old)){if(placed&&File.Exists(dest))File.Delete(dest);File.Move(old,dest);}else if(placed&&File.Exists(dest))File.Delete(dest);throw;}finally{try{File.Delete(tmp);}catch{}}
 }
 public static bool ApplyName(LibraryCore c,string sd,Action<string> log){if(!Id(c.platform_id))return false;string title=Friendly(c.platform_id);if(String.IsNullOrWhiteSpace(title))return false;string rel="Platforms/"+c.platform_id+".json",dest=Manager.Safe(sd,rel);if(!File.Exists(dest))return false;
  var serializer=new JavaScriptSerializer();var obj=serializer.Deserialize<Dictionary<string,object>>(File.ReadAllText(dest));var data=(Dictionary<string,object>)obj["platform"];string old=data.ContainsKey("name")?Convert.ToString(data["name"]):null;if(!Raw(old,c)||old==title)return false;data["name"]=title;string tmp=Path.Combine(Path.GetTempPath(),"bpm-name-"+Guid.NewGuid().ToString("N")+".json");try{File.WriteAllText(tmp,serializer.Serialize(obj),new UTF8Encoding(false));Backup(sd,rel);WriteVerified(tmp,dest,Manager.Hash(tmp));log("Pocket display name: "+old+" -> "+title);return true;}finally{try{File.Delete(tmp);}catch{}}
 }
 static bool ValidateOption(CommunityArtOption a){if(a!=null&&a.repo=="BAZSET/local")return Regex.IsMatch(a.sha??"",@"^[0-9a-f]{40}$")&&a.path!=null&&a.path.Split('/').Length==2&&Id(a.path.Split('/')[0])&&a.path.Split('/')[1]==a.sha+".bin";return a!=null&&new[]{"dyreschlock/pocket-platform-images","Shissa43/Analogue-Pocket-Platform-Art","terminator2k2/Analogue-Pocket-Core-Art","syltendo/pocket-platform-images","Skyyblaze/Hyperdimension-Pocket-Core-Art"}.Contains(a.repo)&&Regex.IsMatch(a.@ref??"","^[0-9a-f]{40}$")&&Regex.IsMatch(a.sha??"","^[0-9a-f]{40}$")&&!String.IsNullOrEmpty(a.path)&&a.path.Split('/').All(x=>Id(x))&&a.path.EndsWith(".bin",StringComparison.OrdinalIgnoreCase);}
 public static string CurrentArtSha(string path){try{if(path==null||!File.Exists(path))return null;var b=File.ReadAllBytes(path);return b.Length==171930?BlobHash(b):null;}catch{return null;}}
 static string BlobHash(byte[] b){using(var h=SHA1.Create()){byte[] prefix=Encoding.ASCII.GetBytes("blob "+b.Length+"\0");h.TransformBlock(prefix,0,prefix.Length,prefix,0);h.TransformFinalBlock(b,0,b.Length);return BitConverter.ToString(h.Hash).Replace("-","").ToLowerInvariant();}}
 static bool Valid(string path,CommunityArtOption a){try{if(!File.Exists(path)||new FileInfo(path).Length!=171930)return false;byte[] b=File.ReadAllBytes(path);return BlobHash(b)==a.sha&&Enumerable.Range(0,b.Length/2).All(i=>b[i*2+1]==0);}catch{return false;}}
 static readonly Dictionary<string,object> artLocks=new Dictionary<string,object>();
 public static string GetArt(CommunityArtOption a,CancellationToken token=default(CancellationToken)){token.ThrowIfCancellationRequested();if(!ValidateOption(a))throw new Exception("Invalid artwork source.");object gate;lock(artLocks){if(!artLocks.TryGetValue(a.sha,out gate))artLocks[a.sha]=gate=new object();}while(!Monitor.TryEnter(gate,75))token.ThrowIfCancellationRequested();try{token.ThrowIfCancellationRequested();return GetArtInternal(a,token);}finally{Monitor.Exit(gate);}}
 static string GetArtInternal(CommunityArtOption a,CancellationToken token){token.ThrowIfCancellationRequested();if(!ValidateOption(a))throw new Exception("Invalid artwork source.");if(a.repo=="BAZSET/local"){string path=Manager.Safe(LocalArtRoot,a.path);if(!Valid(path,a))throw new IOException("Custom marquee failed integrity check.");return path;}string dir=Path.Combine(Manager.Data,"community-art-cache"),dest=Manager.Safe(dir,a.sha+".bin");if(Valid(dest,a))return dest;if(Manager.NetworkDisabled)throw new Exception("Offline: this marquee is not cached.");Directory.CreateDirectory(dir);string tmp=dest+"."+Guid.NewGuid().ToString("N")+".tmp";try{ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;ServicePointManager.DefaultConnectionLimit=Math.Max(ServicePointManager.DefaultConnectionLimit,6);var req=(HttpWebRequest)WebRequest.Create("https://raw.githubusercontent.com/"+a.repo+"/"+a.@ref+"/"+String.Join("/",a.path.Split('/').Select(Uri.EscapeDataString)));req.UserAgent="BAZSET-Pocket-Manager";req.Timeout=10000;req.ReadWriteTimeout=12000;using(var cancel=token.Register(()=>req.Abort()))using(var resp=(HttpWebResponse)req.GetResponse()){if(resp.ResponseUri.Scheme!="https"||resp.ContentLength>171930)throw new Exception("Invalid art response.");using(var st=resp.GetResponseStream())using(var outp=new FileStream(tmp,FileMode.CreateNew)){byte[] buf=new byte[8192];int n,total=0;while((n=st.Read(buf,0,buf.Length))>0){token.ThrowIfCancellationRequested();total+=n;if(total>171930)throw new Exception("Wrong marquee size.");outp.Write(buf,0,n);}}}token.ThrowIfCancellationRequested();if(!Valid(tmp,a))throw new Exception("Marquee checksum or grayscale format is incorrect.");WriteVerified(tmp,dest,Manager.Hash(tmp));return dest;}finally{try{File.Delete(tmp);}catch{}}}
 static string OverridePath(string platform,string hash){return Manager.Safe(Path.Combine(Manager.Data,"marquee-choices"),platform+"/"+hash+".txt");}
 public static void RememberRestoredMarquee(string sd,string rel,string hash){string platform=Path.GetFileNameWithoutExtension(rel);if(!Id(platform)||!rel.Equals("Platforms/_images/"+platform+".bin",StringComparison.OrdinalIgnoreCase))return;string path=Manager.Safe(sd,rel);if(File.Exists(path)&&new FileInfo(path).Length==171930&&PocketProfile.NativeArt(File.ReadAllBytes(path))&&Manager.Match(path,hash))RememberChoice(platform,hash);}
 static void RememberChoice(string platform,string hash){try{string p=OverridePath(platform,hash);Directory.CreateDirectory(Path.GetDirectoryName(p));File.WriteAllText(p,hash);}catch{}}
 public static bool IsChosenArt(string sd,string rel){try{if(!rel.StartsWith("Platforms/_images/",StringComparison.OrdinalIgnoreCase)||!rel.EndsWith(".bin",StringComparison.OrdinalIgnoreCase))return false;string platform=Path.GetFileNameWithoutExtension(rel);if(!Id(platform))return false;string dest=Manager.Safe(sd,rel);if(!File.Exists(dest)||new FileInfo(dest).Length!=171930)return false;string hash=Manager.Hash(dest);return File.Exists(OverridePath(platform,hash));}catch{return false;}}
 public static byte[] ImportNativeMarquee(string path){if(new FileInfo(path).Length>40L*1024*1024)throw new Exception("Image is too large.");using(var src=Image.FromFile(path)){if(src.Width<=0||src.Height<=0||(long)src.Width*src.Height>40000000)throw new Exception("Image dimensions too large.");using(var fitted=new Bitmap(521,165,System.Drawing.Imaging.PixelFormat.Format24bppRgb)){using(var g=Graphics.FromImage(fitted)){g.Clear(Color.Black);g.InterpolationMode=System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;float scale=Math.Min(521f/src.Width,165f/src.Height);int w=Math.Max(1,(int)Math.Round(src.Width*scale)),h=Math.Max(1,(int)Math.Round(src.Height*scale));g.DrawImage(src,new Rectangle((521-w)/2,(165-h)/2,w,h));}byte[] result=new byte[171930];for(int x=0;x<521;x++)for(int y=0;y<165;y++){Color c=fitted.GetPixel(x,y);int gray=(299*c.R+587*c.G+114*c.B+500)/1000;int pos=((520-x)*165+y)*2;result[pos]=(byte)(255-gray);}return result;}}}
 public sealed class ArtChange {
  readonly string root,platform,rel,backup,prior,applied;
  readonly uint serial;
  readonly bool sandbox;
  [System.Runtime.InteropServices.DllImport("kernel32.dll",CharSet=System.Runtime.InteropServices.CharSet.Unicode,SetLastError=true)]
  static extern bool GetVolumeInformation(string path,StringBuilder name,uint capacity,out uint id,out uint length,out uint flags,StringBuilder fs,uint fsSize);
  public static uint Identity(string sd){
   uint id,length,flags;
   if(!GetVolumeInformation(Path.GetPathRoot(Path.GetFullPath(sd)),null,0,out id,out length,out flags,null,0))
    throw new IOException("Cannot identify the SD card. Reconnect it and refresh inventory.");
   return id;
  }
  static void Guard(string root,string rel,uint serial,bool sandbox){
   LibraryService.ValidateSD(root,sandbox);
   if(Identity(root)!=serial)throw new IOException("Card changed. Refresh inventory before changing artwork.");
   var p=Manager.Safe(root,rel);
   while(p!=null&&!String.Equals(p.TrimEnd('\\'),root.TrimEnd('\\'),StringComparison.OrdinalIgnoreCase)){
    if((File.Exists(p)||Directory.Exists(p))&&(File.GetAttributes(p)&FileAttributes.ReparsePoint)!=0)
     throw new IOException("The artwork path contains a link. Choose a regular folder.");
    p=Path.GetDirectoryName(p);
   }
  }
  ArtChange(string sd,string key,string path,string copy,string hash,uint id,bool test){
   root=sd;platform=key;rel=path;backup=copy;applied=hash;serial=id;sandbox=test;
   prior=copy==null?null:Manager.Hash(copy);
  }
  internal static ArtChange Commit(string sd,string key,string source,bool sandbox,uint serial,CancellationToken token){
   if(!Id(key))throw new IOException("Invalid platform name.");
   string rel="Platforms/_images/"+key+".bin",dest=Manager.Safe(sd,rel);
   token.ThrowIfCancellationRequested();
   Guard(sd,rel,serial,sandbox);
   if(new FileInfo(source).Length!=171930||!PocketProfile.NativeArt(File.ReadAllBytes(source)))throw new IOException("Invalid marquee data.");
   string hash=Manager.Hash(source);
   if(Manager.Match(dest,hash)){RememberChoice(key,hash);return null;}
   var change=new ArtChange(sd,key,rel,Backup(sd,rel),hash,serial,sandbox);
   token.ThrowIfCancellationRequested();
   Guard(sd,rel,serial,sandbox);
   if(change.backup==null?File.Exists(dest):!Manager.Match(dest,change.prior))throw new IOException("Artwork changed. Refresh inventory.");
   WriteVerified(source,dest,hash);
   RememberChoice(key,hash);
   return change;
  }
  public bool Undo(){
   Guard(root,rel,serial,sandbox);
   string dest=Manager.Safe(root,rel);
   if(!Manager.Match(dest,applied))throw new IOException("Artwork changed since your last edit. Refresh inventory.");
   if(backup!=null&&!Manager.Match(backup,prior))throw new IOException("The previous artwork backup is unavailable or damaged.");
   Backup(root,rel);
   Guard(root,rel,serial,sandbox);
   if(!Manager.Match(dest,applied))throw new IOException("Artwork changed. Refresh inventory.");
   if(backup==null){File.Delete(dest);return false;}
   WriteVerified(backup,dest,prior);
   return true;
  }
 }
 public static ArtChange ApplyNativeArt(string sd,string platform,byte[] data,bool sandbox=false,CancellationToken token=default(CancellationToken),uint? volume=null){var serial=volume??ArtChange.Identity(sd);LibraryService.ValidateSD(sd,sandbox);token.ThrowIfCancellationRequested();if(!Id(platform)||!PocketProfile.NativeArt(data))throw new Exception("Invalid native marquee.");string tmp=Path.Combine(Path.GetTempPath(),"bpm-custom-art-"+Guid.NewGuid().ToString("N")+".bin");try{File.WriteAllBytes(tmp,data);return ArtChange.Commit(sd,platform,tmp,sandbox,serial,token);}finally{if(File.Exists(tmp))File.Delete(tmp);}}
 public static ArtChange ApplyCustomArt(LibraryCore c,string sd,string image,bool sandbox=false,CancellationToken token=default(CancellationToken),uint? volume=null){var serial=volume??ArtChange.Identity(sd);token.ThrowIfCancellationRequested();if(String.IsNullOrEmpty(LibraryService.Installed(c,sd)))throw new Exception("Install this platform first.");var bytes=ImportNativeMarquee(image);var change=ApplyNativeArt(sd,c.platform_id,bytes,sandbox,token,serial);try{RememberLocalArt(c.platform_id,bytes,"My art | "+Path.GetFileNameWithoutExtension(image));}catch{}return change;}
 public static ArtChange ApplyArt(LibraryCore c,string sd,CommunityArtOption option,bool sandbox=false,CancellationToken token=default(CancellationToken),uint? volume=null){var serial=volume??ArtChange.Identity(sd);token.ThrowIfCancellationRequested();LibraryService.ValidateSD(sd,sandbox);if(String.IsNullOrEmpty(LibraryService.Installed(c,sd)))throw new Exception("Install the selected core before changing its artwork.");if(!Options(c).Any(x=>x.sha==option.sha&&x.repo==option.repo&&x.path==option.path))throw new Exception("Artwork does not belong to this platform.");return ArtChange.Commit(sd,c.platform_id,GetArt(option,token),sandbox,serial,token);}
}
public sealed class CommunityArtWindow:Form {
 sealed class Tile{public CommunityArtOption option;public Panel panel;public PictureBox art;public Label caption;}
 readonly LibraryCore core;readonly string sd;readonly PictureBox preview=new PictureBox();readonly Label hint=new Label(),heading=new Label();readonly Button apply,source;readonly FlowLayoutPanel tiles=new FlowLayoutPanel();readonly List<Tile> items=new List<Tile>();readonly System.Threading.SemaphoreSlim artSlots=new System.Threading.SemaphoreSlim(3);Tile selected;int generation;bool writing,closed;public bool IsWriting{get{return writing;}}
 public CommunityArtWindow(LibraryCore c,string card,bool embedded=false){core=c;sd=card;Text="Marquee studio | "+c.Title;ClientSize=new Size(950,640);MinimumSize=new Size(780,540);StartPosition=FormStartPosition.CenterParent;BackColor=ArcadeTheme.Bg;ForeColor=ArcadeTheme.Ink;Font=ArcadeTheme.Body(10);
 var root=new TableLayoutPanel{Dock=DockStyle.Fill,Padding=new Padding(20),ColumnCount=1,RowCount=6};root.RowStyles.Add(new RowStyle(SizeType.Absolute,48));root.RowStyles.Add(new RowStyle(SizeType.Percent,100));root.RowStyles.Add(new RowStyle(SizeType.Absolute,32));root.RowStyles.Add(new RowStyle(SizeType.Absolute,158));root.RowStyles.Add(new RowStyle(SizeType.Absolute,54));root.RowStyles.Add(new RowStyle(SizeType.Absolute,43));Controls.Add(root);
 heading.Text=c.Title+" | MARQUEE STUDIO";heading.Font=ArcadeTheme.Font("Russo",20);heading.ForeColor=ArcadeTheme.Cyan;heading.Dock=DockStyle.Fill;root.Controls.Add(heading,0,0);
 preview.Dock=DockStyle.Fill;preview.BackColor=Color.Black;preview.SizeMode=PictureBoxSizeMode.Zoom;root.Controls.Add(preview,0,1);
 var options=CommunityPresentation.Options(c).GroupBy(a=>a.sha,StringComparer.OrdinalIgnoreCase).Select(g=>g.First()).ToArray();var header=ArcadeTheme.Label(options.Length+" VERIFIED ARTWORK CHOICES | CLICK A THUMBNAIL TO PREVIEW",ArcadeTheme.Cyan,ArcadeTheme.Body(10,FontStyle.Bold));header.Dock=DockStyle.Fill;root.Controls.Add(header,0,2);
 tiles.Dock=DockStyle.Fill;tiles.AutoScroll=true;tiles.WrapContents=false;tiles.FlowDirection=FlowDirection.LeftToRight;tiles.BackColor=ArcadeTheme.Panel;root.Controls.Add(tiles,0,3);AddTile(null);foreach(var a in options)AddTile(a);
 hint.Dock=DockStyle.Fill;hint.ForeColor=ArcadeTheme.Muted;root.Controls.Add(hint,0,4);var bar=new FlowLayoutPanel{Dock=DockStyle.Fill,WrapContents=false};apply=ArcadeTheme.Button("Apply selected marquee",true);source=ArcadeTheme.Button("Artist repository");var close=ArcadeTheme.Button("Back");bar.Controls.AddRange(new Control[]{apply,source,close});if(embedded)close.Visible=false;root.Controls.Add(bar,0,5);apply.Enabled=false;source.Enabled=false;
 close.Click+=(s,e)=>Close();source.Click+=(s,e)=>{if(selected!=null&&selected.option!=null)System.Diagnostics.Process.Start("https://github.com/"+selected.option.repo);};
 apply.Click+=async(s,e)=>{var a=selected==null?null:selected.option;if(a==null||writing)return;writing=true;tiles.Enabled=false;apply.Enabled=false;try{await Task.Run(()=>CommunityPresentation.ApplyArt(c,sd,a));hint.Text="Installed and verified on "+sd+" | "+a.label;}catch(Exception ex){hint.Text=ex.Message;}finally{writing=false;tiles.Enabled=true;apply.Enabled=true;}};
 FormClosing+=(s,e)=>{if(writing)e.Cancel=true;};FormClosed+=(s,e)=>{closed=true;generation++;if(preview.Image!=null)preview.Image.Dispose();foreach(var t in items)if(t.art.Image!=null)t.art.Image.Dispose();};
 Shown+=async(s,e)=>{foreach(var t in items)LoadThumb(t);bool hasInstalled=false;try{hasInstalled=LibraryDrive.Ready(sd)&&File.Exists(CommunityPresentation.PathFor(core,sd));}catch{}await Select(hasInstalled||items.Count==1?items[0]:items[1]);};
 }
 void AddTile(CommunityArtOption a){var t=new Tile{option=a,panel=new Panel{Size=new Size(209,132),BackColor=ArcadeTheme.Card,Margin=new Padding(6),Cursor=Cursors.Hand},art=new PictureBox{Bounds=new Rectangle(6,6,197,66),BackColor=Color.Black,SizeMode=PictureBoxSizeMode.Zoom,Cursor=Cursors.Hand},caption=new Label{Bounds=new Rectangle(7,79,195,46),ForeColor=ArcadeTheme.Ink,Font=ArcadeTheme.Body(9,FontStyle.Bold),Text=a==null?"CURRENT ON SD CARD":a.label,Cursor=Cursors.Hand}};
 t.panel.Controls.Add(t.art);t.panel.Controls.Add(t.caption);t.panel.Click+=async(s,e)=>await Select(t);t.art.Click+=async(s,e)=>await Select(t);t.caption.Click+=async(s,e)=>await Select(t);items.Add(t);tiles.Controls.Add(t.panel);}
 async void LoadThumb(Tile t){Bitmap image=null;await artSlots.WaitAsync();try{if(closed)return;image=await Task.Run(()=>Read(t));if(closed){if(image!=null)image.Dispose();return;}t.art.Image=image;if(image==null)t.caption.Text+=" | No local image";if(t==selected)await Select(t);}catch{if(!closed)t.caption.Text+=" | Not available";}finally{artSlots.Release();}}
 Bitmap Read(Tile t){if(t.option==null){if(!LibraryDrive.Ready(sd))return null;return PocketArtwork.Decode(CommunityPresentation.PathFor(core,sd));}return PocketArtwork.Decode(CommunityPresentation.GetArt(t.option));}
 async Task Select(Tile t){if(closed||writing)return;selected=t;int gen=++generation;foreach(var x in items){x.panel.BackColor=x==selected?Color.FromArgb(39,78,82):ArcadeTheme.Card;x.caption.ForeColor=x==selected?ArcadeTheme.Cyan:ArcadeTheme.Ink;}
 apply.Enabled=false;source.Enabled=t.option!=null;if(preview.Image!=null){preview.Image.Dispose();preview.Image=null;}hint.Text=t.option==null?"Current artwork on the Pocket SD card.":"Loading "+t.option.label+"...";Bitmap image=null;try{image=t.art.Image!=null?new Bitmap(t.art.Image):await Task.Run(()=>Read(t));if(closed||gen!=generation){if(image!=null)image.Dispose();return;}preview.Image=image;hint.Text=image==null?"No installed artwork. Choose an artist's alternative.":t.option==null?"Current installed 521 x 165 greyscale artwork.":t.option.label+" | Native 521 x 165 | verified artwork";apply.Enabled=t.option!=null&&image!=null&&LibraryDrive.Ready(sd)&&!String.IsNullOrEmpty(LibraryService.Installed(core,sd));}catch(Exception ex){if(!closed&&gen==generation)hint.Text=ex.Message;}}
}
