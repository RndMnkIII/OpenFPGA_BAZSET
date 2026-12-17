using System;
using System.IO;
using System.IO.Compression;
using System.Collections;
using System.Collections.Generic;
using System.Linq;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;
using System.Net;
using System.Text;
using System.Text.RegularExpressions;
using System.Security.Cryptography;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using System.Web.Script.Serialization;

// Artwork-only metadata. No third-party core packages, ROM sources or game downloader.
public sealed class MarqueeOption {public string label,repo,@ref,path,sha;}
public sealed class MarqueePhoto {public string label,url,source,sha256;public long size;public int crop_x,crop_y,crop_w,crop_h;}
public sealed class MarqueeIndex {public Dictionary<string,string> names;public Dictionary<string,MarqueeOption[]> art;public Dictionary<string,MarqueePhoto[]> photos;public Dictionary<string,string> photo_titles;}
public sealed class PlatformMarquee {
 public string id,title,path;public string[] coreIds;public Core bazset;public bool editable,hasArt,invalid,generic,preview,previewAttempted;public int thumbnailRevision;public Bitmap thumb;
}
public static class PlatformMarquees {
 public const int NativeSize=521*165*2;
 static readonly string[] Repos={"dyreschlock/pocket-platform-images","Shissa43/Analogue-Pocket-Platform-Art","terminator2k2/Analogue-Pocket-Core-Art","syltendo/pocket-platform-images","Skyyblaze/Hyperdimension-Pocket-Core-Art"};
 const string Generic="bfef09e2d1bccc73e8955e73d2cd0db3acdf22e9";
 static readonly Lazy<MarqueeIndex> index=new Lazy<MarqueeIndex>(()=>{try{return new JavaScriptSerializer{MaxJsonLength=8*1024*1024}.Deserialize<MarqueeIndex>(File.ReadAllText(Path.Combine(Manager.Home,"theme","marquee-art-index.json")));}catch{return new MarqueeIndex{names=new Dictionary<string,string>(),art=new Dictionary<string,MarqueeOption[]>()};}});
 public static bool Id(string id){return !String.IsNullOrWhiteSpace(id)&&id!="."&&id!=".."&&Regex.IsMatch(id,@"^[A-Za-z0-9_.-]+$");}
 public static bool Native(byte[] b){if(b==null||b.Length!=NativeSize)return false;for(int i=1;i<b.Length;i+=2)if(b[i]!=0)return false;return true;}
 static Dictionary<string,object> Obj(object x){return x as Dictionary<string,object>;}
 static object Get(Dictionary<string,object> x,string k){object v;return x!=null&&x.TryGetValue(k,out v)?v:null;}
 static Dictionary<string,object> Read(string p){if(new FileInfo(p).Length>1024*1024)throw new IOException("Metadata too large.");return new JavaScriptSerializer().Deserialize<Dictionary<string,object>>(File.ReadAllText(p));}
 static string Text(object x){return Convert.ToString(x)??"";}
 public static string PathFor(string sd,string id){if(!Id(id))throw new IOException("Invalid platform ID.");return Manager.Safe(sd,"Platforms/_images/"+id+".bin");}
 static string Nice(string id){string n;return index.Value.names!=null&&index.Value.names.TryGetValue(id.ToLowerInvariant(),out n)?n:id;}
 static string Friendly(string id,string proposed){return String.IsNullOrWhiteSpace(proposed)||proposed.Equals(id,StringComparison.OrdinalIgnoreCase)||(JotegoTitleArt.IsJT(id)&&Nice(id)!=id)?Nice(id):proposed;}
 public static PlatformMarquee[] Scan(Catalog cat,string sd,bool sandbox=false){
  CardValidation.ValidateSD(sd,sandbox);var map=new Dictionary<string,PlatformMarquee>(StringComparer.OrdinalIgnoreCase);
  Func<string,PlatformMarquee> get=id=>{PlatformMarquee e;if(!map.TryGetValue(id,out e)){e=new PlatformMarquee{id=id,title=Nice(id),path=PathFor(sd,id),coreIds=new string[0],editable=true};map.Add(id,e);}return e;};
  var plat=Manager.Safe(sd,"Platforms");if(Directory.Exists(plat))foreach(var f in Directory.GetFiles(plat,"*.json")){
   var id=Path.GetFileNameWithoutExtension(f);if(!Id(id))continue;
   try{var e=get(id);var data=Obj(Get(Read(Manager.Safe(sd,"Platforms/"+id+".json")),"platform"));e.title=Friendly(id,Text(Get(data,"name")));}catch{}
  }
  var cores=Manager.Safe(sd,"Cores");if(Directory.Exists(cores))foreach(var d in Directory.GetDirectories(cores)){
   string core=Path.GetFileName(d);if(!Id(core))continue;
   try{string f=Manager.Safe(sd,"Cores/"+core+"/core.json");if(!File.Exists(f))continue;var meta=Obj(Get(Obj(Get(Read(f),"core")),"metadata"));var platforms=Get(meta,"platform_ids") as IEnumerable;if(platforms==null)continue;
    foreach(var item in platforms){string id=Text(item);if(!Id(id)||id.Equals("jtpatreon",StringComparison.OrdinalIgnoreCase))continue;var e=get(id);e.coreIds=e.coreIds.Concat(new[]{core}).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();}
   }catch{}
  }
  var images=Manager.Safe(sd,"Platforms/_images");if(Directory.Exists(images))foreach(var f in Directory.GetFiles(images,"*.bin")){string id=Path.GetFileNameWithoutExtension(f);if(Id(id))try{get(id);}catch{}}
  foreach(var c in cat.Entries())foreach(var id in c.platform_ids){PlatformMarquee e;if(map.TryGetValue(id,out e)){e.bazset=c;if(e.title==id||e.title==Nice(id))e.title=c.title;}}
  foreach(var e in map.Values){try{e.hasArt=File.Exists(e.path);e.invalid=e.hasArt&&new FileInfo(e.path).Length!=NativeSize;if(e.hasArt&&!e.invalid){var bytes=ReadNative(e.path);e.invalid=bytes==null||(bytes.Where((v,i)=>i%2==0).Distinct().Take(2).Count()<2);e.generic=bytes!=null&&JotegoTitleArt.IsJT(e.id)&&BlobHash(bytes)==Generic;}}catch{e.invalid=true;}}
  return map.Values.Where(e=>!e.id.Equals("jtpatreon",StringComparison.OrdinalIgnoreCase)).OrderBy(e=>e.title,StringComparer.OrdinalIgnoreCase).ToArray();
 }
 public static PlatformMarquee ForCore(Catalog cat,Core c,string sd,bool sandbox=false){
  string id=c.platform_ids[0];try{var found=Scan(cat,sd,sandbox).FirstOrDefault(e=>e.id.Equals(id,StringComparison.OrdinalIgnoreCase));if(found!=null)return found;}catch{}
  return new PlatformMarquee{id=id,title=c.title,bazset=c,coreIds=new string[0],editable=false};
 }
 public static Bitmap Decode(byte[] b,int width=521,int height=165){
  if(!Native(b))return null;using(var src=new Bitmap(521,165,PixelFormat.Format24bppRgb)){var data=src.LockBits(new Rectangle(0,0,521,165),ImageLockMode.WriteOnly,PixelFormat.Format24bppRgb);try{byte[] pixels=new byte[data.Stride*165];for(int x=0;x<521;x++)for(int y=0;y<165;y++){byte gray=(byte)(255-b[((520-x)*165+y)*2]);int off=y*data.Stride+x*3;pixels[off]=pixels[off+1]=pixels[off+2]=gray;}System.Runtime.InteropServices.Marshal.Copy(pixels,0,data.Scan0,pixels.Length);}finally{src.UnlockBits(data);}var dst=new Bitmap(width,height,PixelFormat.Format24bppRgb);using(var g=Graphics.FromImage(dst)){g.InterpolationMode=InterpolationMode.HighQualityBilinear;g.DrawImage(src,new Rectangle(0,0,width,height));}return dst;}
 }
 public static byte[] ReadNative(string path){if(String.IsNullOrWhiteSpace(path)||!File.Exists(path)||new FileInfo(path).Length!=NativeSize)return null;var b=File.ReadAllBytes(path);return Native(b)?b:null;}
 public static Bitmap ReadThumb(string path,int width=280,int height=89){try{return Decode(ReadNative(path),width,height);}catch{return null;}}
 public static string BlobHash(byte[] b){using(var h=SHA1.Create()){var prefix=Encoding.ASCII.GetBytes("blob "+b.Length+"\0");h.TransformBlock(prefix,0,prefix.Length,prefix,0);h.TransformFinalBlock(b,0,b.Length);return BitConverter.ToString(h.Hash).Replace("-","").ToLowerInvariant();}}
 static string Hash(byte[] b){using(var h=SHA256.Create())return BitConverter.ToString(h.ComputeHash(b)).Replace("-","").ToLowerInvariant();}
 static bool Allowed(MarqueeOption a){return a!=null&&Repos.Contains(a.repo)&&Regex.IsMatch(a.@ref??"","^[a-f0-9]{40}$")&&Regex.IsMatch(a.sha??"","^[a-f0-9]{40}$")&&a.sha!=Generic&&!String.IsNullOrEmpty(a.path)&&a.path.EndsWith(".bin",StringComparison.OrdinalIgnoreCase)&&a.path.Split('/').All(x=>x!="."&&x!=".."&&Regex.IsMatch(x,@"^[A-Za-z0-9_. -]+$"));}
 public static MarqueeOption[] Options(string id){MarqueeOption[] a;if(!Id(id)||index.Value.art==null||!index.Value.art.TryGetValue(id.ToLowerInvariant(),out a)||a==null)return new MarqueeOption[0];return a.Where(Allowed).GroupBy(x=>x.sha,StringComparer.OrdinalIgnoreCase).Select(g=>g.First()).ToArray();}
 static readonly object gate=new object();static readonly Dictionary<string,object> locks=new Dictionary<string,object>();
 public static byte[] DownloadArt(string platform,MarqueeOption a,bool offline,CancellationToken ct){
  if(!Options(platform).Any(x=>x.sha==a.sha&&x.repo==a.repo&&x.@ref==a.@ref&&x.path==a.path))throw new IOException("Artwork source does not belong to this platform.");
  object lk;lock(gate){if(!locks.TryGetValue(a.sha,out lk))locks[a.sha]=lk=new object();}
  while(!Monitor.TryEnter(lk,75))ct.ThrowIfCancellationRequested();
  try{ct.ThrowIfCancellationRequested();string root=Path.Combine(Manager.Data,"marquee-art-cache"),dest=Manager.Safe(root,a.sha+".bin");var cached=ReadNative(dest);if(cached!=null&&BlobHash(cached)==a.sha)return cached;
   if(offline)throw new IOException("Offline: this artwork is not cached.");
   ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;var url="https://raw.githubusercontent.com/"+a.repo+"/"+a.@ref+"/"+String.Join("/",a.path.Split('/').Select(Uri.EscapeDataString));
   var req=(HttpWebRequest)WebRequest.Create(url);req.UserAgent="BAZSET-Pocket-Manager-Artwork";req.AllowAutoRedirect=false;req.Timeout=12000;req.ReadWriteTimeout=12000;
   using(var registration=ct.Register(()=>req.Abort()))using(var res=(HttpWebResponse)req.GetResponse())using(var stream=res.GetResponseStream())using(var ms=new MemoryStream()){
    if(res.ContentLength>NativeSize)throw new IOException("Artwork is not a native Pocket marquee.");var buf=new byte[8192];int n;while((n=stream.Read(buf,0,buf.Length))!=0){ct.ThrowIfCancellationRequested();if(ms.Length+n>NativeSize)throw new IOException("Artwork exceeds the permitted native size.");ms.Write(buf,0,n);}var b=ms.ToArray();if(!Native(b)||BlobHash(b)!=a.sha)throw new IOException("Artwork failed grayscale or integrity checks.");
    Directory.CreateDirectory(root);var tmp=dest+"."+Guid.NewGuid().ToString("N")+".tmp";try{File.WriteAllBytes(tmp,b);CardFiles.WriteVerified(tmp,dest,Hash(b));}finally{File.Delete(tmp);}return b;
   }
  }finally{Monitor.Exit(lk);}
 }
 public static MarqueePhoto[] Photos(string id){MarqueePhoto[] a;if(!Id(id)||index.Value.photos==null||!index.Value.photos.TryGetValue(id.ToLowerInvariant(),out a)||a==null)return new MarqueePhoto[0];return a.Where(x=>x!=null&&x.size>0&&x.size<=12000000&&Regex.IsMatch(x.sha256??"","^[a-f0-9]{64}$")&&Regex.IsMatch(x.url??"",@"^https://images\.launchbox-app\.com/[a-fA-F0-9-]+\.(jpg|jpeg|png)$",RegexOptions.IgnoreCase)&&Regex.IsMatch(x.source??"",@"^https://gamesdb\.launchbox-app\.com/games/images/[^/]+$")&&x.crop_x>=0&&x.crop_y>=0&&x.crop_w>=0&&x.crop_h>=0&&((x.crop_w==0&&x.crop_h==0)||(x.crop_w>0&&x.crop_h>0&&x.crop_w<=4096&&x.crop_h<=4096))).ToArray();}
 static string TitleKey(string name){return new string((name??"").Where(Char.IsLetterOrDigit).Select(Char.ToLowerInvariant).ToArray());}
 public static MarqueePhoto[] Photos(PlatformMarquee e){
  if(e==null)return new MarqueePhoto[0];string group;var direct=Photos(e.id);
  var byName=index.Value.photo_titles!=null&&index.Value.photo_titles.TryGetValue(TitleKey(e.title),out group)?Photos(group):new MarqueePhoto[0];
  return direct.Concat(byName).GroupBy(x=>x.sha256+":"+x.crop_x+":"+x.crop_y+":"+x.crop_w+":"+x.crop_h,StringComparer.OrdinalIgnoreCase).Select(g=>g.First()).ToArray();
 }
 public static byte[] DownloadPhoto(string platform,MarqueePhoto a,bool offline,CancellationToken ct){return DownloadPhoto(new PlatformMarquee{id=platform},a,offline,ct);}
 public static byte[] DownloadPhoto(PlatformMarquee entry,MarqueePhoto a,bool offline,CancellationToken ct){
  if(a==null||!Photos(entry).Any(x=>x.url==a.url&&x.sha256==a.sha256&&x.size==a.size&&x.crop_x==a.crop_x&&x.crop_y==a.crop_y&&x.crop_w==a.crop_w&&x.crop_h==a.crop_h))throw new IOException("Unindexed marquee source.");
  string root=Path.Combine(Manager.Data,"marquee-photo-cache"),dest=Manager.Safe(root,Hash(Encoding.UTF8.GetBytes(a.sha256+"-v3-"+a.crop_x+"-"+a.crop_y+"-"+a.crop_w+"-"+a.crop_h))+".bin");object lk;lock(gate){if(!locks.TryGetValue(a.sha256,out lk))locks[a.sha256]=lk=new object();}
  while(!Monitor.TryEnter(lk,75))ct.ThrowIfCancellationRequested();
  try{ct.ThrowIfCancellationRequested();var cached=ReadNative(dest);if(cached!=null)return cached;if(offline){if(a.crop_w==0){var legacy=ReadNative(Manager.Safe(root,a.sha256+".bin"));if(legacy!=null)return legacy;}throw new IOException("Offline: original marquee not cached.");}
   Directory.CreateDirectory(root);string tmp=Manager.Safe(root,".photo-"+Guid.NewGuid().ToString("N").Substring(0,16)+".download");
   try{ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;var req=(HttpWebRequest)WebRequest.Create(a.url);req.UserAgent="BAZSET-Pocket-Manager-Artwork";req.AllowAutoRedirect=false;req.Timeout=20000;req.ReadWriteTimeout=20000;
    using(var registration=ct.Register(()=>req.Abort()))using(var res=(HttpWebResponse)req.GetResponse())using(var stream=res.GetResponseStream())using(var file=new FileStream(tmp,FileMode.CreateNew)){if(res.ContentLength>0&&res.ContentLength!=a.size)throw new IOException("Marquee changed.");var buf=new byte[65536];int n;long total=0;while((n=stream.Read(buf,0,buf.Length))!=0){ct.ThrowIfCancellationRequested();total+=n;if(total>a.size)throw new IOException("Marquee size exceeded.");file.Write(buf,0,n);}}
    if(new FileInfo(tmp).Length!=a.size||!Manager.Match(tmp,a.sha256))throw new IOException("Original marquee checksum mismatch.");byte[] b=CardFiles.ImportNativeMarquee(tmp,a.crop_w>0?new Rectangle(a.crop_x,a.crop_y,a.crop_w,a.crop_h):(Rectangle?)null,true);if(!Native(b)||b.Where((x,i)=>i%2==0).Distinct().Take(16).Count()<16)throw new IOException("Marquee conversion invalid.");string native=tmp+".bin";try{File.WriteAllBytes(native,b);CardFiles.WriteVerified(native,dest,Hash(b));}finally{File.Delete(native);}return b;
   }finally{File.Delete(tmp);}
  }finally{Monitor.Exit(lk);}
 }
 public static bool HasPreview(PlatformMarquee e){return e.bazset!=null||Options(e.id).Length>0||Photos(e).Length>0;}
 public static Bitmap PreviewThumb(PlatformMarquee e,string packages,bool offline,CancellationToken ct){
  if(e.hasArt&&!e.invalid&&!e.generic){var current=ReadThumb(e.path);if(current!=null)return current;}
  if(ct.IsCancellationRequested)return null;
  if(e.bazset!=null)try{var b=Official(e,packages,offline,_=>{},ct,true);if(b!=null)return Decode(b,280,89);}catch{}
  foreach(var photo in Photos(e)){if(ct.IsCancellationRequested)return null;try{var b=DownloadPhoto(e,photo,offline,ct);if(b!=null)return Decode(b,280,89);}catch{}}
  foreach(var option in Options(e.id)){if(ct.IsCancellationRequested)return null;try{var b=DownloadArt(e.id,option,offline,ct);if(b!=null)return Decode(b,280,89);}catch{}}
  return e.hasArt&&!e.invalid&&!e.generic?ReadThumb(e.path):null;
 }
 public static byte[] Official(PlatformMarquee e,string packages,bool offline,Action<string> log,CancellationToken ct,bool bundledOnly=false){
  if(e.bazset==null)return null;var item=e.bazset.files.FirstOrDefault(x=>x.path.Equals("Platforms/_images/"+e.id+".bin",StringComparison.OrdinalIgnoreCase));if(item==null)return null;
  var path=Manager.Safe(Manager.Home,"theme/native-marquees/"+item.sha256+".bin");var b=ReadNative(path);if(b!=null&&Hash(b)==item.sha256)return b;if(bundledOnly)return null;
  return Manager.WithCancellation(ct,()=>{var pack=Manager.Package(e.bazset,Path.Combine(Manager.Data,"cache"),packages,log,offline);using(var z=ZipFile.OpenRead(pack)){var entry=z.GetEntry(item.path);if(entry==null||entry.Length!=NativeSize)return null;using(var m=new MemoryStream())using(var stream=entry.Open()){stream.CopyTo(m);var bytes=m.ToArray();if(!Native(bytes)||Hash(bytes)!=item.sha256)throw new IOException("Official art checksum mismatch.");return bytes;}}});
 }
 public static string[] LocalOptions(string id){if(!Id(id))return new string[0];string p=Manager.Safe(Path.Combine(Manager.Data,"marquee-custom"),id.ToLowerInvariant());return Directory.Exists(p)?Directory.GetFiles(p,"*.bin").Take(40).ToArray():new string[0];}
 public static bool IsLegacyTitleCard(PlatformMarquee entry,string path){try{if(File.Exists(path+".txt")&&new FileInfo(path+".txt").Length<4096&&File.ReadAllText(path+".txt").IndexOf("Original title card",StringComparison.OrdinalIgnoreCase)>=0)return true;if(entry==null||!JotegoTitleArt.IsJT(entry.id))return false;var b=ReadNative(path);return b!=null&&b.SequenceEqual(JotegoTitleArt.Create(entry.title));}catch{return false;}}
 public static void RememberCustom(string id,byte[] bytes){if(!Id(id)||!Native(bytes))return;string d=Manager.Safe(Path.Combine(Manager.Data,"marquee-custom"),id.ToLowerInvariant());Directory.CreateDirectory(d);string f=Manager.Safe(d,Hash(bytes)+".bin");if(!File.Exists(f))File.WriteAllBytes(f,bytes);}
 public static void Apply(PlatformMarquee e,string sd,byte[] b,uint? serial,bool sandbox=false){
  if(!e.editable||!Id(e.id)||!Native(b))throw new IOException("Invalid or unavailable Pocket marquee.");
  CardValidation.RequireCard(sd,serial,sandbox);string rel="Platforms/_images/"+e.id+".bin";string dest=Manager.Safe(sd,rel),tmp=Path.Combine(Path.GetTempPath(),"bpm-art-"+Guid.NewGuid().ToString("N")+".bin");try{File.WriteAllBytes(tmp,b);string prior=File.Exists(dest)?Manager.Hash(dest):"";CardFiles.Backup(sd,rel);CardFiles.WriteVerified(tmp,dest,Hash(b),false,serial,prior);CardFiles.RememberChoice(e.id,Hash(b));}finally{File.Delete(tmp);}
 }
}

