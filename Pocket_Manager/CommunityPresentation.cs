using System;
using System.IO;
using System.Net;
using System.Linq;
using System.Drawing;
using System.Collections.Generic;
using System.Windows.Forms;
using System.Threading.Tasks;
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
 public static CommunityArtOption[] Options(LibraryCore c){try{CommunityArtOption[] a;if(Id(c.platform_id)&&index.Value.art.TryGetValue(c.platform_id.ToLowerInvariant(),out a))return a;}catch{}return new CommunityArtOption[0];}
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
 static bool ValidateOption(CommunityArtOption a){return a!=null&&new[]{"dyreschlock/pocket-platform-images","Shissa43/Analogue-Pocket-Platform-Art","terminator2k2/Analogue-Pocket-Core-Art","syltendo/pocket-platform-images","Skyyblaze/Hyperdimension-Pocket-Core-Art"}.Contains(a.repo)&&Regex.IsMatch(a.@ref??"","^[0-9a-f]{40}$")&&Regex.IsMatch(a.sha??"","^[0-9a-f]{40}$")&&!String.IsNullOrEmpty(a.path)&&a.path.Split('/').All(x=>Id(x))&&a.path.EndsWith(".bin",StringComparison.OrdinalIgnoreCase);}
 static string BlobHash(byte[] b){using(var h=SHA1.Create()){byte[] prefix=Encoding.ASCII.GetBytes("blob "+b.Length+"\0");h.TransformBlock(prefix,0,prefix.Length,prefix,0);h.TransformFinalBlock(b,0,b.Length);return BitConverter.ToString(h.Hash).Replace("-","").ToLowerInvariant();}}
 static bool Valid(string path,CommunityArtOption a){try{if(!File.Exists(path)||new FileInfo(path).Length!=171930)return false;byte[] b=File.ReadAllBytes(path);return BlobHash(b)==a.sha&&Enumerable.Range(0,b.Length/2).All(i=>b[i*2+1]==0);}catch{return false;}}
 static readonly Dictionary<string,object> artLocks=new Dictionary<string,object>();
 public static string GetArt(CommunityArtOption a){if(!ValidateOption(a))throw new Exception("Invalid artwork source.");object gate;lock(artLocks){if(!artLocks.TryGetValue(a.sha,out gate))artLocks[a.sha]=gate=new object();}lock(gate)return GetArtInternal(a);}
 static string GetArtInternal(CommunityArtOption a){if(!ValidateOption(a))throw new Exception("Invalid artwork source.");string dir=Path.Combine(Manager.Data,"community-art-cache"),dest=Manager.Safe(dir,a.sha+".bin");if(Valid(dest,a))return dest;if(Manager.NetworkDisabled)throw new Exception("Offline: this marquee is not cached.");Directory.CreateDirectory(dir);string tmp=dest+"."+Guid.NewGuid().ToString("N")+".tmp";try{ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;ServicePointManager.DefaultConnectionLimit=Math.Max(ServicePointManager.DefaultConnectionLimit,6);var req=(HttpWebRequest)WebRequest.Create("https://raw.githubusercontent.com/"+a.repo+"/"+a.@ref+"/"+String.Join("/",a.path.Split('/').Select(Uri.EscapeDataString)));req.UserAgent="BAZSET-Pocket-Manager";req.Timeout=20000;req.ReadWriteTimeout=20000;using(var resp=(HttpWebResponse)req.GetResponse()){if(resp.ResponseUri.Scheme!="https"||resp.ContentLength>171930)throw new Exception("Invalid art response.");using(var st=resp.GetResponseStream())using(var outp=new FileStream(tmp,FileMode.CreateNew)){byte[] buf=new byte[8192];int n,total=0;while((n=st.Read(buf,0,buf.Length))>0){total+=n;if(total>171930)throw new Exception("Wrong marquee size.");outp.Write(buf,0,n);}}}if(!Valid(tmp,a))throw new Exception("Marquee checksum or grayscale format is incorrect.");WriteVerified(tmp,dest,Manager.Hash(tmp));return dest;}finally{try{File.Delete(tmp);}catch{}}}
 public static void ApplyArt(LibraryCore c,string sd,CommunityArtOption option,bool sandbox=false){LibraryService.ValidateSD(sd,sandbox);if(String.IsNullOrEmpty(LibraryService.Installed(c,sd)))throw new Exception("Install the selected core before changing its artwork.");if(!Options(c).Any(x=>x.sha==option.sha&&x.repo==option.repo&&x.path==option.path))throw new Exception("Artwork does not belong to this platform.");string source=GetArt(option),dest=PathFor(c,sd);if(Manager.Match(dest,Manager.Hash(source)))return;Backup(sd,"Platforms/_images/"+c.platform_id+".bin");WriteVerified(source,dest,Manager.Hash(source));}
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
 apply.Click+=async(s,e)=>{var a=selected==null?null:selected.option;if(a==null||writing)return;if(MessageBox.Show(this,"Use this marquee for "+c.Title+"? Other cores using the same platform share it. Existing artwork is backed up.","Apply marquee",MessageBoxButtons.OKCancel,MessageBoxIcon.Question)!=DialogResult.OK)return;writing=true;tiles.Enabled=false;apply.Enabled=false;try{await Task.Run(()=>CommunityPresentation.ApplyArt(c,sd,a));hint.Text="Installed and verified on "+sd+" | "+a.label;}catch(Exception ex){hint.Text=ex.Message;}finally{writing=false;tiles.Enabled=true;apply.Enabled=true;}};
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