// Virtual, compact grid. Card reads run off the UI thread.
public sealed class MarqueeGrid:Control{
 readonly VScrollBar bar=new VScrollBar{Dock=DockStyle.Right};PlatformMarquee[] rows=new PlatformMarquee[0];int focus=-1;const int W=176,H=104,G=6;
 public event Action<PlatformMarquee> Chosen;public event Action ViewChanged;
 int Cols{get{return Math.Max(1,(ClientSize.Width-bar.Width)/(W+G));}}
 public MarqueeGrid(){DoubleBuffered=true;BackColor=ArcadeTheme.Bg;TabStop=true;Cursor=Cursors.Hand;Controls.Add(bar);bar.ValueChanged+=(s,e)=>{Invalidate();Raise();};Resize+=(s,e)=>Arrange();}
 void Raise(){if(ViewChanged!=null)ViewChanged();}
 public int ScrollOffset{get{return bar.Value;}set{bar.Value=Math.Max(0,Math.Min(Math.Max(0,bar.Maximum-bar.LargeChange+1),value));}} public void SetRows(PlatformMarquee[] a,bool retain=false){string selected=focus>=0&&focus<rows.Length?rows[focus].id:null;int old=bar.Value;rows=a??new PlatformMarquee[0];focus=retain?Array.FindIndex(rows,x=>x.id==selected):-1;if(!retain)bar.Value=0;Arrange();if(retain)ScrollOffset=old;}
 void Arrange(){int total=((rows.Length+Cols-1)/Cols)*(H+G)+G;bar.LargeChange=Math.Max(1,Height);bar.SmallChange=H+G;bar.Maximum=Math.Max(0,total-1);bar.Enabled=total>Height;bar.Value=Math.Min(bar.Value,Math.Max(0,bar.Maximum-bar.LargeChange+1));Invalidate();Raise();}
 public PlatformMarquee[] VisibleRows(){int a=Math.Max(0,bar.Value/(H+G)*Cols),b=Math.Min(rows.Length,((bar.Value+Height)/(H+G)+2)*Cols);return rows.Skip(a).Take(Math.Max(0,b-a)).ToArray();}
 protected override void OnPaint(PaintEventArgs e){base.OnPaint(e);int first=Math.Max(0,bar.Value/(H+G)*Cols),last=Math.Min(rows.Length,((bar.Value+Height)/(H+G)+2)*Cols);using(var font=ArcadeTheme.Body(9,FontStyle.Bold))using(var small=ArcadeTheme.Body(8))for(int i=first;i<last;i++){var x=rows[i];var r=new Rectangle(G+(i%Cols)*(W+G),G+(i/Cols)*(H+G)-bar.Value,W,H);using(var bg=new SolidBrush(ArcadeTheme.Card))e.Graphics.FillRectangle(bg,r);using(var pen=new Pen(i==focus?ArcadeTheme.Cyan:ArcadeTheme.Panel,i==focus?2:1))e.Graphics.DrawRectangle(pen,r);var im=new Rectangle(r.X+4,r.Y+4,r.Width-8,57);e.Graphics.FillRectangle(Brushes.Black,im);if(x.thumb!=null)e.Graphics.DrawImage(x.thumb,im);else TextRenderer.DrawText(e.Graphics,x.previewAttempted?"No marquee":x.hasArt||PlatformMarquees.HasPreview(x)?"Loading artwork":"No marquee",small,im,ArcadeTheme.Muted,TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter);TextRenderer.DrawText(e.Graphics,x.title,font,new Rectangle(r.X+4,r.Y+62,W-8,20),ArcadeTheme.Ink,TextFormatFlags.EndEllipsis|TextFormatFlags.SingleLine);TextRenderer.DrawText(e.Graphics,x.preview?"Select to apply":x.invalid?"Invalid artwork":x.generic?"JT logo - replace":x.hasArt?"Marquee present":"Missing art",small,new Rectangle(r.X+4,r.Y+82,W-8,18),x.hasArt&&!x.invalid&&!x.generic?ArcadeTheme.Good:ArcadeTheme.Gold,TextFormatFlags.EndEllipsis);}}
 void Select(int i){if(i<0||i>=rows.Length)return;focus=i;Invalidate();if(Chosen!=null)Chosen(rows[i]);}
 protected override void OnMouseDown(MouseEventArgs e){base.OnMouseDown(e);Focus();int x=e.X-G,y=e.Y+bar.Value-G;if(x<0||y<0)return;int col=x/(W+G);if(col>=Cols||x%(W+G)>=W||y%(H+G)>=H)return;Select(y/(H+G)*Cols+col);}
 protected override void OnMouseWheel(MouseEventArgs e){base.OnMouseWheel(e);bar.Value=Math.Max(0,Math.Min(Math.Max(0,bar.Maximum-bar.LargeChange+1),bar.Value-e.Delta/120*(H+G)*2));}
 protected override bool IsInputKey(Keys k){return k==Keys.Left||k==Keys.Right||k==Keys.Up||k==Keys.Down||base.IsInputKey(k);}
 protected override void OnKeyDown(KeyEventArgs e){if(rows.Length==0)return;int i=Math.Max(0,focus);switch(e.KeyCode){case Keys.Left:i--;break;case Keys.Right:i++;break;case Keys.Up:i-=Cols;break;case Keys.Down:i+=Cols;break;case Keys.Enter:case Keys.Space:Select(i);e.Handled=true;return;default:return;}focus=Math.Max(0,Math.Min(rows.Length-1,i));int pos=(focus/Cols)*(H+G);if(pos<bar.Value||pos+H>bar.Value+Height)bar.Value=Math.Max(0,Math.Min(Math.Max(0,bar.Maximum-bar.LargeChange+1),pos));Invalidate();e.Handled=true;}
}
public sealed class UniversalMarqueeView:UserControl{
 readonly Catalog cat;readonly string sd,packages;readonly bool offline;readonly Func<bool> canWrite;readonly Action<string> report;readonly Action<PlatformMarquee> deleted;readonly bool sandbox;readonly CancellationTokenSource life=new CancellationTokenSource();readonly MarqueeGrid grid=new MarqueeGrid{Dock=DockStyle.Fill};readonly TextBox search=new TextBox{Width=180,BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,BorderStyle=BorderStyle.FixedSingle};readonly CheckBox missing=new CheckBox{Text="Needs artwork",AutoSize=true,ForeColor=ArcadeTheme.Ink,BackColor=ArcadeTheme.Bg};readonly Label count=ArcadeTheme.Label("Reading SD card...",ArcadeTheme.Cyan,ArcadeTheme.Body(10));PlatformMarquee[] all=new PlatformMarquee[0];uint? serial;bool loading,closed,scanDone;int? restoreScroll;
 readonly HashSet<PlatformMarquee> attempted=new HashSet<PlatformMarquee>();
 public UniversalMarqueeView(Catalog c,string card,string local,bool off,Func<bool> writes,Action<string> log,Action<PlatformMarquee> onDeleted=null,bool testSandbox=false){sandbox=testSandbox;cat=c;sd=card;packages=local;offline=off;canWrite=writes;report=log;deleted=onDeleted;Dock=DockStyle.Fill;BackColor=ArcadeTheme.Bg;var tools=new FlowLayoutPanel{Dock=DockStyle.Top,Height=42,WrapContents=false};count.Size=new Size(245,32);tools.Controls.Add(count);tools.Controls.Add(search);tools.Controls.Add(missing);Controls.Add(grid);Controls.Add(tools);search.TextChanged+=(s,e)=>Filter();missing.CheckedChanged+=(s,e)=>Filter();grid.ViewChanged+=LoadVisible;grid.Chosen+=Choose;Load+=async(s,e)=>await Scan();}
 async Task Scan(){try{serial=CardGuard.Pin(sd,sandbox,null);var result=await Task.Run(()=>PlatformMarquees.Scan(cat,sd,sandbox));if(closed)return;all=result;scanDone=true;Filter();if(restoreScroll.HasValue){grid.ScrollOffset=restoreScroll.Value;restoreScroll=null;}}catch(Exception ex){if(!closed)count.Text="Choose your Pocket SD card";if(!closed)report(ex.Message);}}
 void Filter(bool retain=false){if(closed||!scanDone)return;var visible=all.Where(x=>(!missing.Checked||!x.hasArt||x.invalid||x.generic)&&(x.title.IndexOf(search.Text,StringComparison.OrdinalIgnoreCase)>=0||x.id.IndexOf(search.Text,StringComparison.OrdinalIgnoreCase)>=0)).ToArray();count.Text=all.Length+" platforms | "+all.Count(x=>!x.hasArt||x.invalid||x.generic)+" need art";grid.SetRows(visible,retain);}
 async void LoadVisible(){if(closed||loading||!scanDone)return;var batch=grid.VisibleRows().Where(x=>x.thumb==null&&!attempted.Contains(x)&&(x.hasArt||PlatformMarquees.HasPreview(x))).Take(4).ToArray();if(batch.Length==0)return;loading=true;var token=life.Token;foreach(var x in batch)attempted.Add(x);try{
  var work=batch.Select(x=>{int revision=x.thumbnailRevision;return Task.Run(()=>Tuple.Create(x,revision,PlatformMarquees.PreviewThumb(x,packages,offline,token)));}).ToArray();
  var loaded=await Task.WhenAll(work);foreach(var x in loaded){if(closed||!all.Contains(x.Item1)||x.Item1.thumbnailRevision!=x.Item2){if(x.Item3!=null)x.Item3.Dispose();continue;}
   x.Item1.previewAttempted=true;x.Item1.thumb=x.Item3;x.Item1.preview=x.Item3!=null&&(!x.Item1.hasArt||x.Item1.invalid||x.Item1.generic);
  }if(!closed)grid.Invalidate();
 }catch(Exception ex){if(!closed)report("Marquee preview: "+ex.Message);}finally{loading=false;if(!closed)LoadVisible();}}
 void Choose(PlatformMarquee e){if(closed)return;try{CardGuard.Check(sd,serial);using(var f=new MarqueePicker(e,sd,packages,offline,serial,canWrite,report,sandbox)){f.ShowDialog(this);if(f.Deleted){restoreScroll=grid.ScrollOffset;if(deleted!=null)deleted(e);grid.SetRows(new PlatformMarquee[0]);foreach(var x in all)if(x.thumb!=null)x.thumb.Dispose();all=new PlatformMarquee[0];attempted.Clear();scanDone=false;var pending=Scan();return;}if(f.Changed){e.thumbnailRevision++;e.preview=false;e.previewAttempted=false;if(e.thumb!=null)e.thumb.Dispose();e.thumb=null;e.hasArt=File.Exists(e.path);e.invalid=false;e.generic=false;attempted.Remove(e);Filter(true);grid.Focus();}}}catch(Exception ex){report(ex.Message);}}
 protected override void Dispose(bool disposing){closed=true;if(disposing){life.Cancel();life.Dispose();foreach(var x in all)if(x.thumb!=null)x.thumb.Dispose();}base.Dispose(disposing);}
}
public sealed class MarqueePicker:Form {
 readonly PlatformMarquee entry;readonly string sd,packages;readonly bool offline,sandbox;readonly uint? serial;readonly Func<bool> canWrite;readonly Action<string> report;readonly CancellationTokenSource life=new CancellationTokenSource();readonly SemaphoreSlim slots=new SemaphoreSlim(4);readonly FlowLayoutPanel choices=new FlowLayoutPanel{Dock=DockStyle.Fill,AutoScroll=true,WrapContents=true};readonly PictureBox current=new PictureBox{SizeMode=PictureBoxSizeMode.Zoom,BackColor=Color.Black};readonly Label info=ArcadeTheme.Label("",ArcadeTheme.Muted,ArcadeTheme.Body(9));bool writing,closed;public bool Changed{get;private set;}public bool Deleted{get;private set;}
 bool Editable{get{return entry.editable&&(canWrite==null||canWrite());}}
 public MarqueePicker(PlatformMarquee e,string card,string local,bool off,uint? volume,Func<bool> writes,Action<string> log,bool testSandbox=false){sandbox=testSandbox;entry=e;sd=card;packages=local;offline=off;serial=volume;canWrite=writes;report=log;
  Text=e.title+" | Marquee";ClientSize=new Size(960,600);MinimumSize=new Size(680,460);BackColor=ArcadeTheme.Bg;ForeColor=ArcadeTheme.Ink;Font=ArcadeTheme.Body(10);StartPosition=FormStartPosition.CenterParent;Icon=System.Drawing.Icon.ExtractAssociatedIcon(Application.ExecutablePath);
  var root=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=1,RowCount=4,Padding=new Padding(14)};root.RowStyles.Add(new RowStyle(SizeType.Absolute,47));root.RowStyles.Add(new RowStyle(SizeType.Absolute,125));root.RowStyles.Add(new RowStyle(SizeType.Percent,100));root.RowStyles.Add(new RowStyle(SizeType.Absolute,38));Controls.Add(root);
  var head=new FlowLayoutPanel{Dock=DockStyle.Fill,WrapContents=false};var title=ArcadeTheme.Label(e.title,ArcadeTheme.Cyan,ArcadeTheme.Body(14,FontStyle.Bold));title.Size=new Size(300,36);head.Controls.Add(title);var import=ArcadeTheme.Button("Import my image",true);import.Enabled=Editable;head.Controls.Add(import);
  var delete=ArcadeTheme.Button("DELETE CORE + ASSETS");delete.BackColor=Color.FromArgb(125,35,53);delete.Enabled=Editable&&e.coreIds.Length>0;head.Controls.Add(delete);root.Controls.Add(head,0,0);
  var cur=new Panel{Dock=DockStyle.Fill,BackColor=ArcadeTheme.Card};current.SetBounds(8,8,325,103);current.Image=PlatformMarquees.ReadThumb(e.path,325,103);cur.Controls.Add(current);var cap=ArcadeTheme.Label("CURRENT POCKET MARQUEE\nAll choices are shown in Pocket grayscale.\nClick any available alternative to apply it immediately.",ArcadeTheme.Ink,ArcadeTheme.Body(10));cap.SetBounds(345,10,500,100);cur.Controls.Add(cap);root.Controls.Add(cur,0,1);root.Controls.Add(choices,0,2);info.Dock=DockStyle.Fill;info.Text=Editable?"Select artwork below. Changes are backed up and verified.":"Select an installed SD platform to edit; artwork writes pause during installation.";root.Controls.Add(info,0,3);
  import.Click+=async(s,a)=>{if(writing||!Editable)return;using(var d=new OpenFileDialog{Filter="Images|*.png;*.jpg;*.jpeg;*.bmp;*.bin"})if(d.ShowDialog(this)==DialogResult.OK)try{byte[] bytes=Path.GetExtension(d.FileName).Equals(".bin",StringComparison.OrdinalIgnoreCase)?PlatformMarquees.ReadNative(d.FileName):CardFiles.ImportNativeMarquee(d.FileName);if(bytes==null)throw new IOException("Invalid Pocket marquee.");await Apply(bytes,true);}catch(Exception ex){info.Text=ex.Message;}};
  delete.Click+=async(s,a)=>await Delete();Shown+=(s,a)=>Populate();FormClosing+=(s,a)=>{if(writing){a.Cancel=true;info.Text="Finishing verified SD write...";}else{closed=true;life.Cancel();}};FormClosed+=(s,a)=>{foreach(var picture in choices.Controls.Cast<Control>().SelectMany(p=>p.Controls.OfType<PictureBox>()))if(picture.Image!=null)picture.Image.Dispose();if(current.Image!=null)current.Image.Dispose();};
 }
 void Populate(){if(entry.bazset!=null)AddOption("Official BAZSET",()=>PlatformMarquees.Official(entry,packages,offline,report,life.Token,!Editable));foreach(var path in PlatformMarquees.LocalOptions(entry.id).Where(p=>!PlatformMarquees.IsLegacyTitleCard(entry,p)))AddOption("My artwork",()=>PlatformMarquees.ReadNative(path));foreach(var option in PlatformMarquees.Options(entry.id))AddOption(option.label,()=>PlatformMarquees.DownloadArt(entry.id,option,offline,life.Token));foreach(var photo in PlatformMarquees.Photos(entry))AddOption(photo.label,()=>PlatformMarquees.DownloadPhoto(entry,photo,offline,life.Token));if(choices.Controls.Count==0)choices.Controls.Add(ArcadeTheme.Label("No indexed alternatives — import your own image.",ArcadeTheme.Muted,ArcadeTheme.Body(10)));}
 async void AddOption(string title,Func<byte[]> get){var tile=new Panel{Size=new Size(265,112),BackColor=ArcadeTheme.Card,Margin=new Padding(6),Cursor=Cursors.Hand};var image=new PictureBox{Bounds=new Rectangle(4,4,257,81),BackColor=Color.Black,SizeMode=PictureBoxSizeMode.Zoom,Cursor=Cursors.Hand};var label=ArcadeTheme.Label(title+" | Loading",ArcadeTheme.Ink,ArcadeTheme.Body(8));label.SetBounds(4,87,257,21);tile.Controls.AddRange(new Control[]{image,label});choices.Controls.Add(tile);byte[] bytes=null;bool loaded=false;EventHandler choose=async(o,a)=>{if(loaded&&bytes!=null)await Apply(bytes,false);};tile.Click+=choose;image.Click+=choose;label.Click+=choose;bool acquired=false;try{await slots.WaitAsync(life.Token);acquired=true;bytes=await Task.Run(get);if(closed)return;if(bytes==null)throw new IOException("Unavailable");image.Image=PlatformMarquees.Decode(bytes,257,81);loaded=image.Image!=null;label.Text=title;}catch(Exception){if(!closed)label.Text=title+" | Unavailable";}finally{if(acquired)slots.Release();}}
 async Task Apply(byte[] bytes,bool custom){if(writing||!Editable)return;writing=true;try{await Task.Run(()=>{PlatformMarquees.Apply(entry,sd,bytes,serial,sandbox);if(custom)PlatformMarquees.RememberCustom(entry.id,bytes);});if(current.Image!=null)current.Image.Dispose();current.Image=PlatformMarquees.Decode(bytes,325,103);Changed=true;info.Text="Marquee saved and verified.";}catch(Exception ex){info.Text=ex.Message;}finally{writing=false;}}
 async Task Delete(){if(writing||!Editable||entry.coreIds.Length==0)return;string id=entry.coreIds[0];if(entry.coreIds.Length>1){using(var f=new Form{Text="Choose one core to remove",ClientSize=new Size(440,150),BackColor=ArcadeTheme.Bg,ForeColor=ArcadeTheme.Ink,StartPosition=FormStartPosition.CenterParent}){var box=new ComboBox{DropDownStyle=ComboBoxStyle.DropDownList,Bounds=new Rectangle(12,25,415,28)};box.Items.AddRange(entry.coreIds);box.SelectedIndex=0;var ok=ArcadeTheme.Button("Continue",true);ok.Location=new Point(12,70);ok.DialogResult=DialogResult.OK;f.Controls.AddRange(new Control[]{box,ok});if(f.ShowDialog(this)!=DialogResult.OK)return;id=(string)box.SelectedItem;}}
  writing=true;try{var plan=await Task.Run(()=>GalleryRemoval.Inspect(sd,new[]{id},sandbox,serial));if(MessageBox.Show(this,"Remove "+id+" and exclusive assets? "+(plan.bytes/1048576.0).ToString("0.0")+" MB will be freed. Verified PC backup retained; saves and shared assets remain.","Delete core and assets",MessageBoxButtons.YesNo,MessageBoxIcon.Warning)!=DialogResult.Yes)return;await Task.Run(()=>GalleryRemoval.Execute(plan,report));Deleted=true;writing=false;Close();}catch(Exception ex){info.Text=ex.Message;}finally{writing=false;}}
}

